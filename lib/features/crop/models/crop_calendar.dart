import 'dart:convert';

import 'package:flutter/services.dart' show rootBundle;

/// assets/crop_advisory/crop_calendar.json, parsed. The same file feeds the
/// ZaraiDost knowledge base and the backend jobs, so the phone, the chatbot
/// and the push alerts never disagree about a crop's schedule.
const String kCropCalendarAsset = 'assets/crop_advisory/crop_calendar.json';

/// English / Urdu text pair from the calendar.
class LText {
  final String en, ur;
  const LText(this.en, this.ur);

  factory LText.fromJson(Object? j) {
    if (j is Map) return LText('${j['en'] ?? ''}', '${j['ur'] ?? j['en'] ?? ''}');
    return LText('${j ?? ''}', '${j ?? ''}');
  }

  String of(String lang) => lang == 'ur' && ur.isNotEmpty ? ur : en;
  Map<String, String> toJson() => {'en': en, 'ur': ur};
}

/// A month-day in the calendar ("11-20").
class MonthDay {
  final int month, day;
  const MonthDay(this.month, this.day);

  factory MonthDay.parse(String s) {
    final p = s.split('-');
    return MonthDay(int.parse(p[0]), int.parse(p[1]));
  }

  DateTime inYear(int year) => DateTime(year, month, day);
  @override
  String toString() => '${month.toString().padLeft(2, '0')}-${day.toString().padLeft(2, '0')}';
}

/// One sowing (or transplanting) window for a province.
class SowingWindow {
  final String season;
  final MonthDay start, bestEnd, end;
  const SowingWindow(this.season, this.start, this.bestEnd, this.end);

  factory SowingWindow.fromJson(Map<String, dynamic> j) => SowingWindow(
    '${j['season'] ?? ''}',
    MonthDay.parse(j['start'] as String),
    MonthDay.parse((j['best_end'] ?? j['end']) as String),
    MonthDay.parse(j['end'] as String),
  );

  /// The window that starts in [year]. Windows that wrap over the new year
  /// (Dec 15 - Jan 31) end in the next year.
  ({DateTime start, DateTime bestEnd, DateTime end}) inYear(int year) {
    final s = start.inYear(year);
    var e = end.inYear(year);
    var b = bestEnd.inYear(year);
    if (e.isBefore(s)) e = end.inYear(year + 1);
    if (b.isBefore(s)) b = bestEnd.inYear(year + 1);
    return (start: s, bestEnd: b, end: e);
  }

  /// The first occurrence of this window that ends on or after [from].
  ({DateTime start, DateTime bestEnd, DateTime end}) occurrence(DateTime from) {
    final day = DateTime(from.year, from.month, from.day);
    for (final y in [day.year - 1, day.year, day.year + 1]) {
      final o = inYear(y);
      if (!o.end.isBefore(day)) return o;
    }
    return inYear(day.year + 1);
  }
}

class StageSpec {
  /// Generic code stored as `growth_stage` (SDS Crop schema enum):
  /// sowing | germination | tillering | heading | maturity | harvest.
  final String code;
  final int from, to;
  final LText name, tip;
  const StageSpec(this.code, this.from, this.to, this.name, this.tip);

  factory StageSpec.fromJson(Map<String, dynamic> j) => StageSpec(
    j['code'] as String,
    (j['from'] as num).toInt(),
    (j['to'] as num).toInt(),
    LText.fromJson(j['name']),
    LText.fromJson(j['tip']),
  );
}

/// A scheduled irrigation or fertiliser step, `day` days after day 0.
class StepSpec {
  final String id;
  final int day;
  final bool critical;
  final LText name;
  final LText? detail;
  const StepSpec(this.id, this.day, this.name, {this.critical = false, this.detail});

  factory StepSpec.fromJson(Map<String, dynamic> j) => StepSpec(
    j['id'] as String,
    (j['day'] as num).toInt(),
    LText.fromJson(j['name']),
    critical: j['critical'] == true,
    detail: j['detail'] == null ? null : LText.fromJson(j['detail']),
  );
}

class CropSpec {
  /// Calendar key, e.g. 'wheat'.
  final String key;

  /// The crop name the rest of the app and the API use ('Wheat').
  final String appCrop;
  final LText name;
  final String season;

  /// What day 0 is: sowing | transplanting | nursery.
  final String day0;
  final int durationMin, durationMax;
  final double germMinC, germMaxC;
  final Map<String, List<SowingWindow>> sowing;
  final LText? lateNote;
  final List<StageSpec> stages;
  final List<StepSpec> irrigations, nutrients;
  final Map<String, List<LText>> watch;

