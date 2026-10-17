
import 'dart:convert';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart' show rootBundle;
import 'package:image/image.dart' as img;
import 'package:tflite_flutter/tflite_flutter.dart';

import 'wheat_disease_classifier.dart' show DiseasePrediction, rawTop3;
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

const int kTileGrid = 3;
const double kTileCrop = 0.45;

Float32List _toInput(img.Image image, int size) {
  // Averaging filter when shrinking (matches the antialiased resize used in
  // training/Kaggle); plain bilinear only when the image is already small.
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

/// Runs in a background isolate. args = [imagePath, inputSize, tiles]
/// Returns the whole-photo input first, then (if tiles) the 9 crop inputs.
List<Float32List> _chilliPreprocess(List<Object> args) {
  final path = args[0] as String;
  final size = args[1] as int;
  final tiles = args[2] as bool;

  final bytes = File(path).readAsBytesSync();
  var image = img.decodeImage(bytes);
  if (image == null) throw Exception('Could not read this image.');

  image = img.bakeOrientation(image); // phone photos carry EXIF rotation

  final inputs = <Float32List>[_toInput(image, size)];
  if (tiles) {
    final w = image.width, h = image.height;
    final cw = (w * kTileCrop).floor().clamp(1, w);
    final ch = (h * kTileCrop).floor().clamp(1, h);
    for (var gy = 0; gy < kTileGrid; gy++) {
      for (var gx = 0; gx < kTileGrid; gx++) {
        final x0 = (gx * (w - cw) / (kTileGrid - 1)).round();
        final y0 = (gy * (h - ch) / (kTileGrid - 1)).round();
        final crop = img.copyCrop(image, x: x0, y: y0, width: cw, height: ch);
        inputs.add(_toInput(crop, size));
      }
    }
  }
  return inputs;
}

class ChilliDiseaseClassifier {
  late final Interpreter _interpreter;
  // Runs the model off the UI thread (a big model freezes the screen otherwise).
  late final IsolateInterpreter _runner;
  late final List<String> _labels;
  int _inputSize = 300;
  double _unsureThreshold = 0.60; // overwritten from chilli_config.json
  double _healthyBoost = 1.0; // overwritten from chilli_config.json
  bool _tiles = true; // overwritten from chilli_config.json ("tiles")
  double _tileMix = 0.5; // whole-photo weight, from chilli_config.json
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
      if (cfg['tiles'] != null) {
        _tiles = cfg['tiles'] as bool;
      }
      if (cfg['tile_mix'] != null) {
        _tileMix = (cfg['tile_mix'] as num).toDouble();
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

    _runner = await IsolateInterpreter.create(address: _interpreter.address);
    _isLoaded = true;
  }

  Future<DiseasePrediction> classify(File imageFile) async {
    if (!_isLoaded) {
      throw StateError('Call loadModel() before classify().');
    }

    final inputs = await compute(
        _chilliPreprocess, <Object>[imageFile.path, _inputSize, _tiles]);

    Future<List<double>> run(Float32List flat) async {
      final output = [List<double>.filled(_labels.length, 0.0)];
      await _runner.run(flat.reshape([1, _inputSize, _inputSize, 3]), output);
      return List<double>.from(output[0]);
    }

    // Whole photo, then (tiled scanning) mixed with the mean of the 9 crops.
    final scores = await run(inputs.first);
    if (inputs.length > 1) {
      final cropMean = List<double>.filled(_labels.length, 0.0);
      for (final crop in inputs.skip(1)) {
        final s = await run(crop);
        for (var i = 0; i < s.length; i++) {
          cropMean[i] += s[i] / (inputs.length - 1);
        }
      }
      for (var i = 0; i < scores.length; i++) {
        scores[i] = _tileMix * scores[i] + (1 - _tileMix) * cropMean[i];
      }
    }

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
        rawTop: rawTop3(_labels, scores),
        isUnsure: true,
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
        rawTop: rawTop3(_labels, scores),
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
        rawTop: rawTop3(_labels, scores),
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
      rawTop: rawTop3(_labels, scores),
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
      _runner.close().whenComplete(_interpreter.close);
      _isLoaded = false;
    }
  }
}
