"""ZaraiLink voice service (SDS SI-6 / SI-7): speech-to-text and Urdu text-to-speech.

    pip install -r requirements.txt
    uvicorn app:app --host 0.0.0.0 --port 8000

This file alone is what the Flutter app needs (and what colab_voice_server.ipynb runs).
studio.py adds the team's recording, review and model-comparison pages on top of it.

Env: STT_MODEL (default large-v3-turbo; a local CTranslate2 folder also works).
"""
import io
import json
import logging
import os
import tempfile
import time
import urllib.request
from pathlib import Path

HERE = Path(__file__).parent
os.environ.setdefault('HF_HOME', str(HERE / 'models'))  # keep downloads off the small C: drive

import edge_tts
import soundfile as sf
import torch
from fastapi import FastAPI, File, Form, HTTPException, UploadFile
from fastapi.concurrency import run_in_threadpool
from fastapi.responses import FileResponse, Response
from faster_whisper import WhisperModel
from pydantic import BaseModel
from transformers import AutoTokenizer, VitsModel

DEVICE = 'cuda' if torch.cuda.is_available() else 'cpu'
STT_MODEL = os.getenv('STT_MODEL', 'large-v3-turbo')
# Biases decoding toward farm words; switch off per request to A/B it.
VOCAB = 'منڈی، گندم، کنک، کپاس، مکئی، چاول، آلو، مٹی، کھاد، کنگی، سنڈی، ریٹ، من، روپے، آفر، کاؤنٹر آفر۔'
# Speech output engines: mms (local, small, robotic), parler (local, parler_server.py on
# PARLER_URL), edge (Microsoft neural voices, online, needs internet).
TTS_MODEL = 'facebook/mms-tts-urd-script_arabic'
PARLER_URL = os.getenv('PARLER_URL', 'http://127.0.0.1:8001')
EDGE_VOICES = {'ur-PK-AsadNeural', 'ur-PK-UzmaNeural'}

stt = WhisperModel(STT_MODEL, device=DEVICE, compute_type='float16' if DEVICE == 'cuda' else 'int8')
tts_tok = AutoTokenizer.from_pretrained(TTS_MODEL)
tts = VitsModel.from_pretrained(TTS_MODEL).to(DEVICE)

log = logging.getLogger('uvicorn.error')  # printed with the server's own lines
app = FastAPI(title='ZaraiLink voice')


@app.post('/api/v1/voice/stt')
async def transcribe(audio: UploadFile = File(...), prompt: bool = Form(True), lang: str = Form('ur')):
    # 'ur' also covers Punjabi: Whisper's own 'pa' writes Gurmukhi, the app needs Shahmukhi
    if lang not in ('ur', 'en'):
        raise HTTPException(400, "lang must be 'ur' or 'en'")
    data = await audio.read()
    if not data or len(data) > 5_000_000:
        raise HTTPException(400, 'audio missing or larger than 5 MB')
    suffix = os.path.splitext(audio.filename or '')[1] or '.wav'
    with tempfile.NamedTemporaryFile(suffix=suffix, delete=False) as f:
        f.write(data)
    start = time.perf_counter()
    try:
        segments, info = stt.transcribe(
            f.name, language=lang, beam_size=5, vad_filter=True, without_timestamps=True,
            initial_prompt=VOCAB if prompt and lang == 'ur' else None)  # Urdu hint would pull English into Urdu script
        text = ' '.join(s.text.strip() for s in segments)
    finally:
        os.remove(f.name)  # SDS HI-3: audio is not kept after transcription
    elapsed = round(time.perf_counter() - start, 2)
    log.info('stt lang=%s audio=%.1fs took=%.1fs: %s', lang, info.duration, elapsed, text)
    return {'text': text, 'duration_s': round(info.duration, 2), 'elapsed_s': elapsed}


class TtsIn(BaseModel):
    text: str
    engine: str = 'edge'  # edge | parler | mms
    voice: str = 'ur-PK-AsadNeural'  # edge only
    description: str | None = None  # parler only: voice described in English


def _mms(text: str) -> bytes:
    inputs = tts_tok(text, return_tensors='pt').to(DEVICE)
    with torch.no_grad():
        wave = tts(**inputs).waveform[0].cpu().numpy()
    buf = io.BytesIO()
    sf.write(buf, wave, tts.config.sampling_rate, format='WAV')
    return buf.getvalue()


def _parler(text: str, description: str | None) -> bytes:
    body = {'text': text} | ({'description': description} if description else {})
    req = urllib.request.Request(f'{PARLER_URL}/tts', data=json.dumps(body).encode(),
                                 headers={'Content-Type': 'application/json'})
    try:
        return urllib.request.urlopen(req, timeout=300).read()
    except OSError as e:
        raise HTTPException(503, f'Parler server not reachable at {PARLER_URL}: {e}')


async def _edge(text: str, voice: str) -> bytes:
    if voice not in EDGE_VOICES:
        raise HTTPException(400, f'voice must be one of {sorted(EDGE_VOICES)}')
    out = bytearray()
    try:
        async for chunk in edge_tts.Communicate(text, voice).stream():
            if chunk['type'] == 'audio':
                out += chunk['data']
    except Exception as e:  # network / service errors
        raise HTTPException(503, f'Edge TTS failed (internet needed): {e}')
    return bytes(out)


@app.post('/api/v1/voice/tts')
async def speak(body: TtsIn):
    if not body.text.strip() or len(body.text) > 500:
        raise HTTPException(400, 'text empty or longer than 500 characters')
    if body.engine == 'edge':
        return Response(await _edge(body.text, body.voice), media_type='audio/mpeg')
    if body.engine == 'parler':
        return Response(await run_in_threadpool(_parler, body.text, body.description), media_type='audio/wav')
    if body.engine == 'mms':
        return Response(await run_in_threadpool(_mms, body.text), media_type='audio/wav')
    raise HTTPException(400, 'engine must be mms, parler or edge')


@app.get('/')
def test_page():
    return FileResponse(HERE / 'test.html')


@app.get('/health')
def health():
    return {'stt': STT_MODEL, 'tts': TTS_MODEL, 'device': DEVICE}
