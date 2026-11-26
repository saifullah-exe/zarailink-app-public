import 'dart:io';
import 'dart:math' as math;
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:zarailink_app/core/voice/offline_intent.dart';

Uint8List wav(Float32List x) {
  final b = ByteData(44 + x.length * 2);
  void tag(int at, String s) => s.codeUnits.asMap().forEach((i, c) => b.setUint8(at + i, c));
  tag(0, 'RIFF');
  b.setUint32(4, 36 + x.length * 2, Endian.little);
  tag(8, 'WAVE');
  tag(12, 'fmt ');
  b.setUint32(16, 16, Endian.little);
  b.setUint16(20, 1, Endian.little); // PCM
  b.setUint16(22, 1, Endian.little); // mono
  b.setUint32(24, 16000, Endian.little);
  b.setUint32(28, 32000, Endian.little);
  b.setUint16(32, 2, Endian.little);
  b.setUint16(34, 16, Endian.little);
  tag(36, 'data');
  b.setUint32(40, x.length * 2, Endian.little);
  for (var i = 0; i < x.length; i++) {
    b.setInt16(44 + i * 2, (x[i] * 32767).round(), Endian.little);
  }
  return b.buffer.asUint8List();
}

void main() {
  test('trim matches train.trim_and_pad (1 s silence, 1 s tone, 1 s silence)', () {
    final x = Float32List(48000);
    for (var i = 0; i < 16000; i++) {
      x[16000 + i] = 0.5 * math.sin(2 * math.pi * 440 * i / 16000);
    }
    final y = trimAndPad(readWav(wav(x)));
    expect(y.length, 64000);
    // reference numbers printed by the Python version on the same signal
    expect(y.indexWhere((v) => v != 0), 2721);
    expect(y.lastIndexWhere((v) => v != 0), 18719);
  });

  test('log-mel matches train.LogMel (Python reference values)', () {
    final x = Float32List(48000);
    for (var i = 0; i < 16000; i++) {
      x[16000 + i] = 0.5 * math.sin(2 * math.pi * 440 * i / 16000);
    }
    final bytes = File('assets/models/voice_intent_mel.bin').readAsBytesSync();
    final filters = bytes.buffer.asFloat32List(bytes.offsetInBytes, bytes.lengthInBytes ~/ 4);
    final m = logMel(trimAndPad(readWav(wav(x))), filters); // (400 frames x 80), time first
    double at(int t, int bin) => m[t * melBins + bin];
    var best = 0;
    for (var b = 1; b < melBins; b++) {
      if (at(60, b) > at(60, best)) best = b;
    }
    expect(best, 11); // 440 Hz lands in mel bin 11
    expect(at(60, 11), closeTo(1.438197, 1e-3));
    expect(at(18, 10), closeTo(1.3494511, 1e-3));
    expect(at(117, 11), closeTo(1.2929153, 1e-3));
    expect(at(60, 40), closeTo(-0.561803, 1e-3)); // floor: max - 8
    expect(m.reduce((a, b) => a + b) / m.length, closeTo(-0.53047913, 1e-3));
  });

  test('silence and very short clips do not crash', () {
    expect(trimAndPad(Float32List(100)).length, 64000);
    expect(trimAndPad(Float32List(0)).length, 64000);
  });

  test('screen mask: a label not allowed here can never win', () {
    const labels = ['bids', 'home', 'unknown'];
    final all = bestOf([5, 1, 0], labels, null);
    expect(all.label, 'bids');
    final farmer = bestOf([5, 1, 0], labels, {'home'});
    expect(farmer.label, 'home');
    expect(farmer.confidence, closeTo(math.e / (math.e + 1), 1e-9));
  });

  test('thresholds: sure acts, likely asks, unknown never acts', () {
    expect(const OfflineGuess('home', 0.9).sure, isTrue);
    expect(const OfflineGuess('home', 0.6).sure, isFalse);
    expect(const OfflineGuess('home', 0.6).likely, isTrue);
    expect(const OfflineGuess('unknown', 0.99).likely, isFalse);
    expect(const OfflineGuess('insights', 0.99).skipServer, isFalse); // the crop name needs words
  });
}
