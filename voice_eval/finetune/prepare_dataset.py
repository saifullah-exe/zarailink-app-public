"""Turns recordings into train/dev/test manifests for train_lora.py, split by speaker.

    python voice_eval/finetune/prepare_dataset.py                 # Punjabi prompts recorded on /record
    python voice_eval/finetune/prepare_dataset.py --zip           # + data.zip to upload to Colab/Kaggle

Inputs (all git-ignored, personal data):
  voice_eval/dataset/punjabi/{id}_{speaker}_{condition}.wav   recorded with /record, set "Punjabi training prompts"
  voice_eval/dataset/punjabi/transcripts*.csv file,text       what was really said, when it differs from the
                                                              prompt, and the words of every free-speech answer;
                                                              text SKIP drops a bad recording (the Studio's Review
                                                              tab writes one transcripts_{speaker}.csv per speaker)
  voice_eval/dataset/speakers*.csv            speaker,split,… split = train | dev | test (one per speaker;
                                                              the Studio keeps one sheet per team member)

Output: voice_eval/dataset/manifest/{train,dev,test}.csv (path,text,speaker,condition,lang,feature,id)
with the audio linked into manifest/audio/, so the folder (or data.zip) is self-contained.
The frozen test sets (commands.csv, test_statements.csv recordings) are never put in training.
"""
import argparse
import csv
import os
import shutil
import sys
from collections import Counter, defaultdict
from pathlib import Path

import soundfile as sf

EVAL = Path(__file__).resolve().parent.parent
ap = argparse.ArgumentParser()
ap.add_argument('--source', action='append', metavar='FOLDER=PROMPTS.csv',
                help='recordings folder and its prompt file (default: dataset/punjabi=prompts_pa.csv); repeatable')
ap.add_argument('--speakers', default=str(EVAL / 'dataset'), help='a speakers CSV, or a folder with speakers*.csv files')
ap.add_argument('--out', default=str(EVAL / 'dataset' / 'manifest'))
ap.add_argument('--zip', action='store_true', help='also write <out>.zip for uploading')
a = ap.parse_args()
sources = a.source or [f"{EVAL / 'dataset' / 'punjabi'}={EVAL / 'prompts_pa.csv'}"]

sheets = sorted(Path(a.speakers).glob('speakers*.csv')) if Path(a.speakers).is_dir() else [Path(a.speakers)]
split_of = {r['speaker']: (r.get('split') or '').strip()
            for sheet in sheets for r in csv.DictReader(open(sheet, encoding='utf-8-sig')) if r.get('speaker')}
bad = {s for s, v in split_of.items() if v not in ('train', 'dev', 'test')}
if bad:
    sys.exit(f'speaker sheet: choose train, dev or test for {sorted(bad)}')

out = Path(a.out)
if out.exists():
    shutil.rmtree(out)
(out / 'audio').mkdir(parents=True)
rows, problems = defaultdict(list), []
for src in sources:
    folder, prompts = (Path(p) for p in src.split('='))
    prompt = {r['id']: r for r in csv.DictReader(open(prompts, encoding='utf-8-sig'))}
    said = {r['file']: (r.get('text') or r.get('hyp') or '').strip()
            for fixes in sorted(folder.glob('transcripts*.csv'))
            for r in csv.DictReader(open(fixes, encoding='utf-8-sig')) if r.get('file')}
    for wav in sorted(folder.glob('*.wav')):
        pid, speaker, condition = wav.stem.split('_', 2)
        p = prompt.get(pid)
        text = said.get(wav.name, '' if p is None or p.get('feature') == 'free' else p['text'])
        if text == 'SKIP':
            continue
        if speaker not in split_of:
            problems.append(f'{wav.name}: speaker {speaker} is not in the speaker sheet')
            continue
        if not text:  # free-speech answers have no prompt text: transcribe them first
            problems.append(f'{wav.name}: no transcript (type it on the Studio Review tab)')
            continue
        info = sf.info(str(wav))
        if info.samplerate != 16000 or info.duration > 30:
            problems.append(f'{wav.name}: {info.samplerate} Hz, {info.duration:.1f} s (need 16 kHz, max 30 s)')
            continue
        dest = out / 'audio' / wav.name
        try:
            os.link(wav, dest)  # no second copy on the same drive
        except OSError:
            shutil.copy2(wav, dest)
        rows[split_of[speaker]].append({
            'path': f'audio/{wav.name}', 'text': text, 'speaker': speaker, 'condition': condition,
            'lang': p['lang'] if p else '', 'feature': p.get('feature', '') if p else '', 'id': pid,
            'sec': round(info.duration, 2)})

for split in ('train', 'dev', 'test'):
    with open(out / f'{split}.csv', 'w', encoding='utf-8', newline='') as f:
        w = csv.DictWriter(f, ['path', 'text', 'speaker', 'condition', 'lang', 'feature', 'id', 'sec'])
        w.writeheader()
        w.writerows(rows[split])
    r = rows[split]
    print(f'{split:5} {len(r):5} clips  {sum(x["sec"] for x in r) / 3600:5.2f} h  '
          f'{len({x["speaker"] for x in r})} speakers  {dict(Counter(x["condition"] for x in r))}')
for msg in problems:
    print('SKIPPED', msg)
if not rows['train']:
    sys.exit('no training clips')
if a.zip:
    print('wrote', shutil.make_archive(str(out), 'zip', out))