  const CropSpec({
    required this.key,
    required this.appCrop,
    required this.name,
    required this.season,
    required this.day0,
    required this.durationMin,
    required this.durationMax,
    required this.germMinC,
    required this.germMaxC,
    required this.sowing,
    required this.stages,
    required this.irrigations,
    required this.nutrients,
    this.lateNote,
    this.watch = const {},
  });

  factory CropSpec.fromJson(String key, Map<String, dynamic> j) {
    final dur = (j['duration_days'] as List).map((v) => (v as num).toInt()).toList();
    final germ = ((j['germination_temp_c'] as List?) ?? const [10, 30]).map((v) => (v as num).toDouble()).toList();
    return CropSpec(
      key: key,
      appCrop: j['app_crop'] as String,
      name: LText.fromJson(j['name']),
      season: '${j['season'] ?? ''}',
      day0: '${j['day0'] ?? 'sowing'}',
      durationMin: dur.first,
      durationMax: dur.last,
      germMinC: germ.first,
      germMaxC: germ.last,
      sowing: {
        for (final e in (j['sowing'] as Map<String, dynamic>).entries)
          e.key: [for (final w in e.value as List) SowingWindow.fromJson(w as Map<String, dynamic>)],
      },
      lateNote: j['late_note'] == null ? null : LText.fromJson(j['late_note']),
      stages: [for (final s in j['stages'] as List) StageSpec.fromJson(s as Map<String, dynamic>)],
      irrigations: [
        for (final s in (j['irrigations'] as List? ?? const [])) StepSpec.fromJson(s as Map<String, dynamic>),
      ],
      nutrients: [for (final s in (j['nutrients'] as List? ?? const [])) StepSpec.fromJson(s as Map<String, dynamic>)],
      watch: {
        for (final e in ((j['watch'] as Map<String, dynamic>?) ?? const {}).entries)
          e.key: [for (final w in e.value as List) LText.fromJson(w)],
      },
    );
  }

  /// Windows for [province]; Punjab's when the province has none of its own
  /// (Balochistan, unknown).
  List<SowingWindow> windowsFor(String? province) => sowing[province] ?? sowing['Punjab'] ?? sowing.values.first;

  StageSpec stageByCode(String code) => stages.firstWhere((s) => s.code == code, orElse: () => stages.first);
}

class AlertLevels {
  final double amber, red;
  const AlertLevels(this.amber, this.red);
  factory AlertLevels.fromJson(Object? j, double amber, double red) {
    if (j is! Map) return AlertLevels(amber, red);
    return AlertLevels((j['amber'] as num?)?.toDouble() ?? amber, (j['red'] as num?)?.toDouble() ?? red);
  }
}

class WeatherAlertRules {
  final int windowHours;
  final AlertLevels rain24hMm, frostC, heatC, windKmh;
  final int drySpellDays;
  final double drySpellRainMax, drySpellTmaxMin;
  const WeatherAlertRules({
    this.windowHours = 48,
    this.rain24hMm = const AlertLevels(20, 50),
    this.frostC = const AlertLevels(4, 0),
    this.heatC = const AlertLevels(40, 45),
    this.windKmh = const AlertLevels(60, 80),
    this.drySpellDays = 14,
    this.drySpellRainMax = 2,
    this.drySpellTmaxMin = 35,
  });

  factory WeatherAlertRules.fromJson(Map<String, dynamic>? j) {
    if (j == null) return const WeatherAlertRules();
    final dry = (j['dry_spell'] as Map<String, dynamic>?) ?? const {};
    return WeatherAlertRules(
      windowHours: (j['window_hours'] as num?)?.toInt() ?? 48,
      rain24hMm: AlertLevels.fromJson(j['rain_24h_mm'], 20, 50),
      frostC: AlertLevels.fromJson(j['frost_c'], 4, 0),
      heatC: AlertLevels.fromJson(j['heat_c'], 40, 45),
      windKmh: AlertLevels.fromJson(j['wind_kmh'], 60, 80),
      drySpellDays: (dry['days'] as num?)?.toInt() ?? 14,
      drySpellRainMax: (dry['rain_mm_max'] as num?)?.toDouble() ?? 2,
      drySpellTmaxMin: (dry['tmax_mean_min_c'] as num?)?.toDouble() ?? 35,
    );
  }
}

class IrrigationRules {
  final double skipIfRainNext24Mm, skipIfRainLast48Mm;
  final int dueWindowDays, missedAfterDays;
  const IrrigationRules({
    this.skipIfRainNext24Mm = 5,
    this.skipIfRainLast48Mm = 20,
    this.dueWindowDays = 3,
    this.missedAfterDays = 10,
  });

