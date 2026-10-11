@echo off
rem Starts the voice server and the Voice Studio; open http://localhost:8000/studio
rem   run.bat                -> large-v3-turbo (accurate, ~30-45 s per clip on a CPU laptop)
rem   run.bat small          -> whisper small (~6 s per clip, less accurate)
rem   run.bat D:\models\x\ct2  -> a fine-tuned model folder
rem Other devices only reach the app's speech endpoints. To let partners or phones use
rem the Studio and the recording page, start share.bat instead.
cd /d %~dp0
set HF_HOME=%~dp0models
if not "%1"=="" set STT_MODEL=%1
.venv\Scripts\python -m uvicorn studio:app --host 0.0.0.0 --port 8000
