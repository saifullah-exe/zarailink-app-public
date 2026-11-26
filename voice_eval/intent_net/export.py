"""Pack log-mel + Whisper-base encoder + trained head into one TFLite file for the app.

  python voice_eval/intent_net/export.py          (voice_server .venv; needs voice_server/.venv-convert
                                                   with tensorflow-cpu + onnx2tf for the TFLite step)

Writes assets/models/voice_intent.tflite (input: 64000 float samples = 4 s at 16 kHz, trimmed and
padded the way train.trim_and_pad does it; output: one score per label) and
assets/models/voice_intent_labels.json. Checks that TFLite and PyTorch agree on a test clip.
"""
import json
import shutil
import subprocess
import sys
from pathlib import Path

import numpy as np
import torch

import train

APP = train.HERE.parents[1]
ASSETS = APP / 'assets' / 'models'
CONVERT = APP / 'voice_server' / '.venv-convert' / 'Scripts'
WORK = train.OUT / 'export'


def main():
    labels = json.loads((train.OUT / 'labels.json').read_text(encoding='utf-8'))
    head = train.Head(len(labels))
    head.load_state_dict(torch.load(train.OUT / 'head.pt'))
    model = torch.nn.Sequential(train.frontend(), head.eval()).eval()
    WORK.mkdir(parents=True, exist_ok=True)
    onnx_path = WORK / 'voice_intent.onnx'
    torch.onnx.export(model, (torch.zeros(1, train.WIN),), str(onnx_path), input_names=['wave'],
                      output_names=['logits'], opset_version=17, dynamo=False)
    # -odrqt: int8 weights (dynamic range), float maths: ~4x smaller, nearly no accuracy loss
    subprocess.run([str(CONVERT / 'onnx2tf'), '-i', str(onnx_path), '-o', str(WORK / 'tf'), '-odrqt', '-n'],
                   check=True)
    tfl = next((WORK / 'tf').glob('*_dynamic_range_quant.tflite'))
    ASSETS.mkdir(parents=True, exist_ok=True)
    shutil.copy(tfl, ASSETS / 'voice_intent.tflite')
    (ASSETS / 'voice_intent_labels.json').write_text(json.dumps(labels, ensure_ascii=False), encoding='utf-8')

    # parity: same clip through PyTorch and through the TFLite file
    clip = next((train.HERE.parents[2] / 'ZaraiLinkVoiceData' / 'recordings' / 'statements').glob('*.wav'), None)
    x = train.trim_and_pad(train.load(clip)) if clip else np.random.default_rng(0).standard_normal(train.WIN).astype(np.float32) * 0.1
    np.save(WORK / 'probe.npy', x[None])
    with torch.no_grad():
        want = model(torch.tensor(x[None])).numpy()[0]
    got = subprocess.run([str(CONVERT / 'python'), '-c', f'''
import numpy as np
from ai_edge_litert.interpreter import Interpreter
it = Interpreter(model_path=r"{ASSETS / 'voice_intent.tflite'}"); it.allocate_tensors()
it.set_tensor(it.get_input_details()[0]["index"], np.load(r"{WORK / 'probe.npy'}"))
it.invoke(); print(",".join(map(str, it.get_tensor(it.get_output_details()[0]["index"])[0])))
'''], capture_output=True, text=True, check=True).stdout.strip().splitlines()[-1]
    got = np.array([float(v) for v in got.split(',')])
    same = labels[want.argmax()] == labels[got.argmax()]
    print(f'torch -> {labels[want.argmax()]}, tflite -> {labels[got.argmax()]}; '
          f'max logit diff {np.abs(want - got).max():.3f}; '
          f'size {(ASSETS / "voice_intent.tflite").stat().st_size / 1e6:.1f} MB')
    sys.exit(0 if same else 'TFLite disagrees with PyTorch')


if __name__ == '__main__':
    main()
