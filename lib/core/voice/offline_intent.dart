import 'dart:convert';
import 'dart:io';
import 'dart:math' as math;

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart' show rootBundle;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:tflite_flutter/tflite_flutter.dart';

/// On-phone command recogniser (no internet): Whisper-base encoder + a small
/// head trained on our command list (voice_eval/intent_net). It picks one of a
/// fixed set of labels (screens, yes/no, crops, grades) or 'unknown'.
class OfflineGuess {
  final String label;
  final double confidence;
  const OfflineGuess(this.label, this.confidence);

  // Calibration knobs, tuned with voice_eval/intent_net/eval.py on real clips.
  static const actAt = 0.85, askAt = 0.5;

  bool get isCommand => label != 'unknown';

  /// Sure enough to act without asking.
  bool get sure => isCommand && confidence >= actAt;

  /// Commands that also carry a crop name ("کپاس کی قیمت"), which only a
  /// transcript has: ask the server first when it is reachable.
  static const needsWords = {'insights', 'planting', 'addCrop'};

  /// Act on this guess without waiting for the server.
  bool get skipServer => sure && !needsWords.contains(label);

  /// Worth a "did you mean …?".
  bool get likely => isCommand && confidence >= askAt;
}

const sampleRate = 16000, window = 4 * sampleRate;

/// 16-bit PCM WAV (what the mic recorder writes) -> samples in -1..1, mono.
Float32List readWav(Uint8List bytes) {
  final b = ByteData.sublistView(bytes);
  var channels = 1, pos = 12;
  while (pos + 8 <= bytes.length) {
    final id = ascii.decode(bytes.sublist(pos, pos + 4));
    final size = b.getUint32(pos + 4, Endian.little);
    if (id == 'fmt ') channels = b.getUint16(pos + 10, Endian.little);
    if (id == 'data') {
      final end = math.min(bytes.length, pos + 8 + size);
      final n = (end - pos - 8) ~/ (2 * channels);
      final out = Float32List(n);
      for (var i = 0; i < n; i++) {
        out[i] = b.getInt16(pos + 8 + i * 2 * channels, Endian.little) / 32768.0;
      }
      return out;
    }
    pos += 8 + size + (size & 1);
  }
  throw const FormatException('not a WAV file');
}

/// Same as train.trim_and_pad: drop quiet before/after the speech (frames under
/// 10% of the loudest, keeping 0.15 s either side), keep the first 4 s, pad with zeros.
Float32List trimAndPad(Float32List x) {
  final n = math.max(1, (x.length - 400) ~/ 160 + 1);
  final rms = List<double>.generate(n, (i) {
    final end = math.min(x.length, i * 160 + 400);
    var s = 0.0;
    for (var j = i * 160; j < end; j++) {
      s += x[j] * x[j];
    }
    return end > i * 160 ? math.sqrt(s / (end - i * 160)) : 0.0;
  });
  final peak = rms.reduce(math.max);
  var start = 0, stop = x.length;
  final first = rms.indexWhere((r) => r >= peak * 0.1);
  final last = rms.lastIndexWhere((r) => r >= peak * 0.1);
  if (first >= 0) {
    start = math.max(0, (first - 15) * 160);
    stop = math.min(x.length, (last + 15) * 160 + 400);
  }
  final out = Float32List(window);
  final len = math.min(window, stop - start);
  out.setRange(0, len, x, start);
  return out;
}

const frames = window ~/ 160, melBins = 80, _fftBins = 201;

// Hann-windowed DFT tables (n_fft 400), built once per isolate.
final _dft = () {
  final re = Float64List(_fftBins * 400), im = Float64List(_fftBins * 400);
  for (var n = 0; n < 400; n++) {
    final w = 0.5 - 0.5 * math.cos(2 * math.pi * n / 400); // periodic Hann
    for (var k = 0; k < _fftBins; k++) {
      final a = 2 * math.pi * ((k * n) % 400) / 400;
      re[k * 400 + n] = w * math.cos(a);
      im[k * 400 + n] = -w * math.sin(a);
    }
  }
  return (re, im);
}();

