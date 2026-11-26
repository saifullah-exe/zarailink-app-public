"""Offline command network: frozen Whisper-base encoder + small trained head.

  python voice_eval/intent_net/train.py D:/FYP/ZaraiLinkVoiceData/intent_synth [more clip folders...]
      (voice_server .venv; each folder has an index.csv with file,label,speaker)

Writes voice_eval/intent_net/out/head.pt + labels.json. Only the head (~0.3M weights) is
trained; the encoder already knows Urdu/Punjabi sounds, which is why a few hundred clips per
command are enough. The model's input is the raw 4 s waveform (16 kHz): the log-mel is computed
inside the network, so the app only has to trim silence (trim_and_pad below, mirrored in
lib/core/voice/offline_intent.dart).
"""
import csv
import json
import os
import sys
from pathlib import Path

import numpy as np
import soundfile as sf
import torch
import torch.nn as nn
import torch.nn.functional as F

HERE = Path(__file__).parent
os.environ.setdefault('HF_HOME', str(HERE.parents[1] / 'voice_server' / 'models'))
OUT = HERE / 'out'
SR, WIN = 16000, 4 * 16000          # 4 s window: commands are 1-3 s
FRAMES = WIN // 160                 # 400 mel frames -> 200 encoder positions
WHISPER = 'openai/whisper-base'
rng = np.random.default_rng(0)


# ---------- audio (the app mirrors trim_and_pad exactly) ----------

