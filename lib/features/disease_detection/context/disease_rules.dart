// ============================================================================
// disease_rules.dart
// Loads assets/disease_context/disease_weather_rules.json and decides, for a
// diagnosis, whether last week's weather SUPPORTS it, is NEUTRAL, is AGAINST
// it, or does not matter (NO_LINK). Also finds a good time to spray.
//
// Hard rules (also in the backend spec):
//  * this never changes the diagnosis and never turns anything into Healthy;
//  * "Not sure" results get no verdict;
//  * weather checks are code, not the LLM.
//
// Condition format in the JSON (nestable):
//   {"f": "<feature>", "op": ">=|<=|>|<|between", "v": number | [lo, hi]}
//   {"wet_hours": [lo, hi], "op": ..., "v": n}  wet hours at lo..hi °C (7 d)
//   {"wet_spell": [lo, hi], "op": ..., "v": n}  longest wet run at lo..hi °C
//   {"all": [ ... ]}, {"any": [ ... ]}
// ============================================================================

import 'dart:convert';

import 'package:flutter/services.dart' show rootBundle;

import 'weather_features.dart';

const String kRulesAsset = 'assets/disease_context/disease_weather_rules.json';

enum WeatherFit { supports, neutral, against, noLink }

String fitCode(WeatherFit f) => switch (f) {
      WeatherFit.supports => 'supports',
      WeatherFit.neutral => 'neutral',
      WeatherFit.against => 'against',
      WeatherFit.noLink => 'no_link',
    };

class RuleEntry {
  final String key; // class name from the labels file
  final String kind; // disease | pest | virus | other | healthy
  final String nameEn, nameUr;
  final bool noLink;
  final Map<String, dynamic>? supports, against;
  final Map<String, String> whySupports, whyAgainst;
  final List<String> sources;

  RuleEntry({
    required this.key,
    required this.kind,
    required this.nameEn,
    required this.nameUr,
    required this.noLink,
    this.supports,
    this.against,
    this.whySupports = const {},
    this.whyAgainst = const {},
    this.sources = const [],
  });

  bool get isHealthy => kind == 'healthy';
  String name(String lang) => lang == 'ur' ? nameUr : nameEn;
}

class Verdict {
  final RuleEntry entry;
  final WeatherFit fit;
  const Verdict(this.entry, this.fit);

  String? why(String lang) => switch (fit) {
        WeatherFit.supports => entry.whySupports[lang],
        WeatherFit.against => entry.whyAgainst[lang],
        _ => null,
      };
}

enum SprayStatus { now, later, noWindow, unknown }

class SprayAdvice {
  final SprayStatus status;
  final DateTime? bestHour; // wall clock
  final String? blocker; // rain | wind | heat (main reason when no window)
  final double? hoursToRain;
  const SprayAdvice(this.status, {this.bestHour, this.blocker, this.hoursToRain});
}

class SpraySettings {
  final double rainFreeHours, windMaxKmh, tempMaxC;
  final int dayStart, dayEnd;
  const SpraySettings({
    this.rainFreeHours = 6,
    this.windMaxKmh = 20,
    this.tempMaxC = 30,
    this.dayStart = 6,
    this.dayEnd = 18,
  });
}

class DiseaseRules {
  final String version;
  final Map<String, Map<String, RuleEntry>> crops;
  final SpraySettings spray;
  DiseaseRules(this.version, this.crops, this.spray);

  static DiseaseRules? _cached;

  static Future<DiseaseRules> load() async =>
      _cached ??= parse(await rootBundle.loadString(kRulesAsset));

  static DiseaseRules parse(String text) {
    final j = jsonDecode(text) as Map<String, dynamic>;
    final rawCrops = j['crops'] as Map<String, dynamic>;

    Map<String, dynamic> resolve(Map<String, dynamic> e) {
      final ref = e['same_as'] as String?;
      if (ref == null) return e;
      final parts = ref.split('/');
      final target = (rawCrops[parts[0]] as Map<String, dynamic>)[parts[1]]
          as Map<String, dynamic>;
      return {...resolve(target), ...e}..remove('same_as');
    }

    Map<String, String> strMap(dynamic m) =>
        m == null ? const {} : (m as Map).map((k, v) => MapEntry('$k', '$v'));

    final crops = <String, Map<String, RuleEntry>>{};
    rawCrops.forEach((crop, classes) {
      final out = <String, RuleEntry>{};
      (classes as Map<String, dynamic>).forEach((key, raw) {
        final e = resolve(raw as Map<String, dynamic>);
        final name = strMap(e['name']);
        out[key] = RuleEntry(
          key: key,
          kind: (e['kind'] ?? 'disease') as String,
          nameEn: name['en'] ?? key.replaceAll('_', ' '),
          nameUr: name['ur'] ?? name['en'] ?? key,
          noLink: e['fit'] == 'no_link' || (e['supports'] == null && e['against'] == null),
          supports: e['supports'] as Map<String, dynamic>?,
          against: e['against'] as Map<String, dynamic>?,
          whySupports: strMap(e['why_supports']),
          whyAgainst: strMap(e['why_against']),
          sources: ((e['source'] as List?) ?? const []).map((s) => '$s').toList(),
        );
      });
      crops[crop] = out;
    });

    final s = (j['spray'] as Map<String, dynamic>?) ?? const {};
    double d(String k, double def) => (s[k] as num?)?.toDouble() ?? def;
    return DiseaseRules(
      (j['version'] ?? '') as String,
      crops,
      SpraySettings(
        rainFreeHours: d('rain_free_hours', 6),
        windMaxKmh: d('wind_max_kmh', 20),
        tempMaxC: d('temp_max_c', 30),
        dayStart: (s['day_start_hour'] as num?)?.toInt() ?? 6,
        dayEnd: (s['day_end_hour'] as num?)?.toInt() ?? 18,
      ),
    );
  }

