"""Transcribe recordings with a Whisper model (pip install faster-whisper).

  python transcribe.py recordings/ out.csv --model large-v3
"""
import argparse, csv, time
from pathlib import Path
from faster_whisper import WhisperModel

ap = argparse.ArgumentParser()
ap.add_argument('folder'); ap.add_argument('out'); ap.add_argument('--model', default='large-v3')
ap.add_argument('--prompt', action='store_true', help='bias decoding with farm vocabulary (A/B test it)')
a = ap.parse_args()
VOCAB = 'منڈی، گندم، کنک، کپاس، مکئی، چاول، آلو، مٹی، کھاد، کنگی، سنڈی، ریٹ، من، روپے، آفر، کاؤنٹر آفر۔'
m = WhisperModel(a.model, compute_type='int8')
# resumable: clips already in the output file are skipped, new rows are appended
out = Path(a.out)
done = {r['file'] for r in csv.DictReader(open(out, encoding='utf-8-sig'))} if out.exists() else set()
with open(out, 'a', encoding='utf-8-sig' if not done else 'utf-8', newline='') as f:
    w = csv.writer(f)
    if not done:
        w.writerow(['file', 'hyp', 'sec'])
    for p in sorted(Path(a.folder).glob('*.wav')):
        if p.name in done:
            continue
        # no Shahmukhi mode in Whisper: force Urdu so Punjabi output stays in Arabic script
        t = time.perf_counter()
        segs, _ = m.transcribe(str(p), language='ur', beam_size=5, vad_filter=True,
                               without_timestamps=True, initial_prompt=VOCAB if a.prompt else None)
        hyp = ' '.join(s.text.strip() for s in segs)
        w.writerow([p.name, hyp, round(time.perf_counter() - t, 2)])
        f.flush()
        print(p.name, flush=True)
