
import 'dart:convert';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart' show rootBundle;
import 'package:image/image.dart' as img;
import 'package:tflite_flutter/tflite_flutter.dart';

import 'wheat_disease_classifier.dart' show DiseasePrediction, rawTop3;
export 'wheat_disease_classifier.dart' show DiseasePrediction;

typedef MangoClassifier = MangoDiseaseClassifier;

const String kMangoModelAsset = 'assets/models/mango_model_quant.tflite';
const String kMangoLabelsAsset = 'assets/models/mango_labels.txt';
const String kMangoConfigAsset = 'assets/models/mango_config.json';

/// Shown when the top probability is below unsure_threshold.
/// Must start with "Not sure" (the scan screen checks for that).
const String kMangoNotSureLabel = 'Not sure - confirm with an expert';

/// Shown instead of plain "Healthy". Must contain "Healthy" (the scan screen
/// checks for it to pick the green badge).
const String kMangoHealthyLabel =
    'Healthy - no disease found (check the leaf yourself)';

/// Classes the model still outputs but the app does not show (bad results in
/// the phone/Google test, 2026-10-13). Fix planned for a later version.
const List<String> kMangoUnreliable = ['Anthracnose', 'Die_Back'];

/// Runs in a background isolate. args = [imagePath, inputSize]
Float32List _mangoPreprocess(List<Object> args) {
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

class MangoDiseaseClassifier {
  late final Interpreter _interpreter;
  // Runs the model off the UI thread (a big model freezes the screen otherwise).
  late final IsolateInterpreter _runner;
  late final List<String> _labels;
  int _inputSize = 300;
  double _unsureThreshold = 0.52; // overwritten from mango_config.json
  double _healthyBoost = 1.0; // overwritten from mango_config.json
  bool _isLoaded = false;

  bool get isLoaded => _isLoaded;
  double get unsureThreshold => _unsureThreshold;
  double get healthyBoost => _healthyBoost;
  int get inputSize => _inputSize;

  Future<void> loadModel() async {
    if (_isLoaded) return;

    _interpreter = await Interpreter.fromAsset(
      kMangoModelAsset,
      options: InterpreterOptions()..threads = 4,
    );

    // Input size comes from the model itself: shape = [1, H, W, 3]
    final inShape = _interpreter.getInputTensor(0).shape;
    _inputSize = inShape[1];

    final rawLabels = await rootBundle.loadString(kMangoLabelsAsset);
    _labels = rawLabels
        .split('\n')
        .map((l) => l.trim())
        .where((l) => l.isNotEmpty)
        .toList();

    try {
      final cfg = jsonDecode(await rootBundle.loadString(kMangoConfigAsset));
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
        'Model has $outSize output classes but mango_labels.txt has '
            '${_labels.length} lines - they must match exactly '
            '(the file must contain ONLY the class names, one per line).',
      );
    }

    _runner = await IsolateInterpreter.create(address: _interpreter.address);
    _isLoaded = true;
  }

  Future<DiseasePrediction> classify(File imageFile) async {
    if (!_isLoaded) {
      throw StateError('Call loadModel() before classify().');
    }

    final flat =
    await compute(_mangoPreprocess, <Object>[imageFile.path, _inputSize]);
    final input = flat.reshape([1, _inputSize, _inputSize, 3]);
    final output = [List<double>.filled(_labels.length, 0.0)];

    await _runner.run(input, output);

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

    // Hidden classes never appear in the guesses list.
    final shown = ranked
        .where((e) => !kMangoUnreliable.contains(e.key))
        .map((e) => MapEntry(_formatLabel(e.key), e.value))
        .toList();

    // Below the threshold, or a hidden class on top: say "Not sure" and list
    // the other guesses.
    final unreliable = kMangoUnreliable.contains(ranked.first.key);
    if (ranked.first.value < _unsureThreshold || unreliable) {
      return DiseasePrediction(
        label: kMangoNotSureLabel,
        confidence: ranked.first.value,
        rawTop: rawTop3(_labels, scores),
        isUnsure: true,
        topPredictions: [
          MapEntry(kMangoNotSureLabel, ranked.first.value),
          ...shown.take(3),
        ],
      );
    }

    // Healthy is never shown as a certainty.
    if (ranked.first.key == 'Healthy') {
      return DiseasePrediction(
        label: kMangoHealthyLabel,
        confidence: ranked.first.value,
        rawTop: rawTop3(_labels, scores),
        topPredictions: [
          MapEntry(kMangoHealthyLabel, ranked.first.value),
          ...shown.skip(1).take(2),
        ],
      );
    }

    // Diseases: shown by name.
    return DiseasePrediction(
      label: shown.first.key,
      confidence: ranked.first.value,
      rawTop: rawTop3(_labels, scores),
      topPredictions: shown.take(3).toList(),
    );
  }

  static const Map<String, String> _displayNames = {
    'Bacterial_Canker': 'Bacterial Canker (Black Spot)',
    'Gall_Midge': 'Gall Midge (Leaf Galls)',
    'Sooty_Mould': 'Sooty Mould',
  };

  String _formatLabel(String label) =>
      _displayNames[label] ?? label.replaceAll('_', ' ');

  void dispose() {
    if (_isLoaded) {
      _runner.close().whenComplete(_interpreter.close);
      _isLoaded = false;
    }
  }
}
