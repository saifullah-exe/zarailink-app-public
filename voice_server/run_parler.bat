@echo off
rem Indic Parler-TTS service (port 8001). Start this as well as run.bat to use the Parler voice.
cd /d %~dp0
set HF_HOME=%~dp0models
.venv-parler\Scripts\python -m uvicorn parler_server:app --host 127.0.0.1 --port 8001
