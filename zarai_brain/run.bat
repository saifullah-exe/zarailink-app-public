@echo off
rem Starts ZaraiDost brain on port 8100 (reachable from phones on the same Wi-Fi).
rem   run.bat            -> uses the model in local.env (Ollama qwen3:8b by default)
rem   run.bat nollm      -> knowledge-base answers only, no model server needed
rem Check it: http://localhost:8100/health  and  http://localhost:8100/docs
cd /d %~dp0
if /i "%1"=="nollm" set LLM_ENABLED=0
.venv\Scripts\python -m uvicorn app:app --host 0.0.0.0 --port 8100
