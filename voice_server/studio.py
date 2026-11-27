"""ZaraiLink Voice Studio: the voice server (app.py) plus what the team needs to collect
recordings, check them, compare speech models and export a fine-tuning dataset.

    uvicorn studio:app --host 0.0.0.0 --port 8000        (run.bat / share.bat do this)

Pages: /studio (dashboard)  /record (record prompts)  /lab (what would the app do?)  / (quick test)
Settings come from the environment or, per laptop, from voice_server/local.env (git-ignored,
see local.env.example):
       TEAM_CODE       password for everything except the endpoints the Flutter app calls;
                       required when the server is reachable by other devices (share.bat)
       DATA_DIR        where recordings, transcripts, speaker sheets and model results are kept:
                       a folder on this laptop, outside the repo so git can never delete it.
                       Default: EVAL_DIR.
       SPEAKER_PREFIX  this member's prefix (she, sai, shm): recordings made through this laptop
                       must use codes like sai01. A member owns their speakers: zips carry only
                       the owner's data, so merging laptops never conflicts
       EVAL_DIR        prompts and scripts (default ../voice_eval)
"""
import base64
import csv
import io
import json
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

if (HERE / 'local.env').exists():  # KEY=value lines; a value already in the environment wins
    for _line in (HERE / 'local.env').read_text(encoding='utf-8-sig').splitlines():
        _key, _eq, _value = _line.partition('=')
        if _eq and not _line.lstrip().startswith('#'):
            os.environ.setdefault(_key.strip(), _value.strip())

EVAL_DIR = Path(os.getenv('EVAL_DIR', HERE.parent / 'voice_eval'))
DATA_DIR = Path(os.getenv('DATA_DIR') or EVAL_DIR)
if not DATA_DIR.is_dir():
    sys.exit(f'Data folder not found: {DATA_DIR}\nCheck DATA_DIR in voice_server/local.env (create the folder if it is new)')
PREFIX = os.getenv('SPEAKER_PREFIX', '')
if PREFIX and not re.fullmatch('[a-z]{2,8}', PREFIX):
    sys.exit('SPEAKER_PREFIX must be 2-8 small letters, e.g. sai')
sys.path.insert(0, str(EVAL_DIR))
from score_wer import edit, norm  # noqa: E402  same scoring as the command-line tools

# ── Team password ─────────────────────────────────────────────────────────────
TEAM_CODE = os.getenv('TEAM_CODE', '')
if os.getenv('SHARE') and not TEAM_CODE:
    sys.exit('share.bat needs a team code: put TEAM_CODE=... in voice_server/local.env, or run share.bat <code>')
if TEAM_CODE and len(TEAM_CODE) < 8:
    sys.exit('TEAM_CODE must be at least 8 characters: it protects real people\'s recordings')
OPEN = ('/api/v1/voice/', '/health')  # what the Flutter app calls; these keep no audio


@app.middleware('http')
async def team_only(request: Request, call_next):
    if not request.url.path.startswith(OPEN):
        # another website must not be able to post using a team member's saved password
        if request.method != 'GET' and request.headers.get('sec-fetch-site', 'none') not in ('same-origin', 'none'):
            return Response('cross-site request refused', 403)
        # the laptop's own browser needs no code; a tunnel also connects from 127.0.0.1, but adds forwarding headers
        local = request.client.host in ('127.0.0.1', '::1') and not (
            'x-forwarded-for' in request.headers or 'cf-connecting-ip' in request.headers)
        if not TEAM_CODE and not local:
            return Response('The Voice Studio is only open on the laptop it runs on. '
                            'To use it from other devices, start it with share.bat and a team code.', 403)
        if not local:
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
# set -> (prompt file under EVAL_DIR, folder the WAVs live in under DATA_DIR)
SETS = {
    'commands': ('commands.csv', 'recordings'),                      # 57-phrase test set (RESULTS.md)
    'statements': ('test_statements.csv', 'recordings/statements'),  # 97 statements with expected outcomes
    'punjabi': ('prompts_pa.csv', 'dataset/punjabi'),                # Punjabi training prompts (PUNJABI_DATASET.md)
    'navcmd': ('nav_commands.csv', 'dataset/nav'),                   # short commands for the on-phone model (intent_net)
    'synthetic': ('commands.csv', 'synthetic'),                      # TTS voices (make_synthetic.py), kept in EVAL_DIR
}
RECORDABLE = ('commands', 'statements', 'punjabi', 'navcmd')
SPEAKER_SHEET = re.compile(r'^speakers(_[a-z]{1,16})?\.csv$')  # one sheet per member prefix: speakers_sai.csv
RUNS = DATA_DIR / 'results' / 'runs'  # {set}__{label}.csv: file,hyp,sec
TRANSCRIPTS = re.compile(r'^transcripts(_[A-Za-z0-9-]{1,32})?\.csv$')
LOCK = threading.Lock()  # one writer at a time for the small CSV files


