"""Synthetic training clips for the offline command network.

Every phrase is spoken by the 4 Microsoft Urdu voices (online) at 3 speeds/pitches, plus the local
MMS Urdu voice, and written as 16 kHz mono WAV with an index CSV:

  python voice_eval/intent_net/make_data.py D:/FYP/ZaraiLinkVoiceData/intent_synth   (voice_server .venv)

Phrases: nav_commands.csv (labels), the command rows of commands.csv / test_statements.csv /
prompts_pa.csv (more ways to say the same command), and their questions / free sentences as the
'unknown' class, so the network learns to say "not a command" instead of guessing.
Re-running skips clips that already exist.
"""
import asyncio
import csv
import io
import os
import sys
from pathlib import Path

import edge_tts
import numpy as np
import soundfile as sf
from faster_whisper.audio import decode_audio

EVAL = Path(__file__).resolve().parents[1]
os.environ.setdefault('HF_HOME', str(EVAL.parent / 'voice_server' / 'models'))

VOICES = {'asad': 'ur-PK-AsadNeural', 'uzma': 'ur-PK-UzmaNeural',
          'salman': 'ur-IN-SalmanNeural', 'gul': 'ur-IN-GulNeural'}
PROSODY = {'n': ('+0%', '+0Hz'), 'slow': ('-15%', '-25Hz'), 'fast': ('+15%', '+25Hz')}


def read(name):
    return list(csv.DictReader(open(EVAL / name, encoding='utf-8-sig')))


def phrases(labels: set[str]) -> list[tuple[str, str, str]]:
    """(id, label, text); 'unknown' rows get fewer voices."""
    out = [(r['id'], r['label'], r['text']) for r in read('nav_commands.csv')]
    for r in read('commands.csv'):
        lab = r['expected_intent'] if r['category'] == 'nav' else 'unknown' if r['category'] == 'advice' else None
        if lab in labels or lab == 'unknown':
            out.append((f"cmd_{r['id']}", lab, r['text']))
    for name in ('test_statements.csv', 'prompts_pa.csv'):
        for r in read(name):
            action = dict(kv.split('=', 1) for kv in r['expect'].split(';') if '=' in kv).get('action')
            # a whole listing sentence ("پچاس من گندم ... روپے") is not a short command either:
            # 'unknown' sends it to the server, whose parser reads the numbers
            lab = action if r['feature'] == 'command' and action in labels else \
                'unknown' if r['feature'] in ('faq', 'free', 'listing') else None
            if lab:
                out.append((f"{name[:4]}_{r['id']}", lab, r['text']))
    return out


async def edge_mp3(text, voice, rate, pitch) -> bytes:
    out = bytearray()
    async for chunk in edge_tts.Communicate(text, voice, rate=rate, pitch=pitch).stream():
        if chunk['type'] == 'audio':
            out += chunk['data']
    return bytes(out)


def mms():
    import torch
    from transformers import AutoTokenizer, VitsModel
    name = 'facebook/mms-tts-urd-script_arabic'
    tok, model = AutoTokenizer.from_pretrained(name), VitsModel.from_pretrained(name)

    def speak(text: str, seed: int) -> np.ndarray:
        torch.manual_seed(seed)  # VITS samples its prosody: each seed is a slightly different reading
        with torch.no_grad():
            wave = model(**tok(text, return_tensors='pt')).waveform[0].numpy()
        # 16 kHz like everything else
        return decode_audio(io.BytesIO(_wav(wave, model.config.sampling_rate)), sampling_rate=16000)
    return speak


def _wav(wave, sr) -> bytes:
    buf = io.BytesIO()
    sf.write(buf, wave, sr, format='WAV')
    return buf.getvalue()


async def main(out: Path):
    out.mkdir(parents=True, exist_ok=True)
    labels = {r['label'] for r in read('nav_commands.csv')}
    rows = phrases(labels)
    speak_mms = mms()
    index = []
    for n, (pid, label, text) in enumerate(rows):
        jobs = [(v, p) for v in VOICES for p in PROSODY] if label != 'unknown' else [('asad', 'n'), ('uzma', 'n')]
        async def one(v, p):
            f = out / f'{pid}_{v}_{p}.wav'
            if not f.exists():
                try:
                    audio = decode_audio(io.BytesIO(await edge_mp3(text, VOICES[v], *PROSODY[p])), sampling_rate=16000)
                except Exception as e:  # network hiccup: skip, a re-run fills it in
                    print('skip', f.name, e, flush=True)
                    return
                sf.write(f, audio, 16000)
            index.append((f.name, label, v, text))
        await asyncio.gather(*(one(v, p) for v, p in jobs))  # one phrase's voices at once
        for seed in (0, 1) if label != 'unknown' else (0,):
            f = out / f'{pid}_mms_{seed}.wav'
            if not f.exists():
                try:
                    sf.write(f, speak_mms(text, seed), 16000)
                except RuntimeError:  # MMS Urdu has no Latin letters: "home" is empty to it
                    continue
            index.append((f.name, label, 'mms', text))
        print(f'{n + 1}/{len(rows)} {pid} {label}', flush=True)
    with open(out / 'index.csv', 'w', newline='', encoding='utf-8') as fh:
        w = csv.writer(fh)
        w.writerow(['file', 'label', 'speaker', 'text'])
        w.writerows(index)


if __name__ == '__main__':
    asyncio.run(main(Path(sys.argv[1])))
