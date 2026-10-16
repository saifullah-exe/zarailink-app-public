"""Indic Parler-TTS (Urdu) in its own environment, because it pins old transformers.

    .venv-parler\\Scripts\\python -m uvicorn parler_server:app --port 8001

app.py forwards engine="parler" requests here.
"""
import io
import os
from pathlib import Path

os.environ.setdefault('HF_HOME', str(Path(__file__).parent / 'models'))

import soundfile as sf
import torch
from fastapi import FastAPI
from fastapi.responses import Response
from parler_tts import ParlerTTSForConditionalGeneration
from pydantic import BaseModel
from transformers import AutoTokenizer

MODEL = 'ai4bharat/indic-parler-tts'
DEFAULT_VOICE = ('A male speaker speaks Urdu slowly and clearly with a calm, moderate pitch. '
                 'The recording is of very high quality, with very clear audio and no background noise.')

torch.set_num_threads(os.cpu_count() or 4)
model = ParlerTTSForConditionalGeneration.from_pretrained(MODEL).eval()
tok = AutoTokenizer.from_pretrained(MODEL)
desc_tok = AutoTokenizer.from_pretrained(model.config.text_encoder._name_or_path)

app = FastAPI(title='ZaraiLink Parler TTS')


class In(BaseModel):
    text: str
    description: str = DEFAULT_VOICE


@app.post('/tts')
def tts(body: In):
    d = desc_tok(body.description, return_tensors='pt')
    p = tok(body.text, return_tensors='pt')
    with torch.no_grad():
        audio = model.generate(input_ids=d.input_ids, attention_mask=d.attention_mask,
                               prompt_input_ids=p.input_ids, prompt_attention_mask=p.attention_mask)
    buf = io.BytesIO()
    sf.write(buf, audio.cpu().numpy().squeeze(), model.config.sampling_rate, format='WAV')
    return Response(buf.getvalue(), media_type='audio/wav')
