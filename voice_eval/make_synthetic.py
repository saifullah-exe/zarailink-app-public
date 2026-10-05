"""Synthetic stand-in recordings until real speakers are recorded.

Reads commands.csv, speaks every row with the two Microsoft Urdu neural voices
(needs internet) and writes 16 kHz mono WAVs named like real recordings:
  {id}_{voice}_clean.wav  and  {id}_{voice}_noisy.wav  (brown noise at 10 dB SNR)

  python voice_eval/make_synthetic.py out_folder      (run with voice_server's .venv)

Scores from these are a pipeline check, not real-world accuracy: a TTS voice is
far cleaner than a farmer in a field, and it reads Punjabi rows with Urdu sounds.
"""
import asyncio
import csv
import io
import sys
from pathlib import Path

import edge_tts
import numpy as np
import soundfile as sf
from faster_whisper.audio import decode_audio

VOICES = {'asad': 'ur-PK-AsadNeural', 'uzma': 'ur-PK-UzmaNeural'}
SNR_DB = 10
rng = np.random.default_rng(0)


async def mp3(text: str, voice: str) -> bytes:
    out = bytearray()
    async for chunk in edge_tts.Communicate(text, voice).stream():
        if chunk['type'] == 'audio':
            out += chunk['data']
    return bytes(out)


def brown_noise(n: int) -> np.ndarray:
    x = np.cumsum(rng.standard_normal(n))
    x -= np.convolve(x, np.ones(400) / 400, mode='same')  # remove drift
    return x / (np.abs(x).max() + 1e-9)


async def main(out: Path):
    out.mkdir(parents=True, exist_ok=True)
    rows = list(csv.DictReader(open(Path(__file__).with_name('commands.csv'), encoding='utf-8-sig')))
    for r in rows:
        for short, voice in VOICES.items():
            clean_path = out / f"{r['id']}_{short}_clean.wav"
            if clean_path.exists():
                continue
            audio = decode_audio(io.BytesIO(await mp3(r['text'], voice)), sampling_rate=16000)
            sf.write(clean_path, audio, 16000)
            noise = brown_noise(len(audio))
            scale = np.sqrt(np.mean(audio ** 2) / (np.mean(noise ** 2) * 10 ** (SNR_DB / 10)))
            sf.write(out / f"{r['id']}_{short}_noisy.wav", np.clip(audio + scale * noise, -1, 1), 16000)
        print(r['id'], flush=True)


if __name__ == '__main__':
    asyncio.run(main(Path(sys.argv[1])))
