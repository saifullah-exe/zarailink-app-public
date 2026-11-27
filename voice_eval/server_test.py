"""End-to-end voice command test through the running voice server: audio -> server STT -> the app's matcher.

  voice_server\\run.bat                                   (start the server first)
  python voice_eval/server_test.py                         (voice_server .venv; every command row)
  python voice_eval/server_test.py --ids "c0[3-6]"         (only these statement ids, a regex)
  python voice_eval/server_test.py --clips D:/FYP/ZaraiLinkVoiceData/recordings/statements   (real recordings)

Without --clips each sentence is spoken by the Microsoft Urdu voices (needs internet, cached in --cache),
so this checks the pipeline and the phrasings, not real farmers. Transcripts go to --out (file,hyp,sec),
then voice_eval/statements_eval.dart scores them like the app would act on them.
"""
import argparse
import asyncio
import csv
import io
import re
import subprocess
import time
from pathlib import Path

import httpx
import soundfile as sf

EVAL = Path(__file__).resolve().parent
VOICES = {'asad': 'ur-PK-AsadNeural', 'uzma': 'ur-PK-UzmaNeural'}


async def synthesize(rows, cache: Path, voices):
    import edge_tts
    from faster_whisper.audio import decode_audio
    cache.mkdir(parents=True, exist_ok=True)
    out = []
    for r in rows:
        for v in voices:
            f = cache / f"{r['id']}_{v}_tts.wav"
            if not f.exists():
                mp3 = bytearray()
                async for chunk in edge_tts.Communicate(r['text'], VOICES[v]).stream():
                    if chunk['type'] == 'audio':
                        mp3 += chunk['data']
                sf.write(f, decode_audio(io.BytesIO(bytes(mp3)), sampling_rate=16000), 16000)
            out.append(f)
    return out


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument('--server', default='http://localhost:8000')
    ap.add_argument('--ids', default='.', help='regex on statement ids (default: all command rows)')
    ap.add_argument('--clips', help='folder of real recordings {id}_{speaker}_{condition}.wav instead of TTS')
    ap.add_argument('--voices', default='asad', help='TTS voices, comma separated: asad,uzma')
    ap.add_argument('--cache', default=str(EVAL / 'results' / 'server_test_audio'))
    ap.add_argument('--out', default=str(EVAL / 'results' / 'hyp_server.csv'))
    a = ap.parse_args()

    rows = [r for r in csv.DictReader(open(EVAL / 'test_statements.csv', encoding='utf-8-sig'))
            if r['feature'] == 'command' and re.match(a.ids, r['id'])]
    if a.clips:
        ids = {r['id'] for r in rows}
        files = [f for f in sorted(Path(a.clips).glob('*.wav')) if f.stem.split('_')[0] in ids]
    else:
        files = asyncio.run(synthesize(rows, Path(a.cache), a.voices.split(',')))
    if not files:
        raise SystemExit('no clips for these ids')
    print('server:', httpx.get(a.server + '/health', timeout=10).json())

    with open(a.out, 'w', newline='', encoding='utf-8') as fh:
        w = csv.writer(fh)
        w.writerow(['file', 'hyp', 'sec'])
        for n, f in enumerate(files, 1):
            t = time.perf_counter()
            with open(f, 'rb') as audio:
                r = httpx.post(a.server + '/api/v1/voice/stt', files={'audio': (f.name, audio, 'audio/wav')},
                                  timeout=300)
            r.raise_for_status()
            hyp = r.json()['text']
            w.writerow([f.name, hyp, round(time.perf_counter() - t, 1)])
            fh.flush()
            print(f'{n}/{len(files)} {f.name}: {hyp}', flush=True)
    # score with the app's own Dart code (same rules, same screen mask)
    subprocess.run(['dart', 'run', 'voice_eval/statements_eval.dart', a.out], cwd=EVAL.parent, shell=True)


if __name__ == '__main__':
    main()
