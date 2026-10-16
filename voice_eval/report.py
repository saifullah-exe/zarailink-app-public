"""One markdown table for every voice_eval/results/hyp_*.csv.

  python voice_eval/report.py            (from zarailink-app/, needs dart on PATH)
"""
import csv
import re
import statistics
import subprocess
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent


def run(cmd):
    out = subprocess.run(cmd, cwd=ROOT, capture_output=True, text=True, encoding='utf-8', shell=sys.platform == 'win32')
    return out.stdout


def pct(pattern, text):
    m = re.search(pattern, text)
    return m.group(1) + '%' if m else '–'


rows = []
for hyp in sorted((ROOT / 'voice_eval/results').glob('hyp_*.csv')):
    rel = hyp.relative_to(ROOT).as_posix()
    data = list(csv.DictReader(open(hyp, encoding='utf-8-sig')))
    if not data:
        continue
    wer = run([sys.executable, 'voice_eval/score_wer.py', rel])
    intent = run(['dart', 'run', 'voice_eval/intent_eval.dart', rel])
    mandate = run(['dart', 'run', 'voice_eval/mandate_stt_eval.dart', rel])
    secs = sorted(float(r['sec']) for r in data if r.get('sec'))
    rows.append([
        hyp.stem.removeprefix('hyp_'), str(len(data)),
        pct(r'(?m)^ur\s+WER\s+([\d.]+)%', wer), pct(r'(?m)^pa\s+WER\s+([\d.]+)%', wer),
        pct(r'(?m)^ALL\s+WER\s+[\d.]+%\s+CER\s+([\d.]+)%', wer),
        pct(r'intent accuracy ALL\s+\d+/\d+ = ([\d.]+)%', intent),
        pct(r'intent accuracy noisy\s+\d+/\d+ = ([\d.]+)%', intent),
        pct(r'mandate rows fully correct: \d+/\d+ = ([\d.]+)%', mandate),
        f'{statistics.median(secs):.1f} s' if secs else '–',
    ])

head = ['model', 'clips', 'Urdu WER', 'Punjabi WER', 'CER (all)', 'commands routed',
        'commands (noisy)', 'mandates parsed', 'median time/clip']
print('| ' + ' | '.join(head) + ' |')
print('|' + '---|' * len(head))
for r in rows:
    print('| ' + ' | '.join(r) + ' |')