  RuleEntry? entry(String crop, String key) => crops[crop]?[key.trim()];

  /// Verdict for one class. Healthy and unknown classes return null.
  Verdict? verdict(String crop, String key, WeatherFeatures f) {
    final e = entry(crop, key);
    if (e == null || e.isHealthy) return null;
    if (e.noLink || !f.usable) return Verdict(e, e.noLink ? WeatherFit.noLink : WeatherFit.neutral);
    if (e.supports != null && evalCond(e.supports!, f)) {
      return Verdict(e, WeatherFit.supports);
    }
    if (e.against != null && evalCond(e.against!, f)) {
      return Verdict(e, WeatherFit.against);
    }
    return Verdict(e, WeatherFit.neutral);
  }

  /// Problems of this crop that last week's weather favours (for the
  /// "watch out" line on Healthy / Not sure results). Never a diagnosis.
  List<RuleEntry> riskWatch(String crop, WeatherFeatures f) {
    if (!f.usable) return const [];
    final out = <RuleEntry>[];
    for (final e in (crops[crop] ?? const <String, RuleEntry>{}).values) {
      if (e.isHealthy || e.noLink || e.supports == null) continue;
      if (evalCond(e.supports!, f)) out.add(e);
    }
    return out;
  }

  static bool evalCond(Map<String, dynamic> c, WeatherFeatures f) {
    if (c.containsKey('all')) {
      return (c['all'] as List).every((x) => evalCond(x as Map<String, dynamic>, f));
    }
    if (c.containsKey('any')) {
      return (c['any'] as List).any((x) => evalCond(x as Map<String, dynamic>, f));
    }
    double value;
    if (c.containsKey('f')) {
      value = f[c['f'] as String];
    } else if (c.containsKey('wet_hours')) {
      final r = (c['wet_hours'] as List).map((x) => (x as num).toDouble()).toList();
      value = f.wetHoursInRange(r[0], r[1]).toDouble();
    } else if (c.containsKey('wet_spell')) {
      final r = (c['wet_spell'] as List).map((x) => (x as num).toDouble()).toList();
      value = f.longestWetSpell(r[0], r[1]).toDouble();
    } else {
      throw FormatException('Unknown condition: $c');
    }
    if (value.isNaN) return false; // missing data never fires a rule
    final op = c['op'] as String;
    final v = c['v'];
    switch (op) {
      case '>=':
        return value >= (v as num);
      case '<=':
        return value <= (v as num);
      case '>':
        return value > (v as num);
      case '<':
        return value < (v as num);
      case 'between':
        final r = (v as List).map((x) => (x as num).toDouble()).toList();
        return value >= r[0] && value <= r[1];
    }
    throw FormatException('Unknown op: $op');
  }

  /// First daylight hour in the next 24 h with low wind, no heat and no rain
  /// for the following [SpraySettings.rainFreeHours] hours.
  SprayAdvice sprayAdvice(WeatherFeatures f) {
    if (!f.hasForecast) return const SprayAdvice(SprayStatus.unknown);
    final rows = f.next24h;
    final s = spray;
    var rainBlocks = 0, windBlocks = 0, heatBlocks = 0;
    for (var i = 0; i < rows.length; i++) {
      final r = rows[i];
      if (r.time.hour < s.dayStart || r.time.hour >= s.dayEnd) continue;
      final rainSoon = rows
          .skip(i)
          .takeWhile((x) => x.time.difference(r.time).inHours < s.rainFreeHours)
          .any((x) => x.rain >= 0.2);
      final windy = r.wind > s.windMaxKmh;
      final hot = r.temp > s.tempMaxC;
      if (rainSoon) rainBlocks++;
      if (windy) windBlocks++;
      if (hot) heatBlocks++;
      if (!rainSoon && !windy && !hot) {
        final soon = r.time.difference(f.nowWall).inMinutes <= 90;
        return SprayAdvice(soon ? SprayStatus.now : SprayStatus.later, bestHour: r.time);
      }
    }
    final h = f['hours_to_first_rain'];
    final blocker = rainBlocks >= windBlocks && rainBlocks >= heatBlocks
        ? 'rain'
        : (windBlocks >= heatBlocks ? 'wind' : 'heat');
    return SprayAdvice(SprayStatus.noWindow,
        blocker: blocker, hoursToRain: h.isNaN || h >= 99 ? null : h);
  }
}
