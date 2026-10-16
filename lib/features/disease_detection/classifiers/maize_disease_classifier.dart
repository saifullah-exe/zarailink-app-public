// ============================================================================
// maize_disease_classifier.dart
// Adapted from sugarcane_disease_classifier.dart. Adds two things from
// maize_config.json:
//   - healthy_boost: Healthy probability is multiplied by it, then the scores
//     are renormalised (1.0 for maize v2 = no change).
//   - unsure_threshold: below it the answer becomes kNotSureLabel and the
//     model's guesses are still listed under "Other possibilities".
//
// pubspec.yaml assets (already covered by "- assets/models/"):
//   - assets/models/maize_model_quant.tflite
//   - assets/models/maize_labels.txt      (from the Kaggle export zip)
//   - assets/models/maize_config.json     (from the Kaggle export zip)
//
// MODEL INPUT (must match training):
//   RGB, float32, RAW 0-255 pixels (NO /255), whole image squashed to the
//   model's input size (300x300 for the B3 model, read from the model itself).
//   Large photos are shrunk with an averaging (antialiased) filter.
//
// Classes (v2): Common_Rust, Fall_Armyworm, Gray_Leaf_Spot, Healthy,
// Northern_Leaf_Blight. Fall_Armyworm was trained on whole-plant photos.
// ============================================================================

import 'dart:convert';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart' show rootBundle;
import 'package:image/image.dart' as img;
import 'package:tflite_flutter/tflite_flutter.dart';

import 'wheat_disease_classifier.dart' show DiseasePrediction, rawTop3;
export 'wheat_disease_classifier.dart' show DiseasePrediction;

typedef MaizeClassifier = MaizeDiseaseClassifier;

const String kMaizeModelAsset = 'assets/models/maize_model_quant.tflite';
const String kMaizeLabelsAsset = 'assets/models/maize_labels.txt';
const String kMaizeConfigAsset = 'assets/models/maize_config.json';

/// Shown when the top probability is below unsure_threshold.
/// Must start with "Not sure" (the scan screen checks for that).
const String kMaizeNotSureLabel = 'Not sure - confirm with an expert';

/// Classes that failed the phone test (2026-10-10). A top answer in this list
/// becomes kMaizeNotSureLabel, with the guesses under "Other possibilities".
/// Northern_Leaf_Blight: trained almost only on grey-backdrop close-ups,
/// failed on real photos; fix planned for phase 2.
const List<String> kMaizeUnreliable = ['Northern_Leaf_Blight'];

/// Runs in a background isolate. args = [imagePath, inputSize]
Float32List _maizePreprocess(List<Object> args) {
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

class MaizeDiseaseClassifier {
  late final Interpreter _interpreter;
  late final List<String> _labels;
  int _inputSize = 300;
  double _unsureThreshold = 0.58; // overwritten from maize_config.json
  double _healthyBoost = 1.0; // overwritten from maize_config.json
  bool _isLoaded = false;

  bool get isLoaded => _isLoaded;
  double get unsureThreshold => _unsureThreshold;
  double get healthyBoost => _healthyBoost;
  int get inputSize => _inputSize;

  Future<void> loadModel() async {
    if (_isLoaded) return;

    _interpreter = await Interpreter.fromAsset(
      kMaizeModelAsset,
      options: InterpreterOptions()..threads = 4,
    );

    // Input size comes from the model itself: shape = [1, H, W, 3]
    final inShape = _interpreter.getInputTensor(0).shape;
    _inputSize = inShape[1];

    final rawLabels = await rootBundle.loadString(kMaizeLabelsAsset);
    _labels = rawLabels
        .split('\n')
        .map((l) => l.trim())
        .where((l) => l.isNotEmpty)
        .toList();

    try {
      final cfg = jsonDecode(await rootBundle.loadString(kMaizeConfigAsset));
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
        'Model has $outSize output classes but maize_labels.txt has '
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
    await compute(_maizePreprocess, <Object>[imageFile.path, _inputSize]);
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

    // Below the threshold, or a failed class on top: say "Not sure" and list
    // all top guesses.
    final unreliable =
    kMaizeUnreliable.map(_formatLabel).contains(ranked.first.key);
    if (ranked.first.value < _unsureThreshold || unreliable) {
      return DiseasePrediction(
        label: kMaizeNotSureLabel,
        confidence: ranked.first.value,
        rawTop: rawTop3(_labels, scores),
        isUnsure: true,
        topPredictions: [
          MapEntry(kMaizeNotSureLabel, ranked.first.value),
          ...ranked.take(3),
        ],
      );
    }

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
