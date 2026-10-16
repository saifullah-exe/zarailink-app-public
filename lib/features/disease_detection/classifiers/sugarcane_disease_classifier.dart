// ============================================================================
// sugarcane_disease_classifier.dart
// Adapted from tomato_disease_classifier.dart (only names/assets changed).
//
// pubspec.yaml assets:
//   - assets/models/sugarcane_model_quant.tflite
//   - assets/models/sugarcane_labels.txt      (from the Kaggle export zip)
//   - assets/models/sugarcane_config.json     (from the Kaggle export zip)
//
// MODEL INPUT (must match training):
//   RGB, float32, RAW 0-255 pixels (NO /255), whole image squashed to the
//   model's input size (300x300 for the B3 model, read from the model itself).
//   Large photos are shrunk with an averaging (antialiased) filter.
// ============================================================================

import 'dart:convert';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart' show rootBundle;
import 'package:image/image.dart' as img;
import 'package:tflite_flutter/tflite_flutter.dart';

import 'wheat_disease_classifier.dart' show DiseasePrediction, rawTop3;
export 'wheat_disease_classifier.dart' show DiseasePrediction;

typedef SugarcaneClassifier = SugarcaneDiseaseClassifier;

const String kSugarcaneModelAsset = 'assets/models/sugarcane_model_quant.tflite';
const String kSugarcaneLabelsAsset = 'assets/models/sugarcane_labels.txt';
const String kSugarcaneConfigAsset = 'assets/models/sugarcane_config.json';

/// Runs in a background isolate. args = [imagePath, inputSize]
Float32List _sugarcanePreprocess(List<Object> args) {
  final path = args[0] as String;
  final size = args[1] as int;

  final bytes = File(path).readAsBytesSync();
  var image = img.decodeImage(bytes);
  if (image == null) throw Exception('Could not read this image.');

  image = img.bakeOrientation(image); // phone photos carry EXIF rotation

  // Averaging filter when shrinking (matches the antialiased resize used in
  // training/Kaggle); plain bilinear only when the photo is already small.
  final shrinking = image.width > size || image.height > size;
  final resized = img.copyResize(
    image,
    width: size,
    height: size,
    interpolation:
    shrinking ? img.Interpolation.average : img.Interpolation.linear,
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

class SugarcaneDiseaseClassifier {
  late final Interpreter _interpreter;
  late final List<String> _labels;
  int _inputSize = 300;
  double _unsureThreshold = 0.60; // overwritten from sugarcane_config.json
  bool _isLoaded = false;

  bool get isLoaded => _isLoaded;
  double get unsureThreshold => _unsureThreshold;
  int get inputSize => _inputSize;

  /// True when the model's top probability is below the "unsure" threshold.
  bool isUnsure(DiseasePrediction p) => p.confidence < _unsureThreshold;

  Future<void> loadModel() async {
    if (_isLoaded) return;

    _interpreter = await Interpreter.fromAsset(
      kSugarcaneModelAsset,
      options: InterpreterOptions()..threads = 4,
    );

    // Input size comes from the model itself: shape = [1, H, W, 3]
    final inShape = _interpreter.getInputTensor(0).shape;
    _inputSize = inShape[1];

    final rawLabels = await rootBundle.loadString(kSugarcaneLabelsAsset);
    _labels = rawLabels
        .split('\n')
        .map((l) => l.trim())
        .where((l) => l.isNotEmpty)
        .toList();

    try {
      final cfg = jsonDecode(await rootBundle.loadString(kSugarcaneConfigAsset));
      if (cfg['unsure_threshold'] != null) {
        _unsureThreshold = (cfg['unsure_threshold'] as num).toDouble();
      }
    } catch (_) {
      // keep default threshold
    }

    final outSize = _interpreter.getOutputTensor(0).shape.last;
    if (outSize != _labels.length) {
      throw StateError(
        'Model has $outSize output classes but sugarcane_labels.txt has '
            '${_labels.length} lines - they must match exactly '
            '(the file must contain ONLY the class names, one per line).',
      );
    }

    _isLoaded = true;
  }

  Future<DiseasePrediction> classify(File imageFile) async {
    if (!_isLoaded) {
      throw StateError('Call loadModel() before classify().');
    }

    final flat =
    await compute(_sugarcanePreprocess, <Object>[imageFile.path, _inputSize]);
    final input = flat.reshape([1, _inputSize, _inputSize, 3]);
    final output = [List<double>.filled(_labels.length, 0.0)];

    _interpreter.run(input, output);

    final scores = List<double>.from(output[0]);
    final ranked = List.generate(
      scores.length,
          (i) => MapEntry(_formatLabel(_labels[i]), scores[i]),
    )..sort((a, b) => b.value.compareTo(a.value));

    return DiseasePrediction(
      label: ranked.first.key,
      confidence: ranked.first.value,
      rawTop: rawTop3(_labels, scores),
      topPredictions: ranked.take(3).toList(),
    );
  }

  String _formatLabel(String label) => label.replaceAll('_', ' ');

  void dispose() {
    if (_isLoaded) {
      _interpreter.close();
      _isLoaded = false;
    }
  }
}