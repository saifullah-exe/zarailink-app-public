"""ZaraiLink voice service (SDS SI-6 / SI-7): speech-to-text and Urdu text-to-speech.

    pip install fastapi uvicorn python-multipart faster-whisper transformers torch soundfile
    uvicorn app:app --host 0.0.0.0 --port 8000

Env: STT_MODEL (default large-v3-turbo; a local CTranslate2 folder also works).
"""
import csv
import io
import json
import os
import re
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
from faster_whisper.audio import decode_audio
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

app = FastAPI(title='ZaraiLink voice')


@app.post('/api/v1/voice/stt')
async def transcribe(audio: UploadFile = File(...), prompt: bool = Form(True)):
    data = await audio.read()
    if not data or len(data) > 5_000_000:
        raise HTTPException(400, 'audio missing or larger than 5 MB')
    suffix = os.path.splitext(audio.filename or '')[1] or '.wav'
    with tempfile.NamedTemporaryFile(suffix=suffix, delete=False) as f:
        f.write(data)
    start = time.perf_counter()
    try:
        segments, info = stt.transcribe(
            f.name, language='ur', beam_size=5, vad_filter=True, without_timestamps=True,
            initial_prompt=VOCAB if prompt else None)
        text = ' '.join(s.text.strip() for s in segments)
    finally:
        os.remove(f.name)  # SDS HI-3: audio is not kept after transcription
    return {'text': text, 'duration_s': round(info.duration, 2),
            'elapsed_s': round(time.perf_counter() - start, 2)}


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


# ── Recording real speakers for voice_eval (TRAINING_PLAN.md §4) ─────────────
EVAL_DIR = Path(os.getenv('EVAL_DIR', HERE.parent / 'voice_eval'))
SAFE = re.compile(r'^[A-Za-z0-9-]{1,32}$')  # speaker / condition become part of a file name


def _phrases():
    path = EVAL_DIR / 'commands.csv'
    if not path.exists():
        raise HTTPException(404, f'{path} not found (set EVAL_DIR)')
    return list(csv.DictReader(open(path, encoding='utf-8-sig')))


@app.get('/record')
def record_page():
    return FileResponse(HERE / 'record.html')


@app.get('/api/v1/eval/phrases')
def eval_phrases(speaker: str = '', condition: str = ''):
    """All test phrases; `done` marks the ones this speaker already recorded in this condition."""
    done = set()
    if SAFE.match(speaker) and SAFE.match(condition):
        done = {f.name.split('_')[0] for f in (EVAL_DIR / 'recordings').glob(f'*_{speaker}_{condition}.wav')}
    return [{'id': r['id'], 'lang': r['lang'], 'text': r['text'], 'done': r['id'] in done} for r in _phrases()]


@app.post('/api/v1/eval/recording')
async def save_recording(audio: UploadFile = File(...), id: str = Form(...),
                         speaker: str = Form(...), condition: str = Form(...)):
    if id not in {r['id'] for r in _phrases()}:
        raise HTTPException(400, 'unknown phrase id')
    if not (SAFE.match(speaker) and SAFE.match(condition)):
        raise HTTPException(400, 'speaker and condition: letters, digits and - only (max 32)')
    data = await audio.read()
    if not data or len(data) > 5_000_000:
        raise HTTPException(400, 'audio missing or larger than 5 MB')
    wave = decode_audio(io.BytesIO(data), sampling_rate=16000)  # any browser format -> 16 kHz mono
    if len(wave) < 16000 * 0.3:
        raise HTTPException(400, 'recording too short')
    out = EVAL_DIR / 'recordings' / f'{id}_{speaker}_{condition}.wav'
    out.parent.mkdir(parents=True, exist_ok=True)
    sf.write(out, wave, 16000)
    return {'saved': out.name, 'seconds': round(len(wave) / 16000, 1)}


@app.get('/')
def test_page():
    return FileResponse(HERE / 'test.html')


@app.get('/health')
def health():
    return {'stt': STT_MODEL, 'tts': TTS_MODEL, 'device': DEVICE}
