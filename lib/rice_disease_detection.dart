// rice_disease_detection.dart
//
// Runs the rice_model_int8.tflite file on-device to classify a rice leaf
// photo into a disease class + confidence score. No server call — the
// model ships as an asset inside the Flutter app.
//
// Adapted from the wheat_disease_classifier.dart pattern. The one
// substantive difference: this model is INT8-quantized (the wheat one
// was plain float32), so preprocessing feeds raw uint8 bytes instead of
// floats, and the output needs dequantizing back into real 0.0-1.0
// probabilities before ranking.

import 'dart:io';
import 'dart:typed_data';

import 'package:flutter/services.dart' show rootBundle;
import 'package:image/image.dart' as img;
import 'package:tflite_flutter/tflite_flutter.dart';

import 'wheat_disease_classifier.dart' show DiseasePrediction;
export 'wheat_disease_classifier.dart' show DiseasePrediction;

class RiceDiseaseClassifier {
  static const String _modelAsset = 'assets/models/rice_model_int8.tflite';
  static const String _labelsAsset = 'assets/models/rice_labels.txt';
  static const int _inputSize = 224; // must match IMG_SIZE in training

  late final Interpreter _interpreter;
  late final List<String> _labels;
  late final double _outputScale;
  late final int _outputZeroPoint;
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

    final outputTensor = _interpreter.getOutputTensor(0);
    if (outputTensor.shape.last != _labels.length) {
      throw StateError(
        'Model has ${outputTensor.shape.last} output classes but '
            'rice_labels.txt has ${_labels.length} lines — they must match exactly.',
      );
    }

    // Unlike the wheat model, this one is INT8-quantized: outputs come
    // back as raw uint8 values (0-255) that need dequantizing back into real
    // 0.0-1.0 probabilities using the model's own scale/zeroPoint.
    _outputScale = (outputTensor.params.scale != 0.0)
        ? outputTensor.params.scale
        : 0.00390625;
    _outputZeroPoint = outputTensor.params.zeroPoint;

    _isLoaded = true;
  }

  /// Resizes and formats the image the way the model expects.
  ///
  /// IMPORTANT: unlike the wheat model (float32), this INT8 model expects
  /// raw uint8 pixel values (0-255) directly as input — no float
  /// conversion, and no dividing by 255.
  Uint8List _preprocess(File imageFile) {
    final bytes = imageFile.readAsBytesSync();
    var decoded = img.decodeImage(bytes);
    if (decoded == null) {
      throw Exception('Could not decode image file: ${imageFile.path}');
    }
    decoded = img.bakeOrientation(decoded);
    final resized = img.copyResize(
      decoded,
      width: _inputSize,
      height: _inputSize,
    );

    final input = Uint8List(_inputSize * _inputSize * 3);
    var i = 0;
    for (var y = 0; y < _inputSize; y++) {
      for (var x = 0; x < _inputSize; x++) {
        final pixel = resized.getPixel(x, y);
        input[i++] = pixel.r.toInt();
        input[i++] = pixel.g.toInt();
        input[i++] = pixel.b.toInt();
      }
    }
    return input;
  }

  /// Runs inference on [imageFile] and returns the predicted disease +
  /// confidence, along with the top-3 predictions for a richer UI.
  Future<DiseasePrediction> classify(File imageFile) async {
    if (!_isLoaded) {
      throw StateError('Call loadModel() before classify().');
    }

    final input = _preprocess(imageFile).reshape([1, _inputSize, _inputSize, 3]);
    final output = List.filled(1 * _labels.length, 0).reshape([1, _labels.length]);

    _interpreter.run(input, output);

    // Dequantize: real_probability = (raw_uint8 - zeroPoint) * scale
    final rawOutput = List<int>.from(output[0] as List);
    final scores = rawOutput
        .map((value) => ((value - _outputZeroPoint) * _outputScale).clamp(0.0, 1.0))
        .toList();

    final ranked = List.generate(
      scores.length,
      (i) => MapEntry(_labels[i], scores[i]),
    )..sort((a, b) => b.value.compareTo(a.value));

    return DiseasePrediction(
      label: ranked.first.key,
      confidence: ranked.first.value,
      topPredictions: ranked.take(3).toList(),
    );
  }

  void dispose() {
    if (_isLoaded) {
      _interpreter.close();
    }
  }
}