/// Whisper's log-mel of a 4 s window, time first (400 frames x 80), exactly as
/// train.LogMel: reflect-pad 200, 400-point STFT every 160 samples (last frame
/// dropped), power, [filters] (201 x 80, row = FFT bin), log10, floor at max - 8, (x + 4) / 4.
Float32List logMel(Float32List wave, Float32List filters) {
  final x = Float32List(window + 400);
  for (var i = 0; i < 200; i++) {
    x[i] = wave[200 - i];
    x[200 + window + i] = wave[window - 2 - i];
  }
  x.setRange(200, 200 + window, wave);
  final (re, im) = _dft;
  final out = Float32List(frames * melBins);
  final power = Float64List(_fftBins);
  var top = double.negativeInfinity;
  for (var t = 0; t < frames; t++) {
    final o = t * 160;
    for (var k = 0; k < _fftBins; k++) {
      var a = 0.0, b = 0.0;
      final row = k * 400;
      for (var n = 0; n < 400; n++) {
        a += x[o + n] * re[row + n];
        b += x[o + n] * im[row + n];
      }
      power[k] = a * a + b * b;
    }
    for (var m = 0; m < melBins; m++) {
      var e = 0.0;
      for (var k = 0; k < _fftBins; k++) {
        e += power[k] * filters[k * melBins + m];
      }
      final v = math.log(math.max(e, 1e-10)) / math.ln10;
      out[t * melBins + m] = v;
      if (v > top) top = v;
    }
  }
  for (var i = 0; i < out.length; i++) {
    out[i] = (math.max(out[i], top - 8) + 4) / 4;
  }
  return out;
}

/// Softmax over the labels in [allowed] only (the current screen's commands
/// plus 'unknown'); null = all labels.
OfflineGuess bestOf(List<double> logits, List<String> labels, Set<String>? allowed) {
  final keep = [for (final l in labels) allowed == null || allowed.contains(l) || l == 'unknown'];
  var best = keep.indexOf(true);
  for (var i = 0; i < logits.length; i++) {
    if (keep[i] && logits[i] > logits[best]) best = i;
  }
  var sum = 0.0;
  for (var i = 0; i < logits.length; i++) {
    if (keep[i]) sum += math.exp(logits[i] - logits[best]);
  }
  return OfflineGuess(labels[best], 1 / sum); // the winner's softmax share
}

Float32List _prepare((String, Float32List) a) => logMel(trimAndPad(readWav(File(a.$1).readAsBytesSync())), a.$2);

class OfflineIntent {
  static const _model = 'assets/models/voice_intent.tflite';
  static const _labelsAsset = 'assets/models/voice_intent_labels.json';
  static const _melAsset = 'assets/models/voice_intent_mel.bin';

  Interpreter? _interpreter;
  IsolateInterpreter? _runner;
  List<String> _labels = const [];
  late Float32List _filters;
  Future<bool>? _loading;

  /// False when the model is not bundled or fails to load; voice then uses the server only.
  Future<bool> load() => _loading ??= _load();

  Future<bool> _load() async {
    try {
      _labels = List<String>.from(jsonDecode(await rootBundle.loadString(_labelsAsset)) as List);
      final mel = await rootBundle.load(_melAsset);
      _filters = Float32List.fromList(mel.buffer.asFloat32List(mel.offsetInBytes, mel.lengthInBytes ~/ 4));
      _interpreter = await Interpreter.fromAsset(_model, options: InterpreterOptions()..threads = 4);
      _runner = await IsolateInterpreter.create(address: _interpreter!.address);
      return true;
    } catch (e) {
      debugPrint('[ZaraiLink] offline voice model not available: $e');
      return false;
    }
  }

  /// Which command the WAV at [path] is, among [allowed] labels; null if no model.
  Future<OfflineGuess?> classify(String path, {Set<String>? allowed}) async {
    if (!await load()) return null;
    final mel = await compute(_prepare, (path, _filters));
    final output = [List<double>.filled(_labels.length, 0)];
    await _runner!.run(mel.reshape([1, frames, melBins]), output);
    return bestOf(output[0], _labels, allowed);
  }
}

final offlineIntentProvider = Provider<OfflineIntent>((_) => OfflineIntent());