def _set(name: str):
    if name not in SETS:
        raise HTTPException(400, f'set must be one of {sorted(SETS)}')
    prompts, folder = SETS[name]
    path = EVAL_DIR / prompts
    if not path.exists():
        raise HTTPException(404, f'{path} not found (set EVAL_DIR)')
    return ({r['id']: r for r in csv.DictReader(open(path, encoding='utf-8-sig'))},
            (EVAL_DIR if name == 'synthetic' else DATA_DIR) / folder)


def _read_csv(path: Path) -> list[dict]:
    return list(csv.DictReader(open(path, encoding='utf-8-sig'))) if path.exists() else []


def _write_csv(path: Path, fields: list[str], rows: list[dict]):
    path.parent.mkdir(parents=True, exist_ok=True)
    with open(path, 'w', encoding='utf-8-sig', newline='') as f:
        w = csv.DictWriter(f, fields, extrasaction='ignore')
        w.writeheader()
        w.writerows(rows)


def _transcripts(folder: Path) -> dict[str, str]:
    """What was really said, per file (columns file,text). SKIP = unusable clip.
    One transcripts_{speaker}.csv per speaker, so each file belongs to that speaker's owner;
    a hand-made transcripts.csv is read too."""
    return {r['file']: (r.get('text') or '').strip()
            for path in sorted(folder.glob('transcripts*.csv')) if TRANSCRIPTS.match(path.name)
            for r in _read_csv(path) if r.get('file')}


