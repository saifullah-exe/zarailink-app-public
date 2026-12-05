import 'dart:convert';

import 'package:flutter/services.dart' show rootBundle;

import 'crop_calendar.dart';

/// assets/crop_advisory/crop_protection.json, parsed: what to do when a leaf
/// scan (or the farmer) reports a disease or pest on a crop: field work,
/// which medicine, its dose, how many sprays and how far apart, and how long
/// to wait before harvest. The backend reminder jobs and ZaraiDost read the
/// same file.
const String kCropProtectionAsset = 'assets/crop_advisory/crop_protection.json';

/// "Yellow Rust" / "Yellow_Rust" / "yellow rust" → "yellow rust".
String problemKeyNorm(String s) => s.replaceAll(RegExp(r'[_\-\s]+'), ' ').trim().toLowerCase();

/// One medicine (or leaf feed).
class ProtectProduct {
  final String id;
  final LText name, dose;

  /// FRAC / IRAC resistance group: the next course uses another one.
  final String group;

  /// Days to wait between the last spray and harvest / picking.
  final int phiDays;

  /// spray | granule
  final String method;

  /// medicine | nutrient
  final String type;

  const ProtectProduct({
    required this.id,
    required this.name,
    required this.dose,
    required this.group,
    required this.phiDays,
    this.method = 'spray',
    this.type = 'medicine',
  });

  factory ProtectProduct.fromJson(String id, Map<String, dynamic> j) => ProtectProduct(
    id: id,
    name: LText.fromJson(j['name']),
    dose: LText.fromJson(j['dose']),
    group: '${j['group'] ?? ''}',
    phiDays: (j['phi_days'] as num?)?.toInt() ?? 0,
    method: '${j['method'] ?? 'spray'}',
    type: '${j['type'] ?? 'medicine'}',
  );
}

/// A disease, pest or disorder of one crop and how to treat it.
class ProtectProblem {
  final String cropKey;

  /// The disease model's label ('Yellow Rust', 'Late_Blight') or a
  /// farmer-reported problem key.
  final String key;
  final LText name;

  /// fungal | bacterial | viral | pest | deficiency | soil_borne |
  /// seed_borne | abiotic | unknown
  final String kind;
  final List<String> products; // first choice first
  final int sprays, everyDays, recheckAfterDays;
  final List<LText> care, prevent;

  /// Listed when the farmer reports a problem by hand.
  final bool canReport;

  const ProtectProblem({
    required this.cropKey,
    required this.key,
    required this.name,
    required this.kind,
    this.products = const [],
    this.sprays = 0,
    this.everyDays = 0,
    this.recheckAfterDays = 7,
    this.care = const [],
    this.prevent = const [],
    this.canReport = true,
  });

  bool get hasSprays => sprays > 0 && products.isNotEmpty;

  factory ProtectProblem.fromJson(String cropKey, String key, Map<String, dynamic> j) => ProtectProblem(
    cropKey: cropKey,
    key: key,
    name: LText.fromJson(j['name']),
    kind: '${j['kind'] ?? 'unknown'}',
    products: [for (final p in (j['products'] as List? ?? const [])) '$p'],
    sprays: (j['sprays'] as num?)?.toInt() ?? 0,
    everyDays: (j['every_days'] as num?)?.toInt() ?? 0,
    recheckAfterDays: (j['recheck_after_days'] as num?)?.toInt() ?? 7,
    care: [for (final c in (j['care'] as List? ?? const [])) LText.fromJson(c)],
    prevent: [for (final c in (j['prevent'] as List? ?? const [])) LText.fromJson(c)],
    canReport: j['can_report'] != false,
  );
}

class SprayRules {
  final int dueWindowDays;
  final double rainMaxMm, windMaxKmh;

  /// A spray this many days late: scan again before spraying.
  final int rescanIfLateDays;
  const SprayRules({this.dueWindowDays = 2, this.rainMaxMm = 2, this.windMaxKmh = 20, this.rescanIfLateDays = 7});

  factory SprayRules.fromJson(Map<String, dynamic>? j) => j == null
      ? const SprayRules()
      : SprayRules(
          dueWindowDays: (j['due_window_days'] as num?)?.toInt() ?? 2,
          rainMaxMm: (j['rain_max_mm'] as num?)?.toDouble() ?? 2,
          windMaxKmh: (j['wind_max_kmh'] as num?)?.toDouble() ?? 20,
          rescanIfLateDays: (j['rescan_if_late_days'] as num?)?.toInt() ?? 7,
        );
}

class SoilRules {
  final int dueWindowDays, testEveryYears, testBeforeSowingDays;
  const SoilRules({this.dueWindowDays = 7, this.testEveryYears = 3, this.testBeforeSowingDays = 21});

  factory SoilRules.fromJson(Map<String, dynamic>? j) => j == null
      ? const SoilRules()
      : SoilRules(
          dueWindowDays: (j['due_window_days'] as num?)?.toInt() ?? 7,
          testEveryYears: (j['test_every_years'] as num?)?.toInt() ?? 3,
          testBeforeSowingDays: (j['test_before_sowing_days'] as num?)?.toInt() ?? 21,
        );
}

class ProtectionBook {
  final String version;
  final SprayRules spray;
  final int careWindowDays;
  final SoilRules soil;
  final List<LText> safety;
  final Map<String, ProtectProduct> products;
  final Map<String, Map<String, ProtectProblem>> crops;

  const ProtectionBook({
    this.version = '',
    this.spray = const SprayRules(),
    this.careWindowDays = 3,
    this.soil = const SoilRules(),
    this.safety = const [],
    this.products = const {},
    this.crops = const {},
  });

  factory ProtectionBook.fromJson(Map<String, dynamic> j) => ProtectionBook(
    version: '${j['version'] ?? ''}',
    spray: SprayRules.fromJson(j['spray_rules'] as Map<String, dynamic>?),
    careWindowDays: ((j['care_rules'] as Map?)?['due_window_days'] as num?)?.toInt() ?? 3,
    soil: SoilRules.fromJson(j['soil_rules'] as Map<String, dynamic>?),
    safety: [for (final s in (j['safety'] as List? ?? const [])) LText.fromJson(s)],
    products: {
      for (final e in ((j['products'] as Map<String, dynamic>?) ?? const {}).entries)
        e.key: ProtectProduct.fromJson(e.key, e.value as Map<String, dynamic>),
    },
    crops: {
      for (final c in ((j['crops'] as Map<String, dynamic>?) ?? const {}).entries)
        c.key: {
          for (final p in (c.value as Map<String, dynamic>).entries)
            p.key: ProtectProblem.fromJson(c.key, p.key, p.value as Map<String, dynamic>),
        },
    },
  );

  /// The problem a scan label or report names on [cropKey], or null.
  ProtectProblem? find(String cropKey, String? label) {
    if (label == null) return null;
    final n = problemKeyNorm(label);
    final list = crops[cropKey]?.values ?? const <ProtectProblem>[];
    for (final p in list) {
      if (problemKeyNorm(p.key) == n || problemKeyNorm(p.name.en) == n) return p;
    }
    return null;
  }

  List<ProtectProblem> problemsOf(String cropKey) => (crops[cropKey]?.values ?? const <ProtectProblem>[]).toList();

  List<ProtectProduct> productsOf(ProtectProblem p) => [
    for (final id in p.products) ?products[id],
  ];

  static ProtectionBook? _cached;
  static Future<ProtectionBook> load() async => _cached ??= ProtectionBook.fromJson(
    jsonDecode(await rootBundle.loadString(kCropProtectionAsset)) as Map<String, dynamic>,
  );
}
