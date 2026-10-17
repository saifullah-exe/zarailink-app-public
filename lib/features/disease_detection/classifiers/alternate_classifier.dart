
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart' show rootBundle;
import 'package:image/image.dart' as img;
import 'package:tflite_flutter/tflite_flutter.dart';

import 'wheat_disease_classifier.dart' show DiseasePrediction, rawTop3;
export 'wheat_disease_classifier.dart' show DiseasePrediction;

/// Runs in a background isolate. args = [imagePath, inputSize]
Float32List _preprocessFg(List<Object> args) {
  final path = args[0] as String;
  final size = args[1] as int;

  var image = img.decodeImage(File(path).readAsBytesSync());
  if (image == null) throw Exception('Could not read this image.');
  image = img.bakeOrientation(image); // phone photos carry EXIF rotation

  final resized = img.copyResize(
    image,
    width: size,
    height: size,
    interpolation: img.Interpolation.linear,
  );

  final input = Float32List(size * size * 3);
  var i = 0;
  for (var y = 0; y < size; y++) {
    for (var x = 0; x < size; x++) {
      final p = resized.getPixel(x, y);
      input[i++] = p.r / 255.0; // 0-1, as FarmGuardian's app does
      input[i++] = p.g / 255.0;
      input[i++] = p.b / 255.0;
    }
  }
  return input;
}

class AlternateClassifier {
  /// One of: tomato, wheat
  final String crop;
  AlternateClassifier(this.crop);

  late final Interpreter _interpreter;
  // Runs the model off the UI thread (a big model freezes the screen otherwise).
  late final IsolateInterpreter _runner;
  late final List<String> _labels;
  int _inputSize = 224;
  bool _isLoaded = false;

  bool get isLoaded => _isLoaded;

  String get _modelAsset => 'assets/models/alternates/$crop.tflite';
  String get _labelsAsset => 'assets/models/alternates/${crop}_labels.txt';

  Future<void> loadModel() async {
    if (_isLoaded) return;

    _interpreter = await Interpreter.fromAsset(
      _modelAsset,
      options: InterpreterOptions()..threads = 4,
    );
    _inputSize = _interpreter.getInputTensor(0).shape[1];

    final rawLabels = await rootBundle.loadString(_labelsAsset);
    _labels = rawLabels
        .split('\n')
        .map((l) => l.trim())
        .where((l) => l.isNotEmpty)
        .toList();

    final outSize = _interpreter.getOutputTensor(0).shape.last;
    if (outSize != _labels.length) {
      throw StateError(
        'The $crop model has $outSize outputs but ${crop}_labels.txt '
        'has ${_labels.length} lines - they must match exactly.',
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
        await compute(_preprocessFg, <Object>[imageFile.path, _inputSize]);
    final input = flat.reshape([1, _inputSize, _inputSize, 3]);
    final output = [List<double>.filled(_labels.length, 0.0)];

    await _runner.run(input, output);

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

  // Their rice model calls healthy leaves "normal"; show it as Healthy so the
  // result card colours it like the other crops.
  String _formatLabel(String label) =>
      label == 'normal' ? 'Healthy (normal)' : label.replaceAll('_', ' ');

  void dispose() {
    if (_isLoaded) {
      _runner.close().whenComplete(_interpreter.close);
      _isLoaded = false;
    }
  }
}
