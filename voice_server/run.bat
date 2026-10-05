@echo off
rem Starts the voice server; open http://localhost:8000 to test.
rem   run.bat          -> large-v3-turbo (accurate, ~30-45 s per clip on this laptop)
rem   run.bat small    -> whisper small (~6 s per clip, less accurate)
cd /d %~dp0
set HF_HOME=%~dp0models
if not "%1"=="" set STT_MODEL=%1
.venv\Scripts\python -m uvicorn app:app --host 0.0.0.0 --port 8000
