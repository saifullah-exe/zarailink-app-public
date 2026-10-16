"""LoRA fine-tune of Whisper on the manifests from prepare_dataset.py, then merge and
convert for faster-whisper. Needs a GPU for real runs (Colab/Kaggle T4: see colab_finetune.ipynb).

    pip install torch transformers peft accelerate soundfile ctranslate2
    python train_lora.py --data manifest --base openai/whisper-large-v3-turbo --out run1

Writes run1/merged (Hugging Face), run1/ct2 (serve it: STT_MODEL=<path to ct2> run.bat)
and run1/results.md: test-speaker WER/CER before and after, per language.
CPU smoke test: --base openai/whisper-tiny --epochs 1 --max-train 40 --max-test 20
"""
import argparse
import csv
import json
import random
import subprocess
import sys
from collections import defaultdict
from pathlib import Path

import numpy as np
import soundfile as sf
import torch
from peft import LoraConfig, get_peft_model
from transformers import (Seq2SeqTrainer, Seq2SeqTrainingArguments, WhisperForConditionalGeneration,
                          WhisperProcessor)

HERE = Path(__file__).resolve().parent
sys.path[:0] = [str(HERE), str(HERE.parent)]  # score_wer.py: flat in Colab, ../ in the repo
from score_wer import edit, norm  # noqa: E402

ap = argparse.ArgumentParser()
ap.add_argument('--data', required=True, help='folder with train.csv, dev.csv, test.csv and audio/')
ap.add_argument('--base', default='openai/whisper-large-v3-turbo')
ap.add_argument('--out', required=True)
ap.add_argument('--epochs', type=float, default=4)
ap.add_argument('--lr', type=float, default=1e-4)
ap.add_argument('--batch', type=int, default=8)
ap.add_argument('--accum', type=int, default=2, help='gradient accumulation: effective batch = batch x accum')
ap.add_argument('--rank', type=int, default=32)
ap.add_argument('--noise', type=float, default=0.5, help='share of training clips with added noise')
ap.add_argument('--max-train', type=int, help='use only N training clips (smoke tests)')
ap.add_argument('--max-test', type=int, help='score only N test clips')
a = ap.parse_args()
random.seed(0)
data, out = Path(a.data), Path(a.out)
gpu = torch.cuda.is_available()


def load(split):
    p = data / f'{split}.csv'
    return list(csv.DictReader(open(p, encoding='utf-8'))) if p.exists() else []


train, dev, test = load('train'), load('dev'), load('test')
train = train[:a.max_train] if a.max_train else train
test = random.sample(test, min(a.max_test, len(test))) if a.max_test else test
print(f'train {len(train)}  dev {len(dev)}  test {len(test)} clips   GPU: {gpu}')

proc = WhisperProcessor.from_pretrained(a.base, language='urdu', task='transcribe')
model = WhisperForConditionalGeneration.from_pretrained(a.base)
# Urdu for Punjabi too: Whisper has no Shahmukhi mode, and "ur" keeps the output in Arabic script
model.generation_config.language, model.generation_config.task = 'urdu', 'transcribe'
model.generation_config.forced_decoder_ids = model.config.forced_decoder_ids = None


def audio(row):
    x, sr = sf.read(data / row['path'], dtype='float32')
    assert sr == 16000, f"{row['path']}: {sr} Hz (prepare_dataset.py only lets 16 kHz through)"
    return x.mean(1) if x.ndim > 1 else x


def noisy(x):
    """Brown noise at 5-20 dB SNR, like voice_eval's noisy clips.
    ponytail: synthetic noise only; mix real tractor/tube-well/market recordings in here when we have them."""
    n = np.cumsum(np.random.randn(len(x))).astype('float32')
    n -= np.convolve(n, np.ones(400) / 400, 'same')  # remove drift, keep the low rumble
    snr = random.uniform(5, 20)
    return x + n * np.sqrt((x ** 2).mean() / ((n ** 2).mean() + 1e-9) / 10 ** (snr / 10))


class Clips(torch.utils.data.Dataset):
    def __init__(self, rows, augment):
        self.rows, self.augment = rows, augment

    def __len__(self):
        return len(self.rows)

    def __getitem__(self, i):
        x = audio(self.rows[i])
        return (noisy(x) if self.augment and random.random() < a.noise else x), self.rows[i]['text']


def collate(batch):
    xs, texts = zip(*batch)
    feats = proc.feature_extractor(list(xs), sampling_rate=16000, return_tensors='pt').input_features
    lab = proc.tokenizer(list(texts), return_tensors='pt', padding=True)
    labels = lab.input_ids.masked_fill(lab.attention_mask == 0, -100)
    if (labels[:, 0] == model.config.decoder_start_token_id).all():
        labels = labels[:, 1:]  # the model adds <|startoftranscript|> itself
    return {'input_features': feats, 'labels': labels}


