#!/usr/bin/env bash
# Runs the provisional baseline on voice_eval/synthetic (see make_synthetic.py).
set -e
cd "$(dirname "$0")/.."
PY=/d/FYP/voice_server/.venv/Scripts/python
export HF_HOME=D:/FYP/voice_server/models PYTHONIOENCODING=utf-8
$PY voice_eval/transcribe.py voice_eval/synthetic voice_eval/results/hyp_small.csv --model small
$PY voice_eval/transcribe.py voice_eval/synthetic voice_eval/results/hyp_small_prompt.csv --model small --prompt
$PY voice_eval/transcribe.py voice_eval/synthetic voice_eval/results/hyp_turbo_prompt.csv --model large-v3-turbo --prompt
echo BASELINE DONE
