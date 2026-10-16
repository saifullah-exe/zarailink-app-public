// ============================================================================
// banana_disease_classifier.dart
// Copy of apple_disease_classifier.dart for the banana v2 model (2026-10-13).
// From banana_config.json:
//   - healthy_boost: Healthy probability is multiplied by it, then the scores
//     are renormalised (1.0 = no change, chosen by the notebook).
//   - unsure_threshold (0.71): below it the answer becomes kBananaNotSureLabel
//     and the model's guesses are still listed under "Other possibilities".
//
// pubspec.yaml assets (already covered by "- assets/models/"):
//   - assets/models/banana_model_quant.tflite
//   - assets/models/banana_labels.txt
//   - assets/models/banana_config.json
//
// MODEL INPUT (must match training):
//   RGB, float32, RAW 0-255 pixels (NO /255), whole image squashed to the
//   model's input size (300x300 for the B3 model, read from the model itself).
//   Large photos are shrunk with an averaging (antialiased) filter.
//
// Classes (v2): Healthy, Leaf_Spot (= Sigatoka, Cordana and Pestalotiopsis
// merged: their names did not transfer between datasets), Panama.
// Lab test 94.2%; NOA (Bangladesh, never trained on) 97.8%.
// NOT detected: bunchy top, insect damage, other diseases (they come back as
// one of the three classes). v3 with Bunchy_Top was trained but not shipped
// (16% of healthy young plants were called Bunchy_Top).
// Healthy is shown with a caution (kBananaHealthyLabel).
// ============================================================================

import 'dart:convert';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart' show rootBundle;
import 'package:image/image.dart' as img;
import 'package:tflite_flutter/tflite_flutter.dart';

import 'wheat_disease_classifier.dart' show DiseasePrediction, rawTop3;
export 'wheat_disease_classifier.dart' show DiseasePrediction;

typedef BananaClassifier = BananaDiseaseClassifier;

const String kBananaModelAsset = 'assets/models/banana_model_quant.tflite';
const String kBananaLabelsAsset = 'assets/models/banana_labels.txt';
const String kBananaConfigAsset = 'assets/models/banana_config.json';

/// Shown when the top probability is below unsure_threshold.
/// Must start with "Not sure" (the scan screen checks for that).
const String kBananaNotSureLabel = 'Not sure - confirm with an expert';

/// Shown instead of plain "Healthy". Must contain "Healthy" (the scan screen
/// checks for it to pick the green badge).
const String kBananaHealthyLabel =
    'Healthy - no disease found (check the leaf yourself)';

/// Runs in a background isolate. args = [imagePath, inputSize]
Float32List _bananaPreprocess(List<Object> args) {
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

class BananaDiseaseClassifier {
  late final Interpreter _interpreter;
  late final List<String> _labels;
  int _inputSize = 300;
  double _unsureThreshold = 0.71; // overwritten from banana_config.json
  double _healthyBoost = 1.0; // overwritten from banana_config.json
  bool _isLoaded = false;

  bool get isLoaded => _isLoaded;
  double get unsureThreshold => _unsureThreshold;
  double get healthyBoost => _healthyBoost;
  int get inputSize => _inputSize;

  Future<void> loadModel() async {
    if (_isLoaded) return;

    _interpreter = await Interpreter.fromAsset(
      kBananaModelAsset,
      options: InterpreterOptions()..threads = 4,
    );

    // Input size comes from the model itself: shape = [1, H, W, 3]
    final inShape = _interpreter.getInputTensor(0).shape;
    _inputSize = inShape[1];

    final rawLabels = await rootBundle.loadString(kBananaLabelsAsset);
    _labels = rawLabels
        .split('\n')
        .map((l) => l.trim())
        .where((l) => l.isNotEmpty)
        .toList();

    try {
      final cfg = jsonDecode(await rootBundle.loadString(kBananaConfigAsset));
      if (cfg['unsure_threshold'] != null) {
        _unsureThreshold = (cfg['unsure_threshold'] as num).toDouble();
      }
      if (cfg['healthy_boost'] != null) {
        _healthyBoost = (cfg['healthy_boost'] as num).toDouble();
      }
    } catch (_) {
      // keep defaults
    }

    final outSize = _interpreter.getOutputTensor(0).shape.last;
    if (outSize != _labels.length) {
      throw StateError(
        'Model has $outSize output classes but banana_labels.txt has '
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
    await compute(_bananaPreprocess, <Object>[imageFile.path, _inputSize]);
    final input = flat.reshape([1, _inputSize, _inputSize, 3]);
    final output = [List<double>.filled(_labels.length, 0.0)];

    _interpreter.run(input, output);

    final scores = List<double>.from(output[0]);

    // healthy_boost: scale Healthy, renormalise (same as the notebook).
    final healthyIdx = _labels.indexOf('Healthy');
    if (healthyIdx >= 0 && _healthyBoost != 1.0) {
      scores[healthyIdx] *= _healthyBoost;
      final sum = scores.fold<double>(0, (a, b) => a + b);
      if (sum > 0) {
        for (var i = 0; i < scores.length; i++) {
          scores[i] /= sum;
        }
      }
    }

    final ranked = List.generate(
      scores.length,
          (i) => MapEntry(_formatLabel(_labels[i]), scores[i]),
    )..sort((a, b) => b.value.compareTo(a.value));

    // Below the threshold: say "Not sure" and list all top guesses.
    if (ranked.first.value < _unsureThreshold) {
      return DiseasePrediction(
        label: kBananaNotSureLabel,
        confidence: ranked.first.value,
        rawTop: rawTop3(_labels, scores),
        isUnsure: true,
        topPredictions: [
          MapEntry(kBananaNotSureLabel, ranked.first.value),
          ...ranked.take(3),
        ],
      );
    }

    // Healthy is never shown as a certainty.
    if (ranked.first.key == 'Healthy') {
      return DiseasePrediction(
        label: kBananaHealthyLabel,
        confidence: ranked.first.value,
        rawTop: rawTop3(_labels, scores),
        topPredictions: [
          MapEntry(kBananaHealthyLabel, ranked.first.value),
          ...ranked.skip(1).take(2),
        ],
      );
    }

    // Diseases: shown by name.
    return DiseasePrediction(
      label: ranked.first.key,
      confidence: ranked.first.value,
      rawTop: rawTop3(_labels, scores),
      topPredictions: ranked.take(3).toList(),
    );
  }

  static const Map<String, String> _displayNames = {
    'Leaf_Spot': 'Leaf Spot (Sigatoka-type)',
    'Panama': 'Panama Wilt (Fusarium)',
  };

  String _formatLabel(String label) =>
      _displayNames[label] ?? label.replaceAll('_', ' ');

  void dispose() {
    if (_isLoaded) {
      _interpreter.close();
      _isLoaded = false;
    }
  }
}
