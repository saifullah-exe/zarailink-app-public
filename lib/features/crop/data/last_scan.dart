import 'dart:convert';

import 'package:flutter/foundation.dart' show ValueNotifier;
import 'package:shared_preferences/shared_preferences.dart';

import '../engine/crop_protection.dart' show ProblemEvent, SoilStatus;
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

  /// Before the history existed: the latest scans are the history.
  static Future<List<LastScan>> _legacy() => all();

  static Future<LastScan?> forCrop(String crop) async =>
      (await all()).where((s) => s.crop.toLowerCase() == crop.toLowerCase()).firstOrNull;

  /// Newest first, one entry per crop. Also kept in [ScanHistory].
  /// Goes up after every saved scan, so open crop screens rebuild and a new
  /// disease's treatment shows at once.
  static final revision = ValueNotifier<int>(0);

  static Future<void> save(LastScan s) async {
    await ScanHistory.add(s);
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
    revision.value++;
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

/// Every scan of the last year (newest first, at most [_max]): a treatment
/// course starts from the scan that found the problem and its check is a
/// later scan, so the latest one alone is not enough.
class ScanHistory {
  ScanHistory._();
  static const _key = 'm3_scan_history_v1';
  static const _max = 80;

  static Future<List<LastScan>> all() async {
    try {
      final raw = (await SharedPreferences.getInstance()).getString(_key);
      if (raw == null) return LastScanStore._legacy();
      return [for (final j in jsonDecode(raw) as List) LastScan.fromJson(Map<String, dynamic>.from(j as Map))];
    } catch (_) {
      return [];
    }
  }

  static Future<void> add(LastScan s) async {
    try {
      final cutoff = DateTime.now().subtract(const Duration(days: 400));
      final list = [s, ...(await all()).where((x) => x.at.isAfter(cutoff) && x.at != s.at)];
      await (await SharedPreferences.getInstance()).setString(
        _key,
        jsonEncode([for (final x in list.take(_max)) x.toJson()]),
      );
    } catch (_) {}
  }

  static Future<List<LastScan>> forCrop(String crop) async =>
      (await all()).where((s) => s.crop.toLowerCase() == crop.toLowerCase()).toList();
}

/// Scans of [crop]'s type since it was sown, as problem events.
List<ProblemEvent> problemEventsFromScans(Crop crop, List<LastScan> scans) => [
  for (final s in scans)
    if (s.crop.toLowerCase() == crop.cropType.toLowerCase() && !s.at.isBefore(crop.sowingDate))
      ProblemEvent(at: s.at, source: 'scan', label: s.labelKey ?? s.label, unsure: s.unsure, healthy: s.healthy),
];

/// The soil status of each field (plot id → status), kept on the phone so
/// the background reminder check knows it offline.
class SoilStatusStore {
  SoilStatusStore._();
  static const _key = 'm3_soil_status_v1';

  static Future<Map<String, SoilStatus>> all() async {
    try {
      final raw = (await SharedPreferences.getInstance()).getString(_key);
      if (raw == null) return {};
      return {
        for (final e in (jsonDecode(raw) as Map).entries)
          '${e.key}': SoilStatus.fromJson(Map<String, dynamic>.from(e.value as Map)),
      };
    } catch (_) {
      return {};
    }
  }

  static Future<SoilStatus?> forPlot(String? plotId) async => plotId == null ? null : (await all())[plotId];

  static Future<void> save(String plotId, SoilStatus s) async {
    try {
      final m = {...await all(), plotId: s};
      await (await SharedPreferences.getInstance()).setString(
        _key,
        jsonEncode({for (final e in m.entries) e.key: e.value.toJson()}),
      );
    } catch (_) {}
  }
}
