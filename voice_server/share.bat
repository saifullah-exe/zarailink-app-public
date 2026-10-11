@echo off
rem Shares the Voice Studio with phones and other laptops: HTTPS (so phone microphones work) and a team code.
rem   share.bat               -> https://<this laptop's IP>:8443   same Wi-Fi or hotspot; works offline, audio stays here
rem   share.bat tunnel        -> a public https://....trycloudflare.com link for people elsewhere
rem                              (needs internet and cloudflared: winget install --id Cloudflare.cloudflared)
rem The team code (password, at least 8 characters) comes from TEAM_CODE in local.env,
rem or give it here:  share.bat CODE [tunnel]
rem Uses whisper small unless STT_MODEL is set: sharing is for collecting, not for speed tests.
cd /d %~dp0
set SHARE=1
set MODE=%2
if /i "%1"=="tunnel" (
  set MODE=tunnel
) else (
  if not "%1"=="" set TEAM_CODE=%1
)
set HF_HOME=%~dp0models
if "%STT_MODEL%"=="" set STT_MODEL=small
if /i "%MODE%"=="tunnel" (
  where cloudflared >nul 2>nul
  if errorlevel 1 (
    echo cloudflared not found. Install it once:  winget install --id Cloudflare.cloudflared
    exit /b 1
  )
  echo The public link appears in the second window. Send it and the team code to your partners privately.
  start "ZaraiLink tunnel" cloudflared tunnel --url http://localhost:8000
  .venv\Scripts\python -m uvicorn studio:app --host 127.0.0.1 --port 8000
) else (
  .venv\Scripts\python make_cert.py
  if errorlevel 1 exit /b 1
  .venv\Scripts\python -m uvicorn studio:app --host 0.0.0.0 --port 8443 --ssl-keyfile cert\key.pem --ssl-certfile cert\cert.pem
)
