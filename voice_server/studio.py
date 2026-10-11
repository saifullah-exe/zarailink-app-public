"""ZaraiLink Voice Studio: the voice server (app.py) plus what the team needs to collect
recordings, check them, compare speech models and export a fine-tuning dataset.

    uvicorn studio:app --host 0.0.0.0 --port 8000        (run.bat / share.bat do this)

Pages: /studio (dashboard)  /record (record prompts)  /lab (what would the app do?)  / (quick test)
Env:   TEAM_CODE  password for everything except the endpoints the Flutter app calls;
                  always set it when the server is reachable by other people
       EVAL_DIR   data folder (default ../voice_eval)
"""
import base64
import csv
import io
import os
import re
import secrets
import subprocess
import sys
import tempfile
import threading
import time
import zipfile
from collections import defaultdict
from pathlib import Path

import soundfile as sf
from fastapi import File, Form, HTTPException, Request, UploadFile
from fastapi.responses import FileResponse, Response
from faster_whisper import WhisperModel
from faster_whisper.audio import decode_audio
from pydantic import BaseModel, Field
from starlette.background import BackgroundTask

from app import DEVICE, HERE, STT_MODEL, VOCAB, app, stt  # noqa: F401  (app is what uvicorn serves)

EVAL_DIR = Path(os.getenv('EVAL_DIR', HERE.parent / 'voice_eval'))
sys.path.insert(0, str(EVAL_DIR))
from score_wer import edit, norm  # noqa: E402  same scoring as the command-line tools

# ── Team password ─────────────────────────────────────────────────────────────
TEAM_CODE = os.getenv('TEAM_CODE', '')
if TEAM_CODE and len(TEAM_CODE) < 8:
    sys.exit('TEAM_CODE must be at least 8 characters: it protects real people\'s recordings')
OPEN = ('/api/v1/voice/', '/health')  # what the Flutter app calls; these keep no audio


@app.middleware('http')
async def team_only(request: Request, call_next):
    if not request.url.path.startswith(OPEN):
        # another website must not be able to post using a team member's saved password
        if request.method != 'GET' and request.headers.get('sec-fetch-site', 'none') not in ('same-origin', 'none'):
            return Response('cross-site request refused', 403)
        # a tunnel also connects from 127.0.0.1, but adds a forwarding header
        local = request.client.host in ('127.0.0.1', '::1') and 'x-forwarded-for' not in request.headers
        if not TEAM_CODE and not local:
            return Response('The Voice Studio is only open on the laptop it runs on. '
                            'To use it from other devices, start it with share.bat and a team code.', 403)
        if TEAM_CODE:
            given = ''
            auth = request.headers.get('authorization', '')
            if auth[:6].lower() == 'basic ':
                try:
                    given = base64.b64decode(auth[6:]).decode().partition(':')[2]
                except ValueError:
                    pass
            # ponytail: no lockout after wrong guesses; use a long code, add rate limiting if this ever faces strangers
            if not secrets.compare_digest(given.encode(), TEAM_CODE.encode()):
                return Response('Team code needed (any user name, the team code as password)', 401,
                                {'WWW-Authenticate': 'Basic realm="ZaraiLink Voice Studio"'})
    return await call_next(request)


# ── Recording sets ────────────────────────────────────────────────────────────
SAFE = re.compile(r'^[A-Za-z0-9-]{1,32}$')  # speaker / condition become part of a file name
NAME = re.compile(r'^[A-Za-z0-9]{1,16}_[A-Za-z0-9-]{1,32}_[A-Za-z0-9-]{1,32}\.wav$')  # {id}_{speaker}_{condition}.wav
LABEL = re.compile(r'^[A-Za-z0-9._-]{1,60}$')
# set -> (prompt file, folder the WAVs live in), both under EVAL_DIR
SETS = {
    'commands': ('commands.csv', 'recordings'),                      # 57-phrase test set (RESULTS.md)
    'statements': ('test_statements.csv', 'recordings/statements'),  # 97 statements with expected outcomes
    'punjabi': ('prompts_pa.csv', 'dataset/punjabi'),                # Punjabi training prompts (PUNJABI_DATASET.md)
    'synthetic': ('commands.csv', 'synthetic'),                      # TTS voices (make_synthetic.py): no speakers needed
}
RECORDABLE = ('commands', 'statements', 'punjabi')
SPEAKERS = EVAL_DIR / 'dataset' / 'speakers.csv'
RUNS = EVAL_DIR / 'results' / 'runs'  # {set}__{label}.csv: file,hyp,sec
LOCK = threading.Lock()  # one writer at a time for the small CSV files


