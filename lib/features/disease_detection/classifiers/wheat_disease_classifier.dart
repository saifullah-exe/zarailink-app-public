
import 'dart:io';
import 'dart:typed_data';

import 'package:flutter/foundation.dart' show compute;
import 'package:flutter/services.dart' show rootBundle;
import 'package:image/image.dart' as img;
import 'package:tflite_flutter/tflite_flutter.dart';

/// Result of classifying one image.
class DiseasePrediction {
  final String label; // display text ("Possible ...", "Not sure ...", names)
  final double confidence; // 0.0 - 1.0
  final List<MapEntry<String, double>> topPredictions; // top-3, sorted desc

  final List<MapEntry<String, double>> rawTop;

  /// true when the app shows "Not sure - confirm with an expert" (below the
  /// unsure threshold, or a class on a crop's unreliable list).
  final bool isUnsure;

  DiseasePrediction({
    required this.label,
    required this.confidence,
    required this.topPredictions,
    this.rawTop = const [],
    this.isUnsure = false,
  });

  /// The model's top class (raw name), or null if not available.
  String? get labelKey => rawTop.isEmpty ? null : rawTop.first.key;

  @override
  String toString() =>
      '$label (${(confidence * 100).toStringAsFixed(1)}% confidence)';
}

/// Top-3 raw (labels-file) class names with their scores, sorted desc.
List<MapEntry<String, double>> rawTop3(List<String> labels, List<double> scores) {
  final ranked = List.generate(
    scores.length,
    (i) => MapEntry(labels[i].trim(), scores[i]),
  )..sort((a, b) => b.value.compareTo(a.value));
  return ranked.take(3).toList();
}

/// Decode, straighten and resize in a background isolate ([compute]):
/// args = [path, inputSize].
Float32List _wheatPreprocess(List<Object> args) {
  final path = args[0] as String;
  final size = args[1] as int;
  var decoded = img.decodeImage(File(path).readAsBytesSync());
  if (decoded == null) {
    throw Exception('Could not decode image file: $path');
  }
  decoded = img.bakeOrientation(decoded);
  final resized = img.copyResize(decoded, width: size, height: size);

  final input = Float32List(size * size * 3);
  var i = 0;
  for (var y = 0; y < size; y++) {
    for (var x = 0; x < size; x++) {
      final pixel = resized.getPixel(x, y);
      input[i++] = pixel.r.toDouble();
      input[i++] = pixel.g.toDouble();
      input[i++] = pixel.b.toDouble();
    }
  }
  return input;
}

class WheatDiseaseClassifier {
  static const String _modelAsset = 'assets/models/wheat_model.tflite';
  static const String _labelsAsset = 'assets/models/labels_wheat.txt';
  static const int _inputSize = 224; // must match IMG_SIZE in training

  late final Interpreter _interpreter;
  // Runs the model off the UI thread (a big model freezes the screen otherwise).
  late final IsolateInterpreter _runner;
  late final List<String> _labels;
  bool _isLoaded = false;
  bool get isLoaded => _isLoaded;

  /// Loads the model + label file from the app bundle. Call once, e.g. in
  /// initState() or an app-level startup routine, and reuse the instance.
  Future<void> loadModel() async {
    _interpreter = await Interpreter.fromAsset(_modelAsset);

    final rawLabels = await rootBundle.loadString(_labelsAsset);
    _labels = rawLabels
        .split('\n')
        .map((l) => l.trim())
        .where((l) => l.isNotEmpty)
        .toList();

    final outputShape = _interpreter.getOutputTensor(0).shape;
    if (outputShape.last != _labels.length) {
      throw StateError(
        'Model has ${outputShape.last} output classes but labels.txt has '
            '${_labels.length} lines — they must match exactly.',
      );
    }

    _runner = await IsolateInterpreter.create(address: _interpreter.address);
    _isLoaded = true;
  }

  /// Runs inference on [imageFile] and returns the predicted disease +
  /// confidence, along with the top-3 predictions for a richer UI.
  Future<DiseasePrediction> classify(File imageFile) async {
    if (!_isLoaded) {
      throw StateError('Call loadModel() before classify().');
    }

    final flat = await compute(_wheatPreprocess, <Object>[imageFile.path, _inputSize]);
    final input = flat.reshape([1, _inputSize, _inputSize, 3]);
    final output = List.filled(1 * _labels.length, 0.0).reshape([1, _labels.length]);

    await _runner.run(input, output);

    final scores = List<double>.from(output[0] as List);
    final ranked = List.generate(
      scores.length,
          (i) => MapEntry(_labels[i], scores[i]),
    )..sort((a, b) => b.value.compareTo(a.value));

    return DiseasePrediction(
      label: ranked.first.key,
      confidence: ranked.first.value,
      rawTop: rawTop3(_labels, scores),
      topPredictions: ranked.take(3).toList(),
    );
  }

  void dispose() {
    if (_isLoaded) {
      _runner.close().whenComplete(_interpreter.close);
    }
  }
}