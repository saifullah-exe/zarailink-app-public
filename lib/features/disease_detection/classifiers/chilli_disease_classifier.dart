// ============================================================================
// chilli_disease_classifier.dart
// Copy of mango_disease_classifier.dart, now running the chilli v2 model
// (2026-10-15; v1 files are in FYP 2\Models\chilli\v1 for rollback).
// From chilli_config.json:
//   - healthy_boost: Healthy probability is multiplied by it, then the scores
//     are renormalised (1.0 = no change, chosen by the notebook).
//   - unsure_threshold (0.69): below it the answer becomes kChilliNotSureLabel
//     and the model's guesses are still listed under "Other possibilities".
//
// pubspec.yaml assets (already covered by "- assets/models/"):
//   - assets/models/chilli_model_quant.tflite
//   - assets/models/chilli_labels.txt
//   - assets/models/chilli_config.json
//
// MODEL INPUT (must match training):
//   RGB, float32, RAW 0-255 pixels (NO /255), whole image squashed to the
//   model's input size (300x300 for the B3 model, read from the model itself).
//   Large photos are shrunk with an averaging (antialiased) filter.
//
// Classes (v2): Healthy, Leaf_Curl (virus curl + mite/thrips curl, merged:
// they look the same), Leaf_Spot (Cercospora + bacterial spot, both
// copper-sprayed), Nutrient_Deficiency, Powdery_Mildew.
// Lab test 92.0% (test now includes COLD field + web photos); held-out web
// photos (never trained on) 72.6%, 90% right when confident (>= 0.69);
// diseased held-out photos called Healthy 9.9% (v1 18.5%).
// Shown with care (kChilliPossible, orange "Possible Disease" badge):
//   - Leaf_Curl: virus or mites/thrips; cure differs (whitefly control +
//     rogue vs miticide), so the farmer must check the leaf underside.
//   - Nutrient_Deficiency: held-out 17/29; yellow-mosaic virus plants are
//     often called Nutrient_Deficiency (12 of 74 held-out curl photos).
// Healthy is shown with a caution (kChilliHealthyLabel).
// ============================================================================

import 'dart:convert';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart' show rootBundle;
import 'package:image/image.dart' as img;
import 'package:tflite_flutter/tflite_flutter.dart';

import 'wheat_disease_classifier.dart' show DiseasePrediction;
export 'wheat_disease_classifier.dart' show DiseasePrediction;

typedef ChilliClassifier = ChilliDiseaseClassifier;

const String kChilliModelAsset = 'assets/models/chilli_model_quant.tflite';
const String kChilliLabelsAsset = 'assets/models/chilli_labels.txt';
const String kChilliConfigAsset = 'assets/models/chilli_config.json';

/// Shown when the top probability is below unsure_threshold.
/// Must start with "Not sure" (the scan screen checks for that).
const String kChilliNotSureLabel = 'Not sure - confirm with an expert';

/// Shown instead of plain "Healthy". Must contain "Healthy" (the scan screen
/// checks for it to pick the green badge).
const String kChilliHealthyLabel =
    'Healthy - no disease found (check the plant yourself)';

/// Weak classes: shown as "Possible ... - confirm with an expert". The scan
/// screen gives labels starting with "Possible" an orange badge.
const Map<String, String> kChilliPossible = {
  'Leaf_Curl': 'Possible Leaf Curl (virus or mites) - confirm with an expert',
  'Nutrient_Deficiency':
      'Possible Nutrient Deficiency (or virus yellowing) - confirm with an expert',
};

/// Runs in a background isolate. args = [imagePath, inputSize]
Float32List _chilliPreprocess(List<Object> args) {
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

class ChilliDiseaseClassifier {
  late final Interpreter _interpreter;
  late final List<String> _labels;
  int _inputSize = 300;
  double _unsureThreshold = 0.69; // overwritten from chilli_config.json
  double _healthyBoost = 1.0; // overwritten from chilli_config.json
  bool _isLoaded = false;

  bool get isLoaded => _isLoaded;
  double get unsureThreshold => _unsureThreshold;
  double get healthyBoost => _healthyBoost;
  int get inputSize => _inputSize;

  Future<void> loadModel() async {
    if (_isLoaded) return;

    _interpreter = await Interpreter.fromAsset(
      kChilliModelAsset,
      options: InterpreterOptions()..threads = 4,
    );

    // Input size comes from the model itself: shape = [1, H, W, 3]
    final inShape = _interpreter.getInputTensor(0).shape;
    _inputSize = inShape[1];

    final rawLabels = await rootBundle.loadString(kChilliLabelsAsset);
    _labels = rawLabels
        .split('\n')
        .map((l) => l.trim())
        .where((l) => l.isNotEmpty)
        .toList();

    try {
      final cfg = jsonDecode(await rootBundle.loadString(kChilliConfigAsset));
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
        'Model has $outSize output classes but chilli_labels.txt has '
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
    await compute(_chilliPreprocess, <Object>[imageFile.path, _inputSize]);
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
          (i) => MapEntry(_labels[i], scores[i]),
    )..sort((a, b) => b.value.compareTo(a.value));

    final shown =
        ranked.map((e) => MapEntry(_formatLabel(e.key), e.value)).toList();

    // Below the threshold: say "Not sure" and list the other guesses.
    if (ranked.first.value < _unsureThreshold) {
      return DiseasePrediction(
        label: kChilliNotSureLabel,
        confidence: ranked.first.value,
        topPredictions: [
          MapEntry(kChilliNotSureLabel, ranked.first.value),
          ...shown.take(3),
        ],
      );
    }

    // Healthy is never shown as a certainty.
    if (ranked.first.key == 'Healthy') {
      return DiseasePrediction(
        label: kChilliHealthyLabel,
        confidence: ranked.first.value,
        topPredictions: [
          MapEntry(kChilliHealthyLabel, ranked.first.value),
          ...shown.skip(1).take(2),
        ],
      );
    }

    // Weak classes get the "Possible ..." wording.
    final possible = kChilliPossible[ranked.first.key];
    if (possible != null) {
      return DiseasePrediction(
        label: possible,
        confidence: ranked.first.value,
        topPredictions: [
          MapEntry(possible, ranked.first.value),
          ...shown.skip(1).take(2),
        ],
      );
    }

    // Diseases: shown by name.
    return DiseasePrediction(
      label: shown.first.key,
      confidence: ranked.first.value,
      topPredictions: shown.take(3).toList(),
    );
  }

  static const Map<String, String> _displayNames = {
    'Leaf_Curl': 'Leaf Curl (virus or mites)',
    'Leaf_Spot': 'Leaf Spot (Cercospora / Bacterial)',
    'Nutrient_Deficiency': 'Nutrient Deficiency',
    'Powdery_Mildew': 'Powdery Mildew',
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