def _set(name: str):
    if name not in SETS:
        raise HTTPException(400, f'set must be one of {sorted(SETS)}')
    prompts, folder = SETS[name]
    path = EVAL_DIR / prompts
    if not path.exists():
        raise HTTPException(404, f'{path} not found (set EVAL_DIR)')
    return {r['id']: r for r in csv.DictReader(open(path, encoding='utf-8-sig'))}, EVAL_DIR / folder


def _read_csv(path: Path) -> list[dict]:
    return list(csv.DictReader(open(path, encoding='utf-8-sig'))) if path.exists() else []


def _write_csv(path: Path, fields: list[str], rows: list[dict]):
    path.parent.mkdir(parents=True, exist_ok=True)
    with open(path, 'w', encoding='utf-8-sig', newline='') as f:
        w = csv.DictWriter(f, fields, extrasaction='ignore')
        w.writeheader()
        w.writerows(rows)


def _transcripts(folder: Path) -> dict[str, str]:
    """What was really said, per file (transcripts.csv: file,text). SKIP = unusable clip."""
    return {r['file']: (r.get('text') or '').strip() for r in _read_csv(folder / 'transcripts.csv')}


def _describe(file: str, prompts: dict, said: dict) -> dict | None:
    """A clip from its file name alone: the prompt it answers and the text it should be scored against."""
    if not NAME.match(file):
        return None
    pid, speaker, condition = file[:-4].split('_', 2)
    p = prompts.get(pid, {})
    text = said.get(file, '' if p.get('feature') == 'free' else p.get('text', ''))
    return {'file': file, 'id': pid, 'speaker': speaker, 'condition': condition, 'lang': p.get('lang', ''),
            'feature': p.get('feature') or p.get('category', ''), 'expect': p.get('expect', ''),
            'prompt': p.get('text', ''), 'text': '' if text == 'SKIP' else text,
            'reviewed': file in said, 'skip': text == 'SKIP'}


def _clips(name: str) -> list[dict]:
    prompts, folder = _set(name)
    said = _transcripts(folder)
    clips = []
    for wav in sorted(folder.glob('*.wav')):
        c = _describe(wav.name, prompts, said)
        if c:
            c['sec'] = round(max(wav.stat().st_size - 44, 0) / 32000, 1)  # 16 kHz 16-bit mono
            clips.append(c)
    return clips


# ── Pages ─────────────────────────────────────────────────────────────────────
@app.get('/studio')
def studio_page():
    return FileResponse(HERE / 'studio.html')


@app.get('/record')
def record_page():
    return FileResponse(HERE / 'record.html')


@app.get('/lab')
def lab_page():
    return FileResponse(HERE / 'lab.html')


@app.get('/lab/understand.js')
def lab_script():
    # the app's Dart understanding code compiled to JS (see voice_eval/lab/lab_main.dart)
    return FileResponse(HERE / 'lab' / 'understand.js', media_type='text/javascript')


