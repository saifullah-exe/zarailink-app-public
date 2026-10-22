import 'dart:convert';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart' show rootBundle;
import 'package:image/image.dart' as img;
import 'package:tflite_flutter/tflite_flutter.dart';

const String kLeafGateModelAsset = 'assets/models/leaf_gate_model_quant.tflite';
const String kLeafGateLabelsAsset = 'assets/models/leaf_gate_labels.txt';
const String kLeafGateConfigAsset = 'assets/models/leaf_gate_config.json';

/// What the gate says about one photo.
class LeafCheck {
  /// Chance the photo shows a plant / leaf (0-1).
  final double leafProb;
  final double threshold;
  const LeafCheck(this.leafProb, this.threshold);
  bool get isLeaf => leafProb >= threshold;
}

/// Runs in a background isolate. args = [imagePath, inputSize]
/// Same contract as the crop models: RGB, EXIF applied, whole image squashed
/// to size x size (antialiased when shrinking), float32 raw 0-255.
Float32List _gatePreprocess(List<Object> args) {
  final path = args[0] as String;
  final size = args[1] as int;

  var image = img.decodeImage(File(path).readAsBytesSync());
  if (image == null) throw Exception('Could not read this image.');
  image = img.bakeOrientation(image);

  final shrinking = image.width > size || image.height > size;
  final resized = img.copyResize(
    image,
    width: size,
    height: size,
    interpolation: shrinking ? img.Interpolation.average : img.Interpolation.linear,
  );

  final input = Float32List(size * size * 3);
  var i = 0;
  for (var y = 0; y < size; y++) {
    for (var x = 0; x < size; x++) {
      final p = resized.getPixel(x, y);
      input[i++] = p.r.toDouble(); // raw 0-255, NOT divided by 255
      input[i++] = p.g.toDouble();
      input[i++] = p.b.toDouble();
    }
  }
  return input;
}

/// Crop-photo check ("leaf" = crop sample: leaf, stem, root, ear, grain or pest)
/// that runs before the crop's disease model, so a photo of a person or an
/// object is never given a disease name. If it cannot load, scans are refused.
/// Trained by `Dataset files\LeafGate\leaf_gate_training.ipynb` (FYP folder).
class LeafGateClassifier {
  late final Interpreter _interpreter;
  late final IsolateInterpreter _runner;
  int _inputSize = 224;
  int _leafIdx = 0;
  double _threshold = 0.5; // overwritten from leaf_gate_config.json
  bool _isLoaded = false;

  bool get isLoaded => _isLoaded;

  Future<void> loadModel() async {
    if (_isLoaded) return;

    _interpreter = await Interpreter.fromAsset(
      kLeafGateModelAsset,
      options: InterpreterOptions()..threads = 2,
    );
    _inputSize = _interpreter.getInputTensor(0).shape[1];

    final labels = (await rootBundle.loadString(kLeafGateLabelsAsset))
        .split('\n')
        .map((l) => l.trim())
        .where((l) => l.isNotEmpty)
        .toList();
    _leafIdx = labels.indexOf('leaf');
    final outSize = _interpreter.getOutputTensor(0).shape.last;
    if (_leafIdx < 0 || outSize != labels.length) {
      throw StateError(
        'leaf_gate_labels.txt must list the model\'s $outSize classes, one of them "leaf" '
        '(got $labels).',
      );
    }

    try {
      final cfg = jsonDecode(await rootBundle.loadString(kLeafGateConfigAsset));
      if (cfg['leaf_threshold'] != null) {
        _threshold = (cfg['leaf_threshold'] as num).toDouble();
      }
    } catch (_) {
      // keep the default
    }

    _runner = await IsolateInterpreter.create(address: _interpreter.address);
    _isLoaded = true;
  }

  Future<LeafCheck> check(File imageFile) async {
    if (!_isLoaded) throw StateError('Call loadModel() before check().');
    final flat = await compute(_gatePreprocess, <Object>[imageFile.path, _inputSize]);
    final input = flat.reshape([1, _inputSize, _inputSize, 3]);
    final output = [List<double>.filled(_interpreter.getOutputTensor(0).shape.last, 0.0)];
    await _runner.run(input, output);
    return LeafCheck(output[0][_leafIdx], _threshold);
  }

  void dispose() {
    if (_isLoaded) {
      _runner.close().whenComplete(_interpreter.close);
      _isLoaded = false;
    }
  }
}