def _add_transcripts(folder: Path, texts: dict[str, str]):
    """Call with LOCK held. Each text goes into its speaker's file."""
    by_speaker = defaultdict(dict)
    for file, text in texts.items():
        by_speaker[file[:-4].split('_', 2)[1]][file] = text
    for speaker, new in by_speaker.items():
        path = folder / f'transcripts_{speaker}.csv'
        said = {r['file']: r.get('text') or '' for r in _read_csv(path)} | new
        _write_csv(path, ['file', 'text'], [{'file': f, 'text': t} for f, t in sorted(said.items())])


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
    return [{'id': r['id'], 'lang': r.get('lang', ''), 'text': r['text'], 'feature': r.get('feature', ''),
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
    if PREFIX and not re.fullmatch(PREFIX + r'\d{2,3}', speaker):
        raise HTTPException(400, f'on this laptop speaker codes are {PREFIX}01, {PREFIX}02, ... (the team\'s rule against clashes)')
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


@app.get('/api/v1/eval/config')
def eval_config():
    return {'prefix': PREFIX}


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
    return {'sets': sets, 'stt': STT_MODEL, 'device': DEVICE, 'protected': bool(TEAM_CODE),
            'data_dir': str(DATA_DIR), 'prefix': PREFIX}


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


def _speaker_sheets() -> list[Path]:
    return sorted(p for p in (DATA_DIR / 'dataset').glob('speakers*.csv') if SPEAKER_SHEET.match(p.name))


def _speakers() -> list[dict]:
    rows = {r['speaker']: r for path in _speaker_sheets() for r in _read_csv(path) if r.get('speaker')}
    return [rows[code] for code in sorted(rows)]


def _save_speakers(rows: list[dict]):
    """Call with LOCK held. A speaker's row lives in the sheet named after the letters of the code
    (sai01 -> speakers_sai.csv), and only sheets that changed are written, so one member's
    edit never touches another member's file."""
    fields = list(Speaker.model_fields)
    sheets = defaultdict(list)
    for r in sorted(rows, key=lambda r: r['speaker']):
        letters = re.match('[A-Za-z]*', r['speaker']).group(0).lower()[:16]
        sheets[f'speakers_{letters}.csv' if letters else 'speakers.csv'].append({k: r.get(k) or '' for k in fields})
    for name in set(sheets) | {p.name for p in _speaker_sheets()}:
        path = DATA_DIR / 'dataset' / name
        if [{k: r.get(k) or '' for k in fields} for r in _read_csv(path)] != sheets[name]:
            _write_csv(path, fields, sheets[name])


@app.get('/api/v1/studio/speakers')
def get_speakers():
    return _speakers()


@app.put('/api/v1/studio/speakers')
def put_speakers(rows: list[Speaker]):
    codes = [r.speaker for r in rows]
    if len(set(codes)) != len(codes):
        raise HTTPException(400, 'the same speaker code appears twice')
    with LOCK:
        _save_speakers([r.model_dump() for r in rows])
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
        _add_transcripts(folder, {body.file: text})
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
    # the member prefix says whose laptop produced the result
    label = body.label.strip() or (re.sub(r'[^A-Za-z0-9.-]+', '-', '-'.join(parts[-2:])) + ('-hint' if body.prompt else '')
                                   + (f'-{PREFIX}' if PREFIX else ''))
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
    for path in sorted({p.name: p for d in (EVAL_DIR / 'results' / 'runs', RUNS) for p in d.glob(f'{set}__*.csv')}.values()):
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
    r = subprocess.run([sys.executable, str(EVAL_DIR / 'finetune' / 'prepare_dataset.py'), '--zip',
                        '--source', f"{DATA_DIR / SETS['punjabi'][1]}={EVAL_DIR / SETS['punjabi'][0]}",
                        '--speakers', str(DATA_DIR / 'dataset')],
                       capture_output=True, text=True, encoding='utf-8', errors='replace',
                       env=os.environ | {'PYTHONIOENCODING': 'utf-8'})
    return {'ok': r.returncode == 0, 'log': (r.stdout + r.stderr)[-6000:]}


@app.get('/api/v1/studio/export/dataset.zip')
def dataset_zip():
    path = EVAL_DIR / 'dataset' / 'manifest.zip'
    if not path.exists():
        raise HTTPException(404, 'build the dataset first')
    return FileResponse(path, filename='manifest.zip')


def _mine(speaker: str) -> bool:
    """Each member owns the speakers they recorded (codes with their prefix). Only the owner's
    copy of a speaker's data is ever sent, and it always replaces other laptops' copies, so
    merging zips in any order, any number of times, gives the same result."""
    return not PREFIX or speaker.startswith(PREFIX)


def _csv_text(fields: list[str], rows: list[dict]) -> str:
    buf = io.StringIO()
    w = csv.DictWriter(buf, fields, extrasaction='ignore', lineterminator='\n')
    w.writeheader()
    w.writerows(rows)
    return '\ufeff' + buf.getvalue()


@app.get('/api/v1/studio/export/raw.zip')
def raw_zip():
    """This member's own speakers: recordings, reviewed texts and speaker-sheet rows, to send to
    the others. (Everything, on a laptop without SPEAKER_PREFIX.)"""
    tmp = tempfile.NamedTemporaryFile(suffix='.zip', delete=False)
    with zipfile.ZipFile(tmp, 'w', zipfile.ZIP_DEFLATED) as z:
        for name in RECORDABLE:
            rel, folder = SETS[name][1], DATA_DIR / SETS[name][1]
            for f in sorted(folder.glob('*.wav')):
                if NAME.match(f.name) and _mine(f.name.split('_')[1]):
                    z.write(f, f'{rel}/{f.name}')
            said = [{'file': f, 'text': t} for f, t in sorted(_transcripts(folder).items())
                    if NAME.match(f) and _mine(f.split('_')[1])]
            if said:
                z.writestr(f'{rel}/transcripts.csv', _csv_text(['file', 'text'], said))
        sheet = [r for r in _speakers() if _mine(r['speaker'])]
        if sheet:
            z.writestr('dataset/speakers.csv', _csv_text(list(Speaker.model_fields), sheet))
    tmp.close()
    return FileResponse(tmp.name, filename=f'zarailink_voice_{PREFIX or "all"}_{time.strftime("%Y%m%d")}.zip',
                        background=BackgroundTask(os.remove, tmp.name))


@app.post('/api/v1/studio/import/raw')
def import_raw(file: UploadFile = File(...)):
    """Merges another member's zip. Their speakers are added, or updated when their copy changed.
    This laptop's own speakers (its SPEAKER_PREFIX) are never touched by a zip, and a zip older
    than one already merged for a speaker cannot roll that speaker back."""
    folders = {SETS[n][1]: DATA_DIR / SETS[n][1] for n in RECORDABLE}
    n = defaultdict(int)
    try:
        z = zipfile.ZipFile(file.file)
    except zipfile.BadZipFile:
        raise HTTPException(400, 'not a zip file')
    # when the zip was made (its newest entry, on the sender's clock) = the version of everything in it
    stamp = max((list(i.date_time) for i in z.infolist()), default=[0])
    log_path = DATA_DIR / 'merge_log.json'  # speaker -> stamp of the newest zip merged so far
    merged = json.loads(log_path.read_text(encoding='utf-8')) if log_path.exists() else {}
    seen = set()

    def keep_incoming(speaker: str, exists: bool, differs: bool, what: str) -> bool:
        """Counts the outcome; True when the incoming item should be written."""
        seen.add(speaker)
        if not exists:
            n[what + '_added'] += 1
        elif not differs:
            n[what + '_same'] += 1
        elif PREFIX and not _mine(speaker) and stamp < merged.get(speaker, [0]):
            n[what + '_older'] += 1  # an old zip: what we have from this owner is newer
            return False
        elif PREFIX and not _mine(speaker):
            n[what + '_updated'] += 1  # the owner's newer copy
        else:
            n[what + '_kept'] += 1  # our own speaker (or no prefix set): a zip never overwrites
            return False
        return not exists or differs

    with z, LOCK:
        for info in z.infolist():
            # only known names in known folders are read, so a hostile zip cannot write elsewhere
            rel, _, base = info.filename.rpartition('/')
            if rel in folders and NAME.match(base) and info.file_size <= 2_000_000:
                dest, data = folders[rel] / base, z.read(info)
                if data[:4] != b'RIFF':
                    n['clips_rejected'] += 1
                elif keep_incoming(base.split('_')[1], dest.exists(), dest.exists() and dest.read_bytes() != data, 'clips'):
                    dest.parent.mkdir(parents=True, exist_ok=True)
                    dest.write_bytes(data)
            elif info.file_size <= 5_000_000 and (
                    (rel in folders and TRANSCRIPTS.match(base)) or (rel == 'dataset' and SPEAKER_SHEET.match(base))):
                try:
                    incoming = list(csv.DictReader(io.StringIO(z.read(info).decode('utf-8-sig'))))
                except (UnicodeDecodeError, csv.Error):
                    continue
                if rel in folders:
                    said, new = _transcripts(folders[rel]), {}
                    for r in incoming:
                        f, text = r.get('file') or '', ' '.join((r.get('text') or '').split())[:500]
                        if NAME.match(f) and text and keep_incoming(f.split('_')[1], f in said, said.get(f) != text, 'texts'):
                            new[f] = text
                    _add_transcripts(folders[rel], new)
                else:
                    have = {r['speaker']: r for r in _speakers()}
                    for r in incoming:
                        try:
                            row = Speaker(**{k: r.get(k) or '' for k in Speaker.model_fields}).model_dump()
                        except ValueError:
                            continue
                        old = have.get(row['speaker'])
                        # the train/dev/test split is decided on the dataset builder's laptop, not by the owner
                        row['split'] = row['split'] or (old or {}).get('split') or ''
                        if keep_incoming(row['speaker'], old is not None,
                                         old is not None and {k: old.get(k) or '' for k in row} != row, 'speakers'):
                            have[row['speaker']] = row
                    _save_speakers(list(have.values()))
        for speaker in seen:
            if not _mine(speaker) or not PREFIX:
                merged[speaker] = max(stamp, merged.get(speaker, [0]))
        log_path.write_text(json.dumps(merged, indent=1, sort_keys=True), encoding='utf-8')
    return n