# ── Recording (record.html, lab.html) ─────────────────────────────────────────
@app.get('/api/v1/eval/phrases')
def eval_phrases(set: str = 'commands', speaker: str = '', condition: str = ''):
    """All prompts of a set; `done` marks the ones this speaker already recorded in this condition."""
    prompts, folder = _set(set)
    done = []
    if SAFE.match(speaker) and SAFE.match(condition):
        done = [f.name.split('_')[0] for f in folder.glob(f'*_{speaker}_{condition}.wav')]
    return [{'id': r['id'], 'lang': r['lang'], 'text': r['text'], 'feature': r.get('feature', ''),
             'expect': r.get('expect', ''), 'done': r['id'] in done} for r in prompts.values()]


@app.post('/api/v1/eval/recording')
async def save_recording(audio: UploadFile = File(...), id: str = Form(...), speaker: str = Form(...),
                         condition: str = Form(...), set: str = Form('commands')):
    if set not in RECORDABLE:
        raise HTTPException(400, f'set must be one of {RECORDABLE}')
    prompts, folder = _set(set)
    if id not in prompts:
        raise HTTPException(400, 'unknown phrase id')
    if not (SAFE.match(speaker) and SAFE.match(condition)):
        raise HTTPException(400, 'speaker and condition: letters, digits and - only (max 32)')
    data = await audio.read()
    if not data or len(data) > 5_000_000:
        raise HTTPException(400, 'audio missing or larger than 5 MB')
    wave = decode_audio(io.BytesIO(data), sampling_rate=16000)  # any browser format -> 16 kHz mono
    if len(wave) < 16000 * 0.3:
        raise HTTPException(400, 'recording too short')
    out = folder / f'{id}_{speaker}_{condition}.wav'
    out.parent.mkdir(parents=True, exist_ok=True)
    sf.write(out, wave, 16000)
    return {'saved': out.name, 'seconds': round(len(wave) / 16000, 1)}


class LabVerdict(BaseModel):
    transcript: str
    verdict: str  # right | wrong
    statement_id: str = ''
    expect: str = ''
    app_did: str = ''
    note: str = ''


@app.post('/api/v1/eval/lab-log')
def lab_log(v: LabVerdict):
    """Appends one tested sentence to voice_eval/results/lab_log.csv (the misses list for fixing rules)."""
    if v.verdict not in ('right', 'wrong'):
        raise HTTPException(400, 'verdict must be right or wrong')
    out = EVAL_DIR / 'results' / 'lab_log.csv'
    out.parent.mkdir(parents=True, exist_ok=True)
    with LOCK:
        new = not out.exists()
        with open(out, 'a', encoding='utf-8-sig' if new else 'utf-8', newline='') as f:
            w = csv.writer(f)
            if new:
                w.writerow(['time', 'stt_model', 'statement_id', 'expect', 'transcript', 'app_did', 'verdict', 'note'])
            w.writerow([time.strftime('%Y-%m-%d %H:%M:%S'), STT_MODEL, v.statement_id, v.expect,
                        v.transcript, v.app_did, v.verdict, v.note[:300]])
    return {'logged': True}


# ── Dashboard ─────────────────────────────────────────────────────────────────
@app.get('/api/v1/studio/overview')
def overview():
    sets = {}
    for name in SETS:
        try:
            prompts, _ = _set(name)
        except HTTPException:
            continue
        clips = _clips(name)
        by_speaker = defaultdict(lambda: defaultdict(int))
        for c in clips:
            by_speaker[c['speaker']][c['condition']] += 1
        sets[name] = {'prompts': len(prompts), 'clips': len(clips),
                      'minutes': round(sum(c['sec'] for c in clips) / 60, 1),
                      'reviewed': sum(c['reviewed'] for c in clips), 'skipped': sum(c['skip'] for c in clips),
                      'by_speaker': by_speaker}
    return {'sets': sets, 'stt': STT_MODEL, 'device': DEVICE, 'protected': bool(TEAM_CODE)}


