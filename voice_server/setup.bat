@echo off
rem One-time setup on a partner's laptop. Needs Python 3.10+ and about 3 GB of downloads.
cd /d %~dp0
python -m venv .venv
if errorlevel 1 exit /b 1
.venv\Scripts\python -m pip install --upgrade pip
rem CPU build of torch (small). With an NVIDIA GPU, install the CUDA build from pytorch.org instead.
.venv\Scripts\python -m pip install torch --index-url https://download.pytorch.org/whl/cpu
if errorlevel 1 exit /b 1
.venv\Scripts\python -m pip install -r requirements.txt
if errorlevel 1 exit /b 1
echo.
echo Done. Start with:  run.bat small    then open http://localhost:8000/studio
