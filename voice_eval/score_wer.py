"""WER/CER per language and category (and condition, if in the filename).

  python score_wer.py hyp.csv        # hyp.csv columns: file,hyp   (file = n01_spk1_quiet.wav)

Recording names: {id}_{speaker}_{condition}.wav, e.g. m03_spk2_field.wav
"""
import csv, re, sys
from collections import defaultdict
from pathlib import Path

def norm(s):
    s = re.sub('[ً-ٰٟ]', '', s.lower())
    s = s.replace('ي', 'ی').replace('ك', 'ک').replace('ۃ', 'ہ').replace('ة', 'ہ').replace('ھ', 'ہ')
    return re.sub(r'[^\w\s]', ' ', s).split()

def edit(a, b):
    d = list(range(len(b) + 1))
    for i, x in enumerate(a, 1):
        prev, d[0] = d[0], i
        for j, y in enumerate(b, 1):
            prev, d[j] = d[j], min(d[j] + 1, d[j - 1] + 1, prev + (x != y))
    return d[-1]

if __name__ == '__main__':  # norm() and edit() are also used by finetune/train_lora.py
    ref = {r['id']: r for r in csv.DictReader(open(Path(__file__).with_name('commands.csv'), encoding='utf-8-sig'))}
    acc = defaultdict(lambda: [0, 0, 0, 0])  # word errs, words, char errs, chars
    for r in csv.DictReader(open(sys.argv[1], encoding='utf-8-sig')):
        cid, _, cond = Path(r['file']).stem.split('_', 2) if r['file'].count('_') >= 2 else (Path(r['file']).stem, '', 'na')
        if cid not in ref: continue
        rw, hw = norm(ref[cid]['text']), norm(r['hyp'])
        rc, hc = list(''.join(rw)), list(''.join(hw))
        for key in ('ALL', ref[cid]['lang'], ref[cid]['category'], 'cond:' + cond):
            a = acc[key]; a[0] += edit(rw, hw); a[1] += len(rw); a[2] += edit(rc, hc); a[3] += len(rc)
    for k, a in sorted(acc.items()):
        print(f'{k:14} WER {100*a[0]/a[1]:6.1f}%   CER {100*a[2]/a[3]:6.1f}%   ({a[1]} words)')
