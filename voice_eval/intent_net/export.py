"""Pack the Whisper-base encoder + trained head into one TFLite file for the app.

  python voice_eval/intent_net/export.py          (voice_server .venv; needs voice_server/.venv-convert
                                                   with tensorflow-cpu + onnx2tf for the TFLite step)

Writes assets/models/voice_intent.tflite (input: log-mel, 400 frames x 80 bins, time first;
output: one score per label), voice_intent_labels.json, and voice_intent_mel.bin (Whisper's
201x80 mel filterbank, float32) which lib/core/voice/offline_intent.dart uses to compute the
log-mel exactly like train.LogMel. (The STFT stays in Dart: onnx2tf's int8 path breaks on it.)
Checks that TFLite and PyTorch agree on a test clip.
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
    logmel, encoder = train.frontend()
    model = torch.nn.Sequential(encoder, head.eval()).eval()
    WORK.mkdir(parents=True, exist_ok=True)
    onnx_path = WORK / 'voice_intent.onnx'
    torch.onnx.export(model, (torch.zeros(1, 80, train.FRAMES),), str(onnx_path), input_names=['mel'],
                      output_names=['logits'], opset_version=17, dynamo=False)
    # -odrqt: int8 weights (dynamic range), float maths: ~4x smaller, nearly no accuracy loss
    subprocess.run([str(CONVERT / 'onnx2tf'), '-i', str(onnx_path), '-o', str(WORK / 'tf'), '-tb', 'tf_converter', '-odrqt', '-n'],
                   check=True)
    tfl = next((WORK / 'tf').glob('*_dynamic_range_quant.tflite'))
    ASSETS.mkdir(parents=True, exist_ok=True)
    shutil.copy(tfl, ASSETS / 'voice_intent.tflite')
    (ASSETS / 'voice_intent_labels.json').write_text(json.dumps(labels, ensure_ascii=False), encoding='utf-8')
    logmel.mel.numpy().astype('<f4').tofile(ASSETS / 'voice_intent_mel.bin')  # (201, 80), row = FFT bin

    # parity: same clip through PyTorch and through the TFLite file
    clip = next((train.HERE.parents[2] / 'ZaraiLinkVoiceData' / 'recordings' / 'statements').glob('*.wav'), None)
    x = train.trim_and_pad(train.load(clip)) if clip else np.random.default_rng(0).standard_normal(train.WIN).astype(np.float32) * 0.1
    with torch.no_grad():
        mel = logmel(torch.tensor(x[None]))
        want = model(mel).numpy()[0]
    np.save(WORK / 'probe.npy', mel.numpy().transpose(0, 2, 1))  # TFLite takes time first (1, 400, 80)
    got = subprocess.run([str(CONVERT / 'python'), '-c', f'''
import numpy as np
from ai_edge_litert.interpreter import Interpreter
it = Interpreter(model_path=r"{ASSETS / 'voice_intent.tflite'}"); it.allocate_tensors()
assert list(it.get_input_details()[0]["shape"]) == [1, 400, 80], it.get_input_details()[0]["shape"]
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