def trim_and_pad(x: np.ndarray) -> np.ndarray:
    """Cut leading/trailing quiet (frames under 10% of the loudest, 0.15 s kept either side),
    then the first 4 s, zero-padded."""
    n = max(1, (len(x) - 400) // 160 + 1)
    rms = np.array([np.sqrt(np.mean(x[i * 160:i * 160 + 400] ** 2)) for i in range(n)])
    loud = np.nonzero(rms >= rms.max() * 0.1)[0]
    if len(loud):
        x = x[max(0, (loud[0] - 15) * 160):(loud[-1] + 15) * 160 + 400]
    x = x[:WIN]
    return np.pad(x, (0, WIN - len(x))).astype(np.float32)


def load(path) -> np.ndarray:
    x, sr = sf.read(path, dtype='float32', always_2d=True)
    x = x.mean(1)
    if sr != SR:
        x = np.interp(np.arange(0, len(x), sr / SR), np.arange(len(x)), x).astype(np.float32)
    return x


def _noise(n, kind):
    w = rng.standard_normal(n)
    if kind == 'brown':
        w = np.cumsum(w)
        w -= np.convolve(w, np.ones(400) / 400, mode='same')
    elif kind == 'pink':
        f = np.fft.rfft(w)
        f /= np.sqrt(np.arange(1, len(f) + 1))
        w = np.fft.irfft(f, n)
    return w / (np.abs(w).max() + 1e-9)


def augment(x: np.ndarray) -> np.ndarray:
    """A phone in a field: other speed, loudness, background noise, narrow phone band."""
    speed = rng.uniform(0.9, 1.1)
    x = np.interp(np.arange(0, len(x) - 1, speed), np.arange(len(x)), x)
    x = np.concatenate([np.zeros(int(rng.uniform(0, 0.5) * SR)), x, np.zeros(int(rng.uniform(0, 0.5) * SR))])
    if rng.random() < 0.8:
        snr = rng.uniform(3, 25)
        nz = _noise(len(x), rng.choice(['white', 'pink', 'brown']))
        x = x + nz * np.sqrt(np.mean(x ** 2) / (np.mean(nz ** 2) * 10 ** (snr / 10) + 1e-12))
    if rng.random() < 0.3:  # phone band 300-3400 Hz
        f = np.fft.rfft(x)
        hz = np.fft.rfftfreq(len(x), 1 / SR)
        f[(hz < 300) | (hz > 3400)] *= 0.05
        x = np.fft.irfft(f, len(x))
    x = x * 10 ** (rng.uniform(-12, 6) / 20)
    return np.clip(x, -1, 1).astype(np.float32)


# ---------- the network ----------

class LogMel(nn.Module):
    """Whisper's log-mel (n_fft 400, hop 160, 80 bins) as plain conv/matmul ops, so it converts
    to TFLite and the app needs no FFT code."""

    def __init__(self, mel_filters: np.ndarray):
        super().__init__()
        n = np.arange(400)
        win = 0.5 - 0.5 * np.cos(2 * np.pi * n / 400)  # periodic Hann, as torch.hann_window
        k = np.arange(201)[:, None]
        basis = np.concatenate([np.cos(2 * np.pi * k * n / 400), -np.sin(2 * np.pi * k * n / 400)]) * win
        self.register_buffer('basis', torch.tensor(basis, dtype=torch.float32)[:, None, :])
        self.register_buffer('mel', torch.tensor(mel_filters, dtype=torch.float32))  # (201, 80)
        # reflect padding by 200 either side, as one constant gather (F.pad 'reflect' exports
        # as a dynamic shape computation that breaks in TFLite)
        idx = np.concatenate([np.arange(200, 0, -1), np.arange(WIN), np.arange(WIN - 2, WIN - 202, -1)])
        self.register_buffer('reflect', torch.tensor(idx, dtype=torch.long))

    def forward(self, wave):                                   # (B, 64000)
        x = wave[:, self.reflect][:, None, :]
        spec = F.conv1d(x, self.basis, stride=160)[:, :, :FRAMES]  # Whisper drops the last frame
        power = spec[:, :201] ** 2 + spec[:, 201:] ** 2
        mel = F.conv1d(power, self.mel.T[:, :, None])         # filterbank as a 1x1 conv: TFLite-friendly
        logm = torch.log10(torch.clamp(mel, min=1e-10))
        logm = torch.maximum(logm, logm.amax(dim=(1, 2), keepdim=True) - 8.0)
        return (logm + 4.0) / 4.0                              # (B, 80, 400)


class Encoder(nn.Module):
    """Whisper encoder on a 4 s window: the first 200 position embeddings (whisper.cpp's
    audio_ctx trick), so it runs ~7x less work than the 30 s original."""

    def __init__(self, enc):
        super().__init__()
        self.enc = enc

    def forward(self, mel):
        e = self.enc
        x = F.gelu(e.conv1(mel), approximate='tanh')
        x = F.gelu(e.conv2(x), approximate='tanh').permute(0, 2, 1)
        x = x + e.embed_positions.weight[:x.shape[1]]
        for layer in e.layers:
            x = layer(x, None)
            x = x[0] if isinstance(x, tuple) else x
        return e.layer_norm(x)                                 # (B, 200, 512)


class Head(nn.Module):
    def __init__(self, n_labels, dim=512):
        super().__init__()
        self.score = nn.Linear(dim, 1)
        self.mlp = nn.Sequential(nn.Linear(2 * dim, 256), nn.ReLU(), nn.Dropout(0.3), nn.Linear(256, n_labels))

    def forward(self, h):
        w = torch.softmax(self.score(h), dim=1)
        return self.mlp(torch.cat([(w * h).sum(1), h.mean(1)], -1))


def frontend():
    from transformers import WhisperFeatureExtractor, WhisperModel
    fe = WhisperFeatureExtractor.from_pretrained(WHISPER)
    # tanh GELU everywhere: exact GELU needs Erf, which plain TFLite lacks (the head is trained on
    # these outputs, so the app's model and the trained one see the same encoder)
    enc = WhisperModel.from_pretrained(WHISPER, attn_implementation='eager',
                                       activation_function='gelu_pytorch_tanh').encoder.eval()
    return nn.Sequential(LogMel(fe.mel_filters), Encoder(enc)).eval()


@torch.no_grad()
def encode(front, waves: list[np.ndarray], bs=32) -> np.ndarray:
    out = []
    for i in range(0, len(waves), bs):
        out.append(front(torch.tensor(np.stack(waves[i:i + bs]))).half().numpy())
    return np.concatenate(out)


# ---------- training ----------

def clips(folders):
    rows = []
    nav = {r['id']: r['label'] for r in csv.DictReader(open(HERE.parent / 'nav_commands.csv', encoding='utf-8-sig'))}
    for d in folders:
        if not (Path(d) / 'index.csv').exists():  # a Voice Studio folder: {id}_{speaker}_{condition}.wav
            for f in sorted(Path(d).glob('*.wav')):
                pid, speaker = f.stem.split('_')[:2]
                if pid in nav:
                    rows.append((f, nav[pid], speaker))
            continue
        for r in csv.DictReader(open(Path(d) / 'index.csv', encoding='utf-8')):
            rows.append((Path(d) / r['file'], r['label'], r['speaker']))
    return rows


def features(front, rows, copies):
    """Encoder outputs for every clip: once clean, plus `copies` augmented versions."""
    xs, ys, spk = [], [], []
    for k in range(copies + 1):
        waves = []
        for path, label, s in rows:
            x = load(path)
            waves.append(trim_and_pad(augment(x) if k else x))
            ys.append(label)
            spk.append(s)
        xs.append(encode(front, waves))
        print(f'encoded pass {k + 1}/{copies + 1}', flush=True)
    return np.concatenate(xs), ys, spk


def fit(X, y, n_labels, Xv=None, yv=None, epochs=40):
    torch.manual_seed(0)
    head = Head(n_labels)
    opt = torch.optim.AdamW(head.parameters(), lr=1e-3, weight_decay=1e-2)
    counts = np.bincount(y, minlength=n_labels)
    loss_fn = nn.CrossEntropyLoss(weight=torch.tensor(len(y) / (n_labels * np.maximum(counts, 1)), dtype=torch.float32),
                                  label_smoothing=0.05)
    X, y = torch.tensor(X), torch.tensor(y)
    best, best_state = -1.0, None
    for ep in range(epochs):
        head.train()
        for idx in torch.randperm(len(y)).split(64):
            opt.zero_grad()
            loss_fn(head(X[idx].float()), y[idx]).backward()
            opt.step()
        if Xv is not None:
            acc = accuracy(head, Xv, yv)
            if acc > best:
                best, best_state = acc, {k: v.clone() for k, v in head.state_dict().items()}
            print(f'epoch {ep + 1}: held-out voice accuracy {acc:.3f}', flush=True)
    if best_state:
        head.load_state_dict(best_state)
    return head, best


@torch.no_grad()
def accuracy(head, X, y):
    head.eval()
    return (head(torch.tensor(X).float()).argmax(1).numpy() == np.array(y)).mean()


def main(folders):
    OUT.mkdir(exist_ok=True)
    rows = clips(folders)
    labels = sorted({l for _, l, _ in rows})
    front = frontend()
    X, ys, spk = features(front, rows, copies=2)
    y = np.array([labels.index(l) for l in ys])
    spk = np.array(spk)
    # 1) how well does it do on a voice it never heard? (hold out one Microsoft voice)
    hold = spk == 'gul'
    _, acc = fit(X[~hold], y[~hold], len(labels), X[hold], y[hold])
    # 2) final model on everything, same number of epochs
    head, _ = fit(X, y, len(labels))
    torch.save(head.state_dict(), OUT / 'head.pt')
    (OUT / 'labels.json').write_text(json.dumps(labels, ensure_ascii=False, indent=1), encoding='utf-8')
    print(f'saved {OUT / "head.pt"}; unseen-voice accuracy {acc:.3f}; {len(labels)} labels, {len(rows)} clips')


if __name__ == '__main__':
    assert trim_and_pad(np.zeros(100, np.float32)).shape == (WIN,)  # silence and short input are safe
    main(sys.argv[1:])