@torch.no_grad()
def score(m, rows, name):
    """WER/CER per language on the test speakers (same normalisation as score_wer.py)."""
    m.eval()
    acc, hyps = defaultdict(lambda: [0, 0, 0, 0]), []
    for i in range(0, len(rows), 8):
        chunk = rows[i:i + 8]
        feats = proc.feature_extractor([audio(r) for r in chunk], sampling_rate=16000,
                                       return_tensors='pt').input_features.to(m.device, m.dtype)
        ids = m.generate(input_features=feats, language='urdu', task='transcribe', max_new_tokens=200)
        for r, h in zip(chunk, proc.batch_decode(ids, skip_special_tokens=True)):
            rw, hw = norm(r['text']), norm(h)
            for key in ('ALL', r['lang'] or '?'):
                c = acc[key]
                c[0] += edit(rw, hw); c[1] += len(rw)
                c[2] += edit(list(''.join(rw)), list(''.join(hw))); c[3] += len(''.join(rw))
            hyps.append({'path': r['path'], 'ref': r['text'], name: h})
    return {k: (100 * c[0] / max(c[1], 1), 100 * c[2] / max(c[3], 1)) for k, c in acc.items()}, hyps


out.mkdir(parents=True, exist_ok=True)
if gpu:
    model.to('cuda')
before, hyp_before = score(model, test, 'before') if test else ({}, [])
print('before:', before)

model = get_peft_model(model, LoraConfig(r=a.rank, lora_alpha=2 * a.rank, lora_dropout=0.05,
                                         target_modules=['q_proj', 'k_proj', 'v_proj', 'out_proj', 'fc1', 'fc2']))
model.print_trainable_parameters()
if gpu:  # gradient checkpointing needs the frozen encoder input to carry gradients
    model.base_model.model.model.encoder.conv1.register_forward_hook(lambda _m, _i, o: o.requires_grad_(True))
steps = max(1, int(len(train) * a.epochs / (a.batch * a.accum)))
args = Seq2SeqTrainingArguments(
    output_dir=str(out / 'checkpoints'), per_device_train_batch_size=a.batch, per_device_eval_batch_size=a.batch,
    gradient_accumulation_steps=a.accum, learning_rate=a.lr, warmup_steps=max(1, steps // 10),
    lr_scheduler_type='cosine', num_train_epochs=a.epochs, fp16=gpu, gradient_checkpointing=gpu,
    eval_strategy='epoch' if dev else 'no', save_strategy='epoch' if dev else 'no',
    load_best_model_at_end=bool(dev), metric_for_best_model='eval_loss', save_total_limit=2,
    logging_steps=10, remove_unused_columns=False, label_names=['labels'], report_to='none',
    dataloader_num_workers=2 if gpu else 0)
Seq2SeqTrainer(model=model, args=args, data_collator=collate, train_dataset=Clips(train, True),
               eval_dataset=Clips(dev, False) if dev else None).train()

model = model.merge_and_unload()
after, hyp_after = score(model, test, 'after') if test else ({}, [])
print('after:', after)
merged = out / 'merged'
model.save_pretrained(merged)
proc.save_pretrained(merged)
proc.feature_extractor.save_pretrained(merged)  # transformers 5 skips preprocessor_config.json; faster-whisper needs it

with open(out / 'test_hyps.csv', 'w', encoding='utf-8-sig', newline='') as f:
    w = csv.DictWriter(f, ['path', 'ref', 'before', 'after'])
    w.writeheader()
    w.writerows({**b, **c} for b, c in zip(hyp_before, hyp_after))
lines = [f'# {a.base} + LoRA r{a.rank}, {a.epochs} epochs, {len(train)} training clips', '',
         '| Test speakers | WER before | WER after | CER before | CER after |', '|---|---|---|---|---|']
lines += [f'| {k} | {before[k][0]:.1f}% | {after[k][0]:.1f}% | {before[k][1]:.1f}% | {after[k][1]:.1f}% |'
          for k in sorted(after)]
(out / 'results.md').write_text('\n'.join(lines) + '\n\n' + json.dumps(vars(a)) + '\n', encoding='utf-8')
print('\n'.join(lines))

# faster-whisper format, int8 for the CPU laptop (it also runs on GPU)
subprocess.run([sys.executable, '-m', 'ctranslate2.converters.transformers', '--model', str(merged), '--output_dir', str(out / 'ct2'),
                '--quantization', 'int8', '--force',
                '--copy_files', 'tokenizer.json', 'preprocessor_config.json'], check=True)
print('serve it with: STT_MODEL=' + str((out / 'ct2').resolve()))
