import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

import '../models/crop_models.dart';

/// The farmer's latest disease scans (one per crop), kept on the phone so the
/// crop dashboard and ZaraiDost know about them (SDS FE-6: advisory refined by
/// disease detection; ZaraiDost "Cure Confirmation" flow).
class LastScan {
  final String crop; // app crop name, 'Wheat'
  final String label; // what the result screen showed
  final String? labelKey; // the model's class name
  final double confidence;
  final bool unsure, healthy;
  final DateTime at;

  const LastScan({
    required this.crop,
    required this.label,
    required this.confidence,
    required this.at,
    this.labelKey,
    this.unsure = false,
    this.healthy = false,
  });

  factory LastScan.fromJson(Map<String, dynamic> j) => LastScan(
    crop: '${j['crop']}',
    label: '${j['label']}',
    labelKey: j['label_key'] as String?,
    confidence: (j['confidence'] as num?)?.toDouble() ?? 0,
    unsure: j['unsure'] == true,
    healthy: j['healthy'] == true,
    at: DateTime.tryParse('${j['at']}') ?? DateTime.now(),
  );

  Map<String, dynamic> toJson() => {
    'crop': crop,
    'label': label,
    'label_key': labelKey,
    'confidence': double.parse(confidence.toStringAsFixed(3)),
    'unsure': unsure,
    'healthy': healthy,
    'at': at.toIso8601String(),
  };
}

class LastScanStore {
  LastScanStore._();
  static const _key = 'm3_last_scans_v1';

  static Future<List<LastScan>> all() async {
    try {
      final raw = (await SharedPreferences.getInstance()).getString(_key);
      if (raw == null) return [];
      return [for (final j in jsonDecode(raw) as List) LastScan.fromJson(Map<String, dynamic>.from(j as Map))];
    } catch (_) {
      return [];
    }
  }

  static Future<LastScan?> forCrop(String crop) async =>
      (await all()).where((s) => s.crop.toLowerCase() == crop.toLowerCase()).firstOrNull;

  /// Newest first, one entry per crop.
  static Future<void> save(LastScan s) async {
    try {
      final list = [
        s,
        for (final x in await all())
          if (x.crop.toLowerCase() != s.crop.toLowerCase()) x,
      ];
      await (await SharedPreferences.getInstance()).setString(
        _key,
        jsonEncode([for (final x in list.take(10)) x.toJson()]),
      );
    } catch (_) {
      // storage unavailable: the scan result itself is unaffected
    }
  }
}

/// The latest scan of [crop] (since sowing) as a disease check, so a
/// diagnosis without a later treatment lowers health (SDS FE-6). Null when
/// there is no scan for this season.
CropAction? scanAsAction(Crop crop, LastScan? scan) => scan == null || scan.at.isBefore(crop.sowingDate)
    ? null
    : CropAction(
        id: 'scan_${scan.at.millisecondsSinceEpoch}',
        cropId: crop.id,
        type: 'disease_check',
        completedAt: scan.at,
        disease: scan.unsure ? null : scan.label,
        outcome: scan.healthy ? 'healthy' : null,
      );