  factory IrrigationRules.fromJson(Map<String, dynamic>? j) => j == null
      ? const IrrigationRules()
      : IrrigationRules(
          skipIfRainNext24Mm: (j['skip_if_rain_next24_mm'] as num?)?.toDouble() ?? 5,
          skipIfRainLast48Mm: (j['skip_if_rain_last48_mm'] as num?)?.toDouble() ?? 20,
          dueWindowDays: (j['due_window_days'] as num?)?.toInt() ?? 3,
          missedAfterDays: (j['missed_after_days'] as num?)?.toInt() ?? 10,
        );
}

/// When top-dressed fertiliser is held back for rain: heavy rain within a
/// day washes it away, and a waterlogged field cannot take it.
class FertilizerRules {
  final double skipIfRainNext24Mm, skipIfRainLast48Mm;
  final int dueWindowDays;

  /// How long after its date the last dose of the season is still worth
  /// giving (steps before it fold into the next dose instead).
  final int lastDoseUsefulDays;
  const FertilizerRules({
    this.skipIfRainNext24Mm = 15,
    this.skipIfRainLast48Mm = 30,
    this.dueWindowDays = 3,
    this.lastDoseUsefulDays = 20,
  });

  factory FertilizerRules.fromJson(Map<String, dynamic>? j) => j == null
      ? const FertilizerRules()
      : FertilizerRules(
          skipIfRainNext24Mm: (j['skip_if_rain_next24_mm'] as num?)?.toDouble() ?? 15,
          skipIfRainLast48Mm: (j['skip_if_rain_last48_mm'] as num?)?.toDouble() ?? 30,
          dueWindowDays: (j['due_window_days'] as num?)?.toInt() ?? 3,
          lastDoseUsefulDays: (j['last_dose_useful_days'] as num?)?.toInt() ?? 20,
        );
}

/// The farmer moving a step to a new date ("can't do it now").
class RescheduleRules {
  final int maxDaysAhead;
  final List<String> reasons;
  const RescheduleRules({
    this.maxDaysAhead = 14,
    this.reasons = const ['rain', 'flood', 'no_canal_water', 'not_available', 'no_money', 'away', 'other'],
  });

  factory RescheduleRules.fromJson(Map<String, dynamic>? j) => j == null
      ? const RescheduleRules()
      : RescheduleRules(
          maxDaysAhead: (j['max_days_ahead'] as num?)?.toInt() ?? 14,
          reasons: [for (final r in (j['reasons'] as List? ?? const [])) '$r'],
        );
}

class CropCalendar {
  final String version;
  final WeatherAlertRules alerts;
  final IrrigationRules irrigation;
  final FertilizerRules fertilizer;
  final RescheduleRules reschedule;
  final int staleAfterDays;
  final Map<String, CropSpec> crops;

  const CropCalendar({
    required this.version,
    required this.alerts,
    required this.irrigation,
    this.fertilizer = const FertilizerRules(),
    this.reschedule = const RescheduleRules(),
    required this.staleAfterDays,
    required this.crops,
  });

  factory CropCalendar.fromJson(Map<String, dynamic> j) => CropCalendar(
    version: '${j['version'] ?? ''}',
    alerts: WeatherAlertRules.fromJson(j['weather_alerts'] as Map<String, dynamic>?),
    irrigation: IrrigationRules.fromJson(j['irrigation_rules'] as Map<String, dynamic>?),
    fertilizer: FertilizerRules.fromJson(j['fertilizer_rules'] as Map<String, dynamic>?),
    reschedule: RescheduleRules.fromJson(j['reschedule'] as Map<String, dynamic>?),
    staleAfterDays: (j['stale_after_days'] as num?)?.toInt() ?? 7,
    crops: {
      for (final e in (j['crops'] as Map<String, dynamic>).entries)
        e.key: CropSpec.fromJson(e.key, e.value as Map<String, dynamic>),
    },
  );

  static CropCalendar? _cached;
  static Future<CropCalendar> load() async => _cached ??= CropCalendar.fromJson(
    jsonDecode(await rootBundle.loadString(kCropCalendarAsset)) as Map<String, dynamic>,
  );

  /// Spec for an app crop name ('Wheat', 'corn', 'Canola'), or null when the
  /// calendar has no schedule for it (fruit orchards, minor vegetables).
  CropSpec? specFor(String appCrop) {
    final k = appCrop.trim().toLowerCase();
    final alias = const {'corn': 'maize', 'canola': 'mustard', 'chickpea': 'gram', 'paddy': 'rice'}[k] ?? k;
    return crops[alias] ?? crops.values.where((c) => c.appCrop.toLowerCase() == alias).firstOrNull;
  }

  /// App crop names with a calendar, in file order.
  List<String> get appCrops => [for (final c in crops.values) c.appCrop];
}
