// Module 4 (Multi-Modal Contextual Crop Disease Detection): unit, business-rule
// and integration tests that run without a phone (flutter test).
// Every test name starts with its ID from "Module 4 Test Cases and Results.docx"
// (FYP 2\Module 4 Testing\), so the run log maps one-to-one to the report tables.
//
// Run from the app folder:  flutter test test/module4
import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:zarailink_app/features/disease_detection/classifiers/apple_disease_classifier.dart';
import 'package:zarailink_app/features/disease_detection/classifiers/banana_disease_classifier.dart';
import 'package:zarailink_app/features/disease_detection/classifiers/chilli_disease_classifier.dart';
import 'package:zarailink_app/features/disease_detection/classifiers/cotton_disease_classifier.dart';
import 'package:zarailink_app/features/disease_detection/classifiers/maize_disease_classifier.dart';
import 'package:zarailink_app/features/disease_detection/classifiers/mango_disease_classifier.dart';
import 'package:zarailink_app/features/disease_detection/classifiers/potato_disease_classifier.dart';
import 'package:zarailink_app/features/disease_detection/classifiers/sugarcane_disease_classifier.dart';
import 'package:zarailink_app/features/disease_detection/classifiers/tomato_combined_classifier.dart';
import 'package:zarailink_app/features/disease_detection/classifiers/tomato_disease_classifier.dart';
import 'package:zarailink_app/features/disease_detection/classifiers/wheat_combined_classifier.dart';
import 'package:zarailink_app/features/disease_detection/classifiers/wheat_disease_classifier.dart';
import 'package:zarailink_app/features/disease_detection/context/context_texts.dart';
import 'package:zarailink_app/features/disease_detection/context/disease_context_service.dart';
import 'package:zarailink_app/features/disease_detection/context/disease_rules.dart';
import 'package:zarailink_app/features/disease_detection/context/weather_cache.dart';
import 'package:zarailink_app/features/disease_detection/context/weather_data.dart';
import 'package:zarailink_app/features/disease_detection/context/weather_features.dart';

DiseaseRules loadRules() =>
    DiseaseRules.parse(File('assets/disease_context/disease_weather_rules.json').readAsStringSync());

WeatherData fixture(String name) {
  final j = jsonDecode(File('test/fixtures/$name.json').readAsStringSync()) as Map<String, dynamic>;
  return WeatherData.fromOpenMeteo(j, lat: 31.5, lon: 74.3, fetchedAtUtc: DateTime.utc(2025, 1, 1));
}

/// [days] days of hourly weather starting at [startWall]; [hour] gives (temp, rh, rain, wind).
WeatherData synthetic(DateTime startWall, (double?, double, double, double) Function(DateTime t) hour,
    {int days = 17, DateTime? fetchedAtUtc}) {
  final times = List.generate(days * 24, (i) => startWall.add(Duration(hours: i)));
  final rows = times.map(hour).toList();
  return WeatherData(
    lat: 31.5,
    lon: 74.3,
    fetchedAtUtc: fetchedAtUtc ?? DateTime.utc(2000),
    utcOffsetSeconds: 5 * 3600,
    times: times,
    temp: rows.map((r) => r.$1).toList(),
    rh: rows.map((r) => r.$2).toList(),
    rain: rows.map((r) => r.$3).toList(),
    wind: rows.map((r) => r.$4).toList(),
  );
}

/// "Now" (UTC) = 14 days after the start of the data, 09:00 local (UTC+5).
DateTime nowFor(WeatherData d) =>
    d.times.first.add(const Duration(days: 14, hours: 9)).subtract(Duration(seconds: d.utcOffsetSeconds));

WeatherFeatures featuresOf(WeatherData d) => WeatherFeatures.compute(d, nowUtc: nowFor(d));

WeatherFeatures fixedFeatures(Map<String, double> values) => WeatherFeatures(
    values: values, past7d: const [], next24h: const [], nowWall: DateTime.utc(2026), usable: true, hasForecast: true);

DiseasePrediction pred(String key, {bool unsure = false, String? label, double conf = 0.9}) => DiseasePrediction(
      label: label ?? key,
      confidence: conf,
      topPredictions: [MapEntry(label ?? key, conf)],
      rawTop: [MapEntry(key, conf), const MapEntry('Healthy', 0.05)],
      isUnsure: unsure,
    );