# ── Speaker sheet (codes, never names) ────────────────────────────────────────
class Speaker(BaseModel):
    speaker: str = Field(pattern=SAFE.pattern)
    split: str = Field('', pattern='^(train|dev|test|)$')
    gender: str = Field('', max_length=20)
    age_band: str = Field('', max_length=20)
    district: str = Field('', max_length=60)
    dialect: str = Field('', max_length=60)
    consent: str = Field('', max_length=20)  # "yes" once the signed form is filed
    notes: str = Field('', max_length=200)


@app.get('/api/v1/studio/speakers')
def get_speakers():
    return _read_csv(SPEAKERS)


@app.put('/api/v1/studio/speakers')
def put_speakers(rows: list[Speaker]):
    codes = [r.speaker for r in rows]
    if len(set(codes)) != len(codes):
        raise HTTPException(400, 'the same speaker code appears twice')
    with LOCK:
        _write_csv(SPEAKERS, list(Speaker.model_fields), [r.model_dump() for r in rows])
    return {'saved': len(rows)}


# ── Review: listen, fix the text, or skip ─────────────────────────────────────
@app.get('/api/v1/studio/clips')
def list_clips(set: str):
    return _clips(set)


@app.get('/api/v1/studio/audio/{set}/{file}')
def clip_audio(set: str, file: str):
    _, folder = _set(set)
    if not NAME.match(file) or not (folder / file).exists():
        raise HTTPException(404, 'no such clip')
    return FileResponse(folder / file, media_type='audio/wav')


class TranscriptIn(BaseModel):
    set: str
    file: str = Field(pattern=NAME.pattern)
    text: str = Field(max_length=500)  # what was said, or SKIP


@app.post('/api/v1/studio/transcript')
def save_transcript(body: TranscriptIn):
    _, folder = _set(body.set)
    if not (folder / body.file).exists():
        raise HTTPException(404, 'no such clip')
    text = ' '.join(body.text.split())
    if not text:
        raise HTTPException(400, 'text is empty (use SKIP for an unusable clip)')
    with LOCK:
        said = _transcripts(folder) | {body.file: text}
        _write_csv(folder / 'transcripts.csv', ['file', 'text'], [{'file': f, 'text': t} for f, t in sorted(said.items())])
    return {'saved': body.file}


# ── Models: transcribe a set with any Whisper model, compare the results ──────
MODEL_OK = re.compile(r'^[\w.:/\\ -]{1,200}$')  # a size (small), a Hugging Face repo, or a local CTranslate2 folder
JOB: dict = {'running': False}


class RunIn(BaseModel):
    set: str
    model: str
    label: str = ''
    prompt: bool = True  # farm-vocabulary hint, as the app's own requests use


def _run(folder: Path, out: Path, model_name: str, use_prompt: bool):
    try:
        model = stt if model_name == STT_MODEL else WhisperModel(
            model_name, device=DEVICE, compute_type='float16' if DEVICE == 'cuda' else 'int8')
        done = {r['file'] for r in _read_csv(out)}
        todo = [w for w in sorted(folder.glob('*.wav')) if NAME.match(w.name) and w.name not in done]
        JOB.update(total=len(todo) + len(done), done=len(done))
        out.parent.mkdir(parents=True, exist_ok=True)
        with open(out, 'a', encoding='utf-8' if done else 'utf-8-sig', newline='') as f:
            w = csv.writer(f)
            if not done:
                w.writerow(['file', 'hyp', 'sec'])
            for wav in todo:  # resumable: a stopped run continues where it left off
                if JOB.get('cancel'):
                    break
                t = time.perf_counter()
                # same decoding settings as /api/v1/voice/stt, so the scores are what the app would get
                segs, _ = model.transcribe(str(wav), language='ur', beam_size=5, vad_filter=True,
                                           without_timestamps=True, initial_prompt=VOCAB if use_prompt else None)
                w.writerow([wav.name, ' '.join(s.text.strip() for s in segs), round(time.perf_counter() - t, 2)])
                f.flush()
                JOB['done'] += 1
    except Exception as e:  # shown on the Models tab (bad model name, download failed, out of memory)
        JOB['error'] = f'{type(e).__name__}: {e}'[:500]
    finally:
        JOB['running'] = False


