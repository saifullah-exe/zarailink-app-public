"""Score the offline command network on REAL recordings (never trained on).

  python voice_eval/intent_net/eval.py D:/FYP/ZaraiLinkVoiceData/recordings/statements [more folders]

Clips are named like Voice Studio saves them, {prompt id}_{speaker}_{condition}.wav. The expected
command comes from nav_commands.csv (label), test_statements.csv / prompts_pa.csv (action=...).
Prompts whose action is not a command the network knows count as 'unknown' (questions, free talk).
Prints accuracy per speaker with the farmer-screen mask, how often a non-command was taken as a
command (false accepts), and what the app would do at the confidence thresholds.
"""
import csv
import json
import sys
from collections import defaultdict
from pathlib import Path

import numpy as np
import torch

import train

ACT, ASK = 0.85, 0.5  # same thresholds as lib/core/voice/offline_intent.dart
FARMER = {'home', 'soil', 'disease', 'aiHelp', 'profile', 'marketplace', 'crop', 'insights', 'reels', 'cropHub',
          'planting', 'addCrop', 'negotiations', 'orders', 'reelsSearch', 'uploadReel', 'back', 'logout', 'guide',
          'newListing', 'myReels', 'savedReels', 'language', 'unknown'}


def expected(labels):
    exp = {r['id']: r['label']
           for r in csv.DictReader(train.HERE.parent.joinpath('nav_commands.csv').open(encoding='utf-8-sig'))}
    for name in ('test_statements.csv', 'prompts_pa.csv'):
        for r in csv.DictReader(train.HERE.parent.joinpath(name).open(encoding='utf-8-sig')):
            action = dict(kv.split('=', 1) for kv in r['expect'].split(';') if '=' in kv).get('action')
            if r['feature'] in ('command', 'faq', 'free', 'listing'):
                exp[r['id']] = action if action in labels else 'unknown'
    return exp


def main(folders):
    labels = json.loads((train.OUT / 'labels.json').read_text(encoding='utf-8'))
    head = train.Head(len(labels))
    head.load_state_dict(torch.load(train.OUT / 'head.pt'))
    head.eval()
    exp = expected(set(labels))
    files = [(f, exp[f.stem.split('_')[0]]) for d in folders for f in sorted(Path(d).glob('*.wav'))
             if f.stem.split('_')[0] in exp]
    if not files:
        sys.exit('no clips with a known prompt id')
    front = train.frontend()
    H = train.encode(front, [train.trim_and_pad(train.load(f)) for f, _ in files])
    with torch.no_grad():
        logits = head(torch.tensor(H).float())
    mask = torch.tensor([l in FARMER for l in labels])
    probs = torch.softmax(logits.masked_fill(~mask, -1e9), 1).numpy()
    by_spk = defaultdict(lambda: [0, 0])
    acted = wrong_act = asked = fa = n_unknown = 0
    for (f, want), p in zip(files, probs):
        got, conf = labels[p.argmax()], p.max()
        spk = f.stem.split('_')[1]
        by_spk[spk][0] += got == want
        by_spk[spk][1] += 1
        if want == 'unknown':
            n_unknown += 1
            fa += got != 'unknown' and conf >= ACT
        elif got != 'unknown' and conf >= ACT:
            acted += 1
            wrong_act += got != want
        elif got != 'unknown' and conf >= ASK:
            asked += 1
        if got != want:
            print(f'MISS {f.name}: want {want}, got {got} ({conf:.2f})')
    total = sum(n for _, n in by_spk.values())
    print(f'\nclips {total}, accuracy {sum(c for c, _ in by_spk.values()) / total:.1%}')
    for s, (c, n) in sorted(by_spk.items()):
        print(f'  {s}: {c}/{n} = {c / n:.1%}')
    print(f'acted directly: {acted} (wrong {wrong_act}); asked "did you mean": {asked}')
    if n_unknown:
        print(f'non-commands taken as a command: {fa}/{n_unknown}')


if __name__ == '__main__':
    main(sys.argv[1:])
