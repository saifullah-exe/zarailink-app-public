@echo off
rem One-time setup. Needs Python 3.10+. The model server (Ollama) is installed separately:
rem   winget install Ollama.Ollama      then      ollama pull qwen3:8b
cd /d %~dp0
python -m venv .venv
if errorlevel 1 exit /b 1
.venv\Scripts\python -m pip install --upgrade pip
.venv\Scripts\python -m pip install -r requirements.txt
if errorlevel 1 exit /b 1
if not exist local.env copy local.env.example local.env >nul
echo.
echo Done. Check local.env, then start with:  run.bat
echo Tests:      .venv\Scripts\python -m pytest -q tests
echo Evaluation: .venv\Scripts\python evals\run_eval.py   (add --llm to test the model too)
