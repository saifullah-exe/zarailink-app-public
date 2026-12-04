import 'dart:convert';
import 'dart:developer' as dev;
import 'dart:io';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:http_parser/http_parser.dart' show MediaType;

import '../../../core/services/api_service.dart';
import '../classifiers/wheat_disease_classifier.dart' show DiseasePrediction;

/// Sends a finished on-phone scan to `POST /disease/detect` (api reference
/// §19.3): the photo plus the phone's own result, so the server stores the
/// real diagnosis (history, reels personalisation, ZaraiDost) instead of its
/// placeholder. The result on screen never waits for this.
typedef DetectUploader = Future<void> Function(File image, String crop, DiseasePrediction p);

/// Overridden in tests with a fake (no network).
final detectUploaderProvider = Provider<DetectUploader>((_) => uploadPhoneResult);

/// The multipart fields for [p] (without the image).
Map<String, String> phoneResultFields(String crop, DiseasePrediction p) => {
      'crop_type': crop,
      'inference_mode': 'on_device',
      'label_key': ?p.labelKey,
      'display_label': p.label,
      'confidence': p.confidence.clamp(0.0, 1.0).toStringAsFixed(4),
      'is_unsure': p.isUnsure.toString(),
      'top3': jsonEncode([
        for (final e in p.rawTop.take(3)) {'label_key': e.key, 'p': double.parse(e.value.toStringAsFixed(4))},
      ]),
    };

/// Never throws: a scan that could not be sent (offline, a buyer account,
/// the server busy) is only logged.
Future<void> uploadPhoneResult(File image, String crop, DiseasePrediction p) async {
  try {
    if (!image.existsSync() || image.lengthSync() > 10 * 1024 * 1024) return;
    final png = image.path.toLowerCase().endsWith('.png');
    await ApiClient.instance.postForm(
      '/api/v1/disease/detect',
      fields: phoneResultFields(crop, p),
      files: {'image': (path: image.path, type: MediaType('image', png ? 'png' : 'jpeg'))},
    );
  } catch (e) {
    dev.log('[disease] phone result not sent: $e', name: 'disease');
  }
}