@app.post('/api/v1/studio/run')
def start_run(body: RunIn):
    _, folder = _set(body.set)
    model = body.model.strip()
    if not MODEL_OK.match(model):
        raise HTTPException(400, 'model: a Whisper size, a Hugging Face repo id or a folder path')
    parts = [p for p in re.split(r'[\\/]', model) if p]
    label = body.label.strip() or re.sub(r'[^A-Za-z0-9.-]+', '-', '-'.join(parts[-2:])) + ('-hint' if body.prompt else '')
    if not LABEL.match(label):
        raise HTTPException(400, 'label: letters, digits, . _ - only (max 60)')
    with LOCK:
        if JOB['running']:
            raise HTTPException(409, f"already running {JOB['label']} on {JOB['set']}")
        JOB.clear()
        JOB.update(running=True, set=body.set, model=model, label=label, done=0, total=0, started=time.time())
    threading.Thread(target=_run, args=(folder, RUNS / f'{body.set}__{label}.csv', model, body.prompt), daemon=True).start()
    return JOB


@app.get('/api/v1/studio/job')
def job():
    return JOB


@app.post('/api/v1/studio/job/cancel')
def cancel_job():
    JOB['cancel'] = True
    return JOB


@app.get('/api/v1/studio/results')
def results(set: str):
    """Every run on this set, clip by clip, with word/character error counts the page can sum over any filter."""
    prompts, folder = _set(set)
    said = _transcripts(folder)
    runs = []
    for path in sorted(RUNS.glob(f'{set}__*.csv')):
        rows = []
        for r in _read_csv(path):
            c = _describe(r.get('file', ''), prompts, said)
            if not c or not c['text']:  # skipped clip, or free speech nobody transcribed yet
                continue
            rw, hw = norm(c['text']), norm(r.get('hyp', ''))
            rc, hc = ''.join(rw), ''.join(hw)
            rows.append({k: c[k] for k in ('file', 'speaker', 'condition', 'lang', 'feature', 'expect')} | {
                'ref': c['text'], 'hyp': r.get('hyp', ''), 'sec': float(r.get('sec') or 0),
                'we': edit(rw, hw), 'wn': len(rw), 'ce': edit(list(rc), list(hc)), 'cn': len(rc)})
        runs.append({'label': path.stem.split('__', 1)[1], 'rows': rows})
    return runs


@app.post('/api/v1/studio/results/import')
async def import_results(set: str = Form(...), label: str = Form(...), file: UploadFile = File(...)):
    """Results made elsewhere (a GPU notebook, another model family): a CSV with columns file,hyp[,sec]."""
    _set(set)
    if not LABEL.match(label):
        raise HTTPException(400, 'label: letters, digits, . _ - only (max 60)')
    data = await file.read()
    if len(data) > 5_000_000:
        raise HTTPException(400, 'file larger than 5 MB')
    try:
        rows = [r for r in csv.DictReader(io.StringIO(data.decode('utf-8-sig')))
                if NAME.match(r.get('file') or '') and r.get('hyp') is not None]
    except (UnicodeDecodeError, csv.Error):
        raise HTTPException(400, 'not a UTF-8 CSV file')
    if not rows:
        raise HTTPException(400, 'no usable rows: need columns file,hyp with files named {id}_{speaker}_{condition}.wav')
    with LOCK:
        _write_csv(RUNS / f'{set}__{label}.csv', ['file', 'hyp', 'sec'], rows)
    return {'imported': len(rows)}


# ── Export for fine-tuning, and moving data between partners ──────────────────
@app.post('/api/v1/studio/export/dataset')
def build_dataset():
    """Runs voice_eval/finetune/prepare_dataset.py --zip and returns what it printed."""
    r = subprocess.run([sys.executable, str(EVAL_DIR / 'finetune' / 'prepare_dataset.py'), '--zip'],
                       capture_output=True, text=True, encoding='utf-8', errors='replace',
                       env=os.environ | {'PYTHONIOENCODING': 'utf-8'})
    return {'ok': r.returncode == 0, 'log': (r.stdout + r.stderr)[-6000:]}