final start = DateTime.utc(2026, 1, 1);

/// Number of classes in a .tflite model's first output ([1, N]), read straight
/// from the flatbuffer: TFLite itself can't load in host tests.
/// Model.subgraphs is field 2, SubGraph.tensors 0 and .outputs 2, Tensor.shape 0.
int _tfliteOutputClasses(String path) {
  final b = ByteData.sublistView(File(path).readAsBytesSync());
  int u32(int at) => b.getUint32(at, Endian.little);
  int? field(int table, int id) {
    final vtable = table - b.getInt32(table, Endian.little);
    if (4 + 2 * id >= b.getUint16(vtable, Endian.little)) return null;
    final off = b.getUint16(vtable + 4 + 2 * id, Endian.little);
    return off == 0 ? null : table + off;
  }
  int vector(int table, int id) => field(table, id)! + u32(field(table, id)!);
  int tableAt(int vec, int i) => vec + 4 + 4 * i + u32(vec + 4 + 4 * i);
  final graph = tableAt(vector(u32(0), 2), 0);
  final out = u32(vector(graph, 2) + 4); // first output tensor index
  final shape = vector(tableAt(vector(graph, 0), out), 0);
  return u32(shape + 4 + 4 * (u32(shape) - 1));
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  final rules = loadRules();

  // ------------------------------------------------------------------ UNIT
  group('UT-1 rawTop3()', () {
    test('UT-1.1 returns the 3 highest classes, highest first', () {
      final r = rawTop3(['A', 'B', 'C', 'D'], [0.1, 0.6, 0.25, 0.05]);
      expect(r.map((e) => e.key).toList(), ['B', 'C', 'A']);
      expect(r.first.value, 0.6);
    });
    test('UT-1.2 trims spaces and notes-padding from label names', () {
      final r = rawTop3(['Tan spot  ', ' Healthy'], [0.7, 0.3]);
      expect(r.map((e) => e.key).toList(), ['Tan spot', 'Healthy']);
    });
    test('UT-1.3 model with only 2 classes returns 2 entries (no crash)', () {
      expect(rawTop3(['Healthy', 'Rust'], [0.4, 0.6]).length, 2);
    });
  });

  group('UT-2 DiseasePrediction', () {
    test('UT-2.1 labelKey is the raw class name of the top prediction', () {
      expect(pred('Late_Blight', label: 'Late Blight').labelKey, 'Late_Blight');
    });
    test('UT-2.2 labelKey is null when the classifier gives no raw classes', () {
      expect(DiseasePrediction(label: 'X', confidence: 0.5, topPredictions: const []).labelKey, isNull);
    });
    test('UT-2.3 toString shows confidence as a percentage with 1 decimal', () {
      expect(pred('Rust', conf: 0.945).toString(), 'Rust (94.5% confidence)');
    });
    test('UT-2.4 isUnsure defaults to false', () {
      expect(DiseasePrediction(label: 'X', confidence: 0.5, topPredictions: const []).isUnsure, isFalse);
    });
  });

  group('UT-3 WeatherData', () {
    test('UT-3.1 parses a real Open-Meteo response (Lahore): all hourly lists equal length', () {
      final d = fixture('wx_lahore_forecast');
      expect(d.times, isNotEmpty);
      for (final l in [d.temp, d.rh, d.rain, d.wind]) {
        expect(l.length, d.times.length);
      }
      expect(d.utcOffsetSeconds, 18000); // Pakistan, UTC+5
    });
    test('UT-3.2 toJson -> fromJson round trip keeps every value (offline cache)', () {
      final d = fixture('wx_okara_2025_jan');
      final back = WeatherData.fromJson(jsonDecode(jsonEncode(d.toJson())) as Map<String, dynamic>);
      expect(back.times, d.times);
      expect(back.temp, d.temp);
      expect(back.rh, d.rh);
      expect(back.fetchedAtUtc, d.fetchedAtUtc);
    });
    test('UT-3.3 forecast URL asks for 14 past days + 3 forecast days, hourly', () {
      final u = WeatherData.forecastUri(31.52041, 74.35874).toString();
      expect(u, contains('latitude=31.52'));
      expect(u, contains('longitude=74.36'));
      expect(u, contains('past_days=14'));
      expect(u, contains('forecast_days=3'));
      expect(u, contains('temperature_2m,relative_humidity_2m,precipitation,wind_speed_10m'));
    });
    test('UT-3.4 ageHours: data fetched 5 h ago is 5.0 h old', () {
      final d = synthetic(start, (t) => (20.0, 50.0, 0.0, 5.0), fetchedAtUtc: DateTime.utc(2026, 3, 1, 7));
      expect(d.ageHours(DateTime.utc(2026, 3, 1, 12)), 5.0);
    });
  });

  group('UT-4 WeatherFeatures.compute()', () {
    test('UT-4.1 a full week of hourly data is usable (168 past hours)', () {
      final f = featuresOf(synthetic(start, (t) => (20.0, 60.0, 0.0, 5.0)));
      expect(f.usable, isTrue);
      expect(f.past7d.length, 168);
      expect(f['temp_mean_7d'], closeTo(20, 1e-9));
    });
    test('UT-4.2 boundary: 120 valid past hours (5 days) is still usable', () {
      final d = synthetic(start, (t) => (t.day >= 9 && t.day <= 10 ? null : 20.0, 60.0, 0.0, 5.0));
      final f = featuresOf(d);
      expect(f.past7d.length, 120);
      expect(f.usable, isTrue);
    });
    test('UT-4.3 boundary: fewer than 120 valid past hours is NOT usable', () {
      final d = synthetic(start, (t) => (t.day >= 9 && t.day <= 11 ? null : 20.0, 60.0, 0.0, 5.0));
      final f = featuresOf(d);
      expect(f.past7d.length, lessThan(120));
      expect(f.usable, isFalse);
    });
    test('UT-4.4 a feature that was not computed reads as NaN (never 0)', () {
      expect(featuresOf(synthetic(start, (t) => (20.0, 60.0, 0.0, 5.0)))['no_such_feature'].isNaN, isTrue);
    });
    test('UT-4.5 forecast needs >= 12 future hours', () {
      final f = WeatherFeatures.compute(synthetic(start, (t) => (20.0, 60.0, 0.0, 5.0), days: 14),
          nowUtc: start.add(const Duration(days: 13, hours: 14)).subtract(const Duration(hours: 5)));
      expect(f.next24h.length, lessThan(12));
      expect(f.hasForecast, isFalse);
    });
  });

  group('UT-5 WeatherCache.distanceKm()', () {
    test('UT-5.1 same point is 0 km', () {
      expect(WeatherCache.distanceKm(31.5, 74.3, 31.5, 74.3), 0);
    });
    test('UT-5.2 Lahore -> Karachi is about 1,033 km', () {
      expect(WeatherCache.distanceKm(31.5204, 74.3587, 24.8607, 67.0011), closeTo(1033, 5));
    });
    test('UT-5.3 moving 0.1 degree (11 km) stays under the 15 km refresh limit', () {
      final d = WeatherCache.distanceKm(31.5, 74.3, 31.6, 74.3);
      expect(d, closeTo(11.1, 0.1));
      expect(d < kMoveKm, isTrue);
    });
  });

  group('UT-6 DiseaseRules.evalCond()', () {
    final f = fixedFeatures({'temp_mean_7d': 25, 'rain_mm_7d': 1.5});
    test('UT-6.1 ">=" is true exactly at the limit', () {
      expect(DiseaseRules.evalCond({'f': 'temp_mean_7d', 'op': '>=', 'v': 25}, f), isTrue);
      expect(DiseaseRules.evalCond({'f': 'temp_mean_7d', 'op': '>', 'v': 25}, f), isFalse);
    });
    test('UT-6.2 "between" includes both ends', () {
      expect(DiseaseRules.evalCond({'f': 'temp_mean_7d', 'op': 'between', 'v': [25, 30]}, f), isTrue);
      expect(DiseaseRules.evalCond({'f': 'temp_mean_7d', 'op': 'between', 'v': [20, 25]}, f), isTrue);
      expect(DiseaseRules.evalCond({'f': 'temp_mean_7d', 'op': 'between', 'v': [26, 30]}, f), isFalse);
    });
    test('UT-6.3 "all" needs every part, "any" needs one part', () {
      final hot = {'f': 'temp_mean_7d', 'op': '>=', 'v': 25};
      final wet = {'f': 'rain_mm_7d', 'op': '>=', 'v': 2};
      expect(DiseaseRules.evalCond({'all': [hot, wet]}, f), isFalse);
      expect(DiseaseRules.evalCond({'any': [hot, wet]}, f), isTrue);
    });
    test('UT-6.4 a missing value never fires a rule', () {
      expect(DiseaseRules.evalCond({'f': 'rh90_hours_7d', 'op': '<', 'v': 6}, f), isFalse);
      expect(DiseaseRules.evalCond({'f': 'rh90_hours_7d', 'op': '>=', 'v': 6}, f), isFalse);
    });
    test('UT-6.5 an unknown operator is rejected with FormatException', () {
      expect(() => DiseaseRules.evalCond({'f': 'temp_mean_7d', 'op': '==', 'v': 25}, f), throwsFormatException);
    });
  });

  group('UT-7 LLM guard namesOtherDisease()', () {
    test('UT-7.1 text naming another disease is rejected (any letter case)', () {
      const t = ContextTexts(weather: 'Dry week.', fit: 'This could be EARLY BLIGHT too.');
      expect(DiseaseContextService.namesOtherDisease(t, ['Early blight']), isTrue);
    });
    test('UT-7.2 text naming only the diagnosed disease is accepted', () {
      const t = ContextTexts(weather: 'Dry week.', fit: 'The weather fits Late blight.');
      expect(DiseaseContextService.namesOtherDisease(t, ['Early blight']), isFalse);
    });
    test('UT-7.3 an empty forbidden name is ignored', () {
      const t = ContextTexts(weather: 'Dry week.');
      expect(DiseaseContextService.namesOtherDisease(t, ['']), isFalse);
    });
  });

  group('UT-8 ContextTexts.fromJson()', () {
    const tpl = ContextTexts(weather: 'W', fit: 'F', risk: null, spray: 'S');
    test('UT-8.1 no reply -> template kept', () {
      final t = ContextTexts.fromJson(null, tpl);
      expect([t.weather, t.fit, t.risk, t.spray], ['W', 'F', null, 'S']);
    });
    test('UT-8.2 blank field in the reply -> template line kept', () {
      final t = ContextTexts.fromJson({'weather_summary': '  ', 'fit_text': 'F2'}, tpl);
      expect(t.weather, 'W');
      expect(t.fit, 'F2');
    });
    test('UT-8.3 reply cannot add a line the template did not have', () {
      final t = ContextTexts.fromJson({'risk_text': 'invented'}, tpl);
      expect(t.risk, isNull);
    });
  });

  group('UT-9 model asset contract (labels / config shipped in the app)', () {
    const crops = ['apple', 'banana', 'chilli', 'cotton', 'maize', 'mango', 'potato', 'sugarcane', 'tomato'];
    for (final crop in crops) {
      test('UT-9 $crop: labels file = config classes, 300x300 input, threshold in (0,1)', () {
        final labels = File('assets/models/${crop}_labels.txt')
            .readAsLinesSync()
            .map((l) => l.trim())
            .where((l) => l.isNotEmpty)
            .toList();
        final cfg = jsonDecode(File('assets/models/${crop}_config.json').readAsStringSync()) as Map<String, dynamic>;
        expect(labels, (cfg['classes'] as List).cast<String>(), reason: 'order must match the model output');
        expect(labels.every((l) => !l.contains(' ')), isTrue, reason: 'labels file = names only');
        expect(cfg['img_size'], 300);
        final thr = (cfg['unsure_threshold'] as num).toDouble();
        expect(thr > 0 && thr < 1, isTrue);
        expect(File('assets/models/${crop}_model_quant.tflite').lengthSync(), greaterThan(100000));
      });
    }
    // A labels file that doesn't match its model makes loadModel() throw, and
    // the phone shows "could not load"; lines removed in the middle also shift
    // every later name onto the wrong class.
    final pairs = {
      for (final c in crops) 'assets/models/${c}_model_quant.tflite': 'assets/models/${c}_labels.txt',
      'assets/models/wheat_model.tflite': 'assets/models/labels_wheat.txt',
      'assets/models/alternates/wheat.tflite': 'assets/models/alternates/wheat_labels.txt',
      'assets/models/alternates/tomato.tflite': 'assets/models/alternates/tomato_labels.txt',
    };
    pairs.forEach((model, labels) {
      test('UT-9 ${model.split('/').last}: one label per model output', () {
        final lines = File(labels).readAsLinesSync().where((l) => l.trim().isNotEmpty).length;
        expect(lines, _tfliteOutputClasses(model), reason: '$labels must have one line per output, in model order');
      });
    });
    test('UT-9 wheat second model still knows Tan spot (the only class the app takes from it)', () {
      expect(File('assets/models/labels_wheat.txt').readAsLinesSync(), contains('Tan spot'));
    });
    test('UT-9 chilli: tiled scanning switched on with a weight in [0,1]', () {
      final cfg = jsonDecode(File('assets/models/chilli_config.json').readAsStringSync()) as Map<String, dynamic>;
      expect(cfg['tiles'], isTrue);
      expect((cfg['tile_mix'] as num).toDouble(), inInclusiveRange(0, 1));
    });
  });

  group('UT-10 result wording contract (the scan screen picks the badge from the label text)', () {
    final notSure = [
      kAppleNotSureLabel, kBananaNotSureLabel, kChilliNotSureLabel, kMaizeNotSureLabel,
      kMangoNotSureLabel, kPotatoNotSureLabel, kNotSureLabel, // kNotSureLabel = tomato combined
      kCottonNotSureLabel, kSugarcaneNotSureLabel, kTomatoNotSureLabel,
    ];
    final healthy = [kAppleHealthyLabel, kBananaHealthyLabel, kChilliHealthyLabel, kMangoHealthyLabel, kPotatoHealthyLabel,
      kCottonHealthyLabel, kSugarcaneHealthyLabel, kTomatoHealthyLabel, kWheatHealthyLabel];
    final possible = [...kChilliPossible.values, ...kPotatoPossible.values];
    test('UT-10.1 every "Not sure" label starts with "Not sure" and does not say healthy', () {
      for (final l in notSure) {
        expect(l.startsWith('Not sure'), isTrue, reason: l);
        expect(l.toLowerCase().contains('healthy'), isFalse, reason: l);
      }
    });
    test('UT-10.2 every Healthy label contains "Healthy" and a caution (never a bare certainty)', () {
      for (final l in healthy) {
        expect(l.toLowerCase().contains('healthy'), isTrue, reason: l);
        expect(l.trim().toLowerCase(), isNot('healthy'), reason: l);
        expect(RegExp(r'\(.+\)').hasMatch(l), isTrue, reason: 'caution in brackets: $l');
      }
    });
    test('UT-10.3 every weak-class label starts with "Possible" and asks for an expert', () {
      for (final l in possible) {
        expect(l.startsWith('Possible'), isTrue, reason: l);
        expect(l, contains('confirm with an expert'), reason: l);
        expect(l.toLowerCase().contains('healthy'), isFalse, reason: l);
      }
    });
    test('UT-10.4 override thresholds of the two-model crops are valid probabilities', () {
      expect(kTanSpotMinConf, inExclusiveRange(0, 1));
      expect(kMosaicMinConf, inExclusiveRange(0, 1));
    });
  });

  // ------------------------------------------------------- BUSINESS RULES
  group('BR-2 weather verdict decision table (DiseaseRules.verdict)', () {
    test('BR-2 R1 Healthy class -> no verdict', () {
      expect(rules.verdict('potato', 'Healthy', featuresOf(synthetic(start, (t) => (20.0, 60.0, 0.0, 5.0)))), isNull);
    });
    test('BR-2 R2 class not in the rules table -> no verdict', () {
      expect(rules.verdict('potato', 'Black_Scurf', featuresOf(synthetic(start, (t) => (20.0, 60.0, 0.0, 5.0)))), isNull);
    });
    test('BR-2 R3 class not linked to weather (banana Panama) -> "noLink"', () {
      final v = rules.verdict('banana', 'Panama', featuresOf(synthetic(start, (t) => (35.0, 25.0, 0.0, 8.0))))!;
      expect(v.fit, WeatherFit.noLink);
    });
    test('BR-2 R4 weather not usable (< 5 days) -> "neutral", never a guess', () {
      final f = featuresOf(synthetic(start, (t) => (t.day >= 8 && t.day <= 11 ? null : 11.0, 95.0, 0.0, 5.0)));
      expect(f.usable, isFalse);
      expect(rules.verdict('potato', 'Late_Blight', f)!.fit, WeatherFit.neutral);
    });
    test('BR-2 R5 cool humid nights (Hutton days >= 2, temp <= 25) -> potato Late blight "supports"', () {
      final f = featuresOf(synthetic(start, (t) {
        final night = t.hour < 8 || t.hour >= 22;
        return (night ? 11.0 : 16.0, night ? 95.0 : 75.0, 0.0, 5.0);
      }));
      expect(f['hutton_days_7d'], greaterThanOrEqualTo(2));
      expect(rules.verdict('potato', 'Late_Blight', f)!.fit, WeatherFit.supports);
    });
    test('BR-2 R6 hot dry week (temp > 28 or RH>=90 under 6 h) -> potato Late blight "against"', () {
      final f = featuresOf(synthetic(start, (t) => (35.0, 25.0, 0.0, 8.0)));
      expect(rules.verdict('potato', 'Late_Blight', f)!.fit, WeatherFit.against);
    });
    test('BR-2 R7 neither condition met -> "neutral"', () {
      // 22 °C, humid (RH 92%) only 01:00-02:59 each night: RH>=90 hours >= 6 but no Hutton day.
      final f = featuresOf(synthetic(start, (t) => (22.0, t.hour >= 1 && t.hour < 3 ? 92.0 : 60.0, 0.0, 5.0)));
      expect(f['rh90_hours_7d'], greaterThanOrEqualTo(6));
      expect(f['hutton_days_7d'], lessThan(2));
      expect(rules.verdict('potato', 'Late_Blight', f)!.fit, WeatherFit.neutral);
    });
  });

  group('BR-3 spray-time decision table (DiseaseRules.sprayAdvice)', () {
    test('BR-3 R1 no forecast -> "unknown"', () {
      final f = WeatherFeatures.compute(synthetic(start, (t) => (20.0, 60.0, 0.0, 5.0), days: 14),
          nowUtc: start.add(const Duration(days: 13, hours: 14)).subtract(const Duration(hours: 5)));
      expect(rules.sprayAdvice(f).status, SprayStatus.unknown);
    });
    test('BR-3 R2 rain within 6 h all day -> no window, blocker "rain"', () {
      final a = rules.sprayAdvice(featuresOf(synthetic(start, (t) => (20.0, 70.0, 1.0, 5.0))));
      expect(a.status, SprayStatus.noWindow);
      expect(a.blocker, 'rain');
    });
    test('BR-3 R3 wind above 20 km/h all day -> no window, blocker "wind"', () {
      final a = rules.sprayAdvice(featuresOf(synthetic(start, (t) => (22.0, 60.0, 0.0, 30.0))));
      expect(a.status, SprayStatus.noWindow);
      expect(a.blocker, 'wind');
    });
    test('BR-3 R4 above 30 °C all day -> no window, blocker "heat"', () {
      final a = rules.sprayAdvice(featuresOf(synthetic(start, (t) => (36.0, 30.0, 0.0, 5.0))));
      expect(a.status, SprayStatus.noWindow);
      expect(a.blocker, 'heat');
    });
    test('BR-3 R5 calm, dry, mild now (09:00) -> spray "now"', () {
      final a = rules.sprayAdvice(featuresOf(synthetic(start, (t) => (22.0, 60.0, 0.0, 6.0))));
      expect(a.status, SprayStatus.now);
    });
    test('BR-3 R6 hot until 14:00, then mild -> spray "later" at 14:00', () {
      final a = rules.sprayAdvice(featuresOf(synthetic(start, (t) => (t.hour < 14 ? 34.0 : 26.0, 40.0, 0.0, 6.0))));
      expect(a.status, SprayStatus.later);
      expect(a.bestHour!.hour, 14);
    });
  });

  group('BR-4 context card content decision table (DiseaseContextService)', () {
    final f = featuresOf(fixture('wx_lahore_forecast')).usable
        ? featuresOf(fixture('wx_lahore_forecast'))
        : featuresOf(synthetic(start, (t) => (20.0, 60.0, 0.0, 5.0)));
    final svc = DiseaseContextService.instance;
    test('BR-4 R1 named disease -> weather verdict + spray advice, no "keep watch" line', () {
      final c = svc.fromFeatures(rules, 'potato', pred('Late_Blight', label: 'Late Blight'), f);
      expect(c.verdict, isNotNull);
      expect(c.spray, isNotNull);
      expect(c.templates['en']!.fit, isNotNull);
      expect(c.templates['en']!.risk, isNull);
    });
    test('BR-4 R2 "Not sure" -> no verdict, no spray, only "keep watch" text', () {
      final c = svc.fromFeatures(rules, 'chilli', pred('Leaf_Curl', unsure: true, label: kChilliNotSureLabel), f);
      expect(c.verdict, isNull);
      expect(c.spray, isNull);
      expect(c.templates['en']!.risk, contains('not clear enough'));
    });
    test('BR-4 R3 Healthy -> no verdict, no spray, "keep watch" text', () {
      final c = svc.fromFeatures(rules, 'potato', pred('Healthy', label: kPotatoHealthyLabel), f);
      expect(c.healthy, isTrue);
      expect(c.verdict, isNull);
      expect(c.spray, isNull);
      expect(c.templates['ur']!.risk, isNotNull);
    });
    test('BR-4 R4 the context never changes the diagnosis', () {
      final p = pred('Late_Blight', label: 'Late Blight');
      final c = svc.fromFeatures(rules, 'potato', p, f);
      expect(identical(c.prediction, p), isTrue);
      expect(svc.requestBody(c, rules)['display_label'], 'Late Blight');
    });
  });

  group('BR-5 two-model crops (WheatCombinedClassifier / TomatoCombinedClassifier.combine)', () {
    test('BR-5.1 wheat: our model says Tan spot >= 0.60 -> Tan spot', () {
      for (final c in [0.60, 0.85]) {
        final r = WheatCombinedClassifier.combine(pred('Septoria'), pred('Tan spot', conf: c));
        expect(r.label, 'Tan spot');
        expect(r.confidence, c);
      }
    });
    test('BR-5.2 wheat: Tan spot < 0.60 (or another class) -> main model answer', () {
      final main = pred('Yellow Rust', conf: 0.8);
      expect(WheatCombinedClassifier.combine(main, pred('Tan spot', conf: 0.59)).label, 'Yellow Rust');
      expect(WheatCombinedClassifier.combine(main, pred('Septoria', conf: 0.95)).label, 'Yellow Rust');
      expect(WheatCombinedClassifier.combine(pred('Healthy'), pred('Tan spot', conf: 0.40)).label, kWheatHealthyLabel);
    });
    test('BR-5.3 tomato: second model says Mosaic >= 0.70 -> Tomato mosaic virus', () {
      for (final c in [0.70, 0.90]) {
        final r = TomatoCombinedClassifier.combine(pred('Septoria_leaf_spot'), pred('Tomato_mosaic_virus', conf: c));
        expect(r.label, 'Tomato mosaic virus');
        expect(r.isUnsure, isFalse);
      }
      expect(TomatoCombinedClassifier.combine(pred('Early_blight'), pred('Tomato_mosaic_virus', conf: 0.69)).label,
          'Early_blight');
    });
    test('BR-5.4 tomato: unreliable class on top -> "Not sure"', () {
      for (final k in ['Bacterial_spot', 'Septoria_leaf_spot', 'Spider_mites', 'Target_Spot']) {
        final r = TomatoCombinedClassifier.combine(pred(k), pred('Early_blight'));
        expect(r.label, kNotSureLabel, reason: k);
        expect(r.isUnsure, isTrue);
      }
    });
  });

  // ---------------------------------------------------------- INTEGRATION
  group('IT-1 classifier labels <-> weather rules table', () {
    test('IT-1.1 every class of every shipped model has a rule entry with an Urdu name', () {
      final labelFiles = {
        'potato': 'assets/models/potato_labels.txt',
        'maize': 'assets/models/maize_labels.txt',
        'apple': 'assets/models/apple_labels.txt',
        'banana': 'assets/models/banana_labels.txt',
        'mango': 'assets/models/mango_labels.txt',
        'chilli': 'assets/models/chilli_labels.txt',
        'cotton': 'assets/models/cotton_labels.txt',
        'sugarcane': 'assets/models/sugarcane_labels.txt',
        'tomato': 'assets/models/tomato_labels.txt',
        'wheat': 'assets/models/alternates/wheat_labels.txt',
      };
      var n = 0;
      labelFiles.forEach((crop, path) {
        for (final k in File(path).readAsLinesSync().map((l) => l.trim()).where((l) => l.isNotEmpty)) {
          final e = rules.entry(crop, k);
          expect(e, isNotNull, reason: '$crop/$k has no rule entry');
          expect(e!.nameUr, isNotEmpty, reason: '$crop/$k');
          n++;
        }
      });
      expect(n, greaterThan(70));
    });
  });

  group('IT-2 saved weather (SharedPreferences) -> context service', () {
    test('IT-2.1 fresh saved weather is used offline: context "ready" with a verdict', () async {
      // Weather saved 1 h ago covering the last 14 days + next 3 days around the real "now".
      final nowUtc = DateTime.now().toUtc();
      final startWall = DateTime.utc(nowUtc.year, nowUtc.month, nowUtc.day).subtract(const Duration(days: 14));
      final d = synthetic(startWall, (t) => (35.0, 25.0, 0.0, 8.0),
          fetchedAtUtc: nowUtc.subtract(const Duration(hours: 1)));
      SharedPreferences.setMockInitialValues({'disease_ctx_weather_v1': jsonEncode(d.toJson())});
      final c = await DiseaseContextService.instance
          .build(crop: 'potato', prediction: pred('Late_Blight', label: 'Late Blight'));
      expect(c.state, ContextState.ready);
      expect(c.verdict!.fit, WeatherFit.against);
      expect(c.ageHours, closeTo(1, 0.1));
    });
    test('IT-2.2 crop without a rules table -> "unsupported" (card hidden)', () async {
      SharedPreferences.setMockInitialValues({});
      final c = await DiseaseContextService.instance.build(crop: 'rice', prediction: pred('Blast'));
      expect(c.state, ContextState.unsupported);
    });
  });

  group('IT-3 context service -> backend LLM (backend not reachable)', () {
    test('IT-3.1 backend down -> standard (template) wording kept, no error', () async {
      final c = DiseaseContextService.instance.fromFeatures(
          rules, 'potato', pred('Late_Blight', label: 'Late Blight'), featuresOf(synthetic(start, (t) => (20.0, 60.0, 0.0, 5.0))));
      final out = await DiseaseContextService.instance.improveWithLlm(c);
      expect(out.textSource, 'template');
      expect(out.texts['en']!.weather, c.templates['en']!.weather);
    });
  });

  group('IT-4 app -> backend request contract', () {
    test('IT-4.1 writes the 3 request bodies the backend tests read', () {
      final f = featuresOf(fixture('wx_lahore_forecast'));
      final svc = DiseaseContextService.instance;
      final samples = {
        'disease': svc.requestBody(svc.fromFeatures(rules, 'potato', pred('Late_Blight', label: 'Late Blight'), f), rules),
        'unsure': svc.requestBody(
            svc.fromFeatures(rules, 'chilli', pred('Leaf_Curl', unsure: true, label: kChilliNotSureLabel), f), rules),
        'healthy': svc.requestBody(svc.fromFeatures(rules, 'wheat', pred('Healthy'), f), rules),
      };
      for (final s in samples.values) {
        expect(s.keys, containsAll(['crop', 'label_key', 'templates', 'forbidden_names', 'rules_version']));
      }
      // The diagnosed disease is never on the forbidden list sent to the LLM.
      expect((samples['disease']!['forbidden_names'] as Map)['en'], isNot(contains('Late blight')));
      Directory('build').createSync(recursive: true);
      File('build/module4_context_requests.json')
          .writeAsStringSync(const JsonEncoder.withIndent('  ').convert(samples));
    });
  });

}