@app.get('/api/v1/studio/export/dataset.zip')
def dataset_zip():
    path = EVAL_DIR / 'dataset' / 'manifest.zip'
    if not path.exists():
        raise HTTPException(404, 'build the dataset first')
    return FileResponse(path, filename='manifest.zip')


@app.get('/api/v1/studio/export/raw.zip')
def raw_zip():
    """Every recording, transcript and the speaker sheet: a backup, or what a partner sends to the dataset owner."""
    tmp = tempfile.NamedTemporaryFile(suffix='.zip', delete=False)
    with zipfile.ZipFile(tmp, 'w', zipfile.ZIP_DEFLATED) as z:
        for name in RECORDABLE:
            rel = SETS[name][1]
            for f in sorted((EVAL_DIR / rel).glob('*')):
                if NAME.match(f.name) or f.name == 'transcripts.csv':
                    z.write(f, f'{rel}/{f.name}')
        if SPEAKERS.exists():
            z.write(SPEAKERS, 'dataset/speakers.csv')
    tmp.close()
    return FileResponse(tmp.name, filename='zarailink_voice_data.zip', background=BackgroundTask(os.remove, tmp.name))


@app.post('/api/v1/studio/import/raw')
def import_raw(file: UploadFile = File(...)):
    """Merges a partner's raw.zip. Nothing existing is overwritten: clips, transcripts and
    speakers already here win, so partners must use different speaker codes."""
    folders = {SETS[n][1]: EVAL_DIR / SETS[n][1] for n in RECORDABLE}
    added = skipped = texts = speakers = 0
    try:
        z = zipfile.ZipFile(file.file)
    except zipfile.BadZipFile:
        raise HTTPException(400, 'not a zip file')
    with z, LOCK:
        for info in z.infolist():
            # only known names in known folders are read, so a hostile zip cannot write elsewhere
            rel, _, base = info.filename.rpartition('/')
            if rel in folders and NAME.match(base) and info.file_size <= 2_000_000:
                dest = folders[rel] / base
                data = z.read(info)
                if dest.exists() or data[:4] != b'RIFF':
                    skipped += 1
                    continue
                dest.parent.mkdir(parents=True, exist_ok=True)
                dest.write_bytes(data)
                added += 1
            elif info.file_size <= 5_000_000 and (
                    (rel in folders and base == 'transcripts.csv') or info.filename == 'dataset/speakers.csv'):
                try:
                    incoming = list(csv.DictReader(io.StringIO(z.read(info).decode('utf-8-sig'))))
                except (UnicodeDecodeError, csv.Error):
                    continue
                if base == 'transcripts.csv':
                    said = _transcripts(folders[rel])
                    new = {r['file']: ' '.join((r.get('text') or '').split())[:500] for r in incoming
                           if NAME.match(r.get('file') or '') and r['file'] not in said and (r.get('text') or '').strip()}
                    _write_csv(folders[rel] / 'transcripts.csv', ['file', 'text'],
                               [{'file': f, 'text': t} for f, t in sorted((said | new).items())])
                    texts += len(new)
                else:
                    have = _read_csv(SPEAKERS)
                    known = {r['speaker'] for r in have}
                    for r in incoming:
                        try:
                            s = Speaker(**{k: r.get(k) or '' for k in Speaker.model_fields})
                        except ValueError:
                            continue
                        if s.speaker not in known:
                            have.append(s.model_dump())
                            known.add(s.speaker)
                            speakers += 1
                    _write_csv(SPEAKERS, list(Speaker.model_fields), have)
    return {'clips_added': added, 'clips_skipped': skipped, 'transcripts_added': texts, 'speakers_added': speakers}
