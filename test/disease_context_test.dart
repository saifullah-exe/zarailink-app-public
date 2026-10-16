// Tests for the weather context layer (lib/features/disease_detection/context).
// Uses real Open-Meteo responses saved in test/fixtures/ plus made-up weeks.
import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:zarailink_app/features/disease_detection/classifiers/wheat_disease_classifier.dart';
import 'package:zarailink_app/features/disease_detection/context/context_texts.dart';
import 'package:zarailink_app/features/disease_detection/context/disease_context_service.dart';
import 'package:zarailink_app/features/disease_detection/context/disease_rules.dart';
import 'package:zarailink_app/features/disease_detection/context/weather_data.dart';
import 'package:zarailink_app/features/disease_detection/context/weather_features.dart';

DiseaseRules loadRules() =>
    DiseaseRules.parse(File('assets/disease_context/disease_weather_rules.json').readAsStringSync());

WeatherData fixture(String name) {
  final j = jsonDecode(File('test/fixtures/$name.json').readAsStringSync()) as Map<String, dynamic>;
  return WeatherData.fromOpenMeteo(j, lat: 0, lon: 0, fetchedAtUtc: DateTime.utc(2000));
}

/// 17 days of made-up hourly weather; [hour] gives (temp, rh, rain, wind).
WeatherData synthetic(DateTime startWall, (double, double, double, double) Function(DateTime t) hour) {
  final times = List.generate(17 * 24, (i) => startWall.add(Duration(hours: i)));
  final rows = times.map(hour).toList();
  return WeatherData(
    lat: 31.5,
    lon: 74.3,
    fetchedAtUtc: DateTime.utc(2000),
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

DiseasePrediction pred(String key, {bool unsure = false, String? label}) => DiseasePrediction(
      label: label ?? key,
      confidence: 0.9,
      topPredictions: [MapEntry(key, 0.9)],
      rawTop: [MapEntry(key, 0.9), const MapEntry('Healthy', 0.05)],
      isUnsure: unsure,
    );

void main() {
  final rules = loadRules();

  test('every class of every app model has a rule entry, and every rule parses', () {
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
      'wheat': 'assets/models/alternates/wheat_labels.txt', // wheat's main model
    };
    final f = WeatherFeatures.compute(fixture('wx_lahore_forecast'),
        nowUtc: nowFor(fixture('wx_lahore_forecast')));
    labelFiles.forEach((crop, path) {
      final keys = File(path).readAsLinesSync().map((l) => l.trim()).where((l) => l.isNotEmpty);
      for (final k in keys) {
        final e = rules.entry(crop, k);
        expect(e, isNotNull, reason: '$crop/$k has no rule entry');
        expect(e!.nameUr, isNotEmpty);
        if (!e.isHealthy && !e.noLink) {
          expect(e.sources, isNotEmpty, reason: '$crop/$k has no source');
          expect(e.whySupports['en'], isNotNull, reason: '$crop/$k');
          expect(e.whySupports['ur'], isNotNull, reason: '$crop/$k');
          // Evaluating must not throw on real data.
          rules.verdict(crop, k, f);
        }
      }
    });
    // Tan spot (from our own wheat model's override) is in the wheat table.
    expect(rules.entry('wheat', 'Tan spot'), isNotNull);
  });

  test('features from a real Open-Meteo response (Lahore) are complete', () {
    final d = fixture('wx_lahore_forecast');
    final f = WeatherFeatures.compute(d, nowUtc: nowFor(d));
    expect(f.usable, isTrue);
    expect(f.hasForecast, isTrue);
    expect(f.past7d.length, 168);
    for (final k in [
      'temp_mean_7d', 'rh_mean_7d', 'rh90_hours_7d', 'rain_mm_7d', 'rain_days_7d',
      'tmin_daily_mean_7d', 'tmax_daily_mean_7d', 'hutton_days_7d', 'humid_days_7d',
      'next24_wind_max_kmh', 'hours_to_first_rain',
    ]) {
      expect(f[k].isFinite, isTrue, reason: k);
    }
    expect(jsonEncode(f.summary()), isNotEmpty);
  });

  test('cool, very humid week -> potato late blight SUPPORTS; hot dry week -> AGAINST', () {
    final start = DateTime.utc(2026, 1, 1);
    // Nights 11 °C at 95% RH for 10 h, days 16 °C at 75%.
    final cool = synthetic(start, (t) {
      final night = t.hour < 8 || t.hour >= 22;
      return (night ? 11.0 : 16.0, night ? 95.0 : 75.0, 0.0, 5.0);
    });
    final f1 = WeatherFeatures.compute(cool, nowUtc: nowFor(cool));
    expect(f1['hutton_days_7d'], greaterThanOrEqualTo(2));
    expect(rules.verdict('potato', 'Late_Blight', f1)!.fit, WeatherFit.supports);

    final hot = synthetic(start, (t) => (35.0, 25.0, 0.0, 8.0));
    final f2 = WeatherFeatures.compute(hot, nowUtc: nowFor(hot));
    expect(rules.verdict('potato', 'Late_Blight', f2)!.fit, WeatherFit.against);
    expect(rules.verdict('sugarcane', 'Mites', f2)!.fit, WeatherFit.supports);
    expect(rules.verdict('banana', 'Panama', f2)!.fit, WeatherFit.noLink);
    expect(rules.verdict('potato', 'Healthy', f2), isNull);
  });

  test('apple scab follows the Mills-type wet spell', () {
    final start = DateTime.utc(2026, 4, 1);
    // One 8-hour wet spell at 18 °C two days ago, dry otherwise.
    final d = synthetic(start, (t) {
      final wet = t.day == 13 && t.hour >= 2 && t.hour < 10;
      return (18.0, wet ? 96.0 : 60.0, 0.0, 5.0);
    });
    final f = WeatherFeatures.compute(d, nowUtc: nowFor(d));
    expect(f.longestWetSpell(16, 24), 8);
    expect(rules.verdict('apple', 'Scab', f)!.fit, WeatherFit.supports);
  });

  test('spray advice: rain soon blocks, a calm dry day gives a time', () {
    final start = DateTime.utc(2026, 3, 1);
    final rainy = synthetic(start, (t) => (20.0, 70.0, 1.0, 5.0));
    final a = rules.sprayAdvice(WeatherFeatures.compute(rainy, nowUtc: nowFor(rainy)));
    expect(a.status, SprayStatus.noWindow);
    expect(a.blocker, 'rain');

    final calm = synthetic(start, (t) => (22.0, 60.0, 0.0, 6.0));
    final b = rules.sprayAdvice(WeatherFeatures.compute(calm, nowUtc: nowFor(calm)));
    expect(b.status, anyOf(SprayStatus.now, SprayStatus.later));

    final windy = synthetic(start, (t) => (22.0, 60.0, 0.0, 30.0));
    final c = rules.sprayAdvice(WeatherFeatures.compute(windy, nowUtc: nowFor(windy)));
    expect(c.blocker, 'wind');
  });

  test('context: disease gets a verdict + spray; Not sure and Healthy get no verdict', () {
    final d = fixture('wx_lahore_forecast');
    final f = WeatherFeatures.compute(d, nowUtc: nowFor(d));
    final svc = DiseaseContextService.instance;

    final sick = svc.fromFeatures(rules, 'potato', pred('Late_Blight', label: 'Late Blight'), f);
    expect(sick.verdict, isNotNull);
    expect(sick.spray, isNotNull);
    expect(sick.templates['en']!.fit, isNotNull);
    expect(sick.templates['ur']!.fit, isNotNull);
    expect(sick.templates['en']!.risk, isNull);
    // The request body is valid JSON and never lists the diagnosis as forbidden.
    final body = svc.requestBody(sick, rules);
    final enc = jsonEncode(body);
    expect(enc, contains('"label_key":"Late_Blight"'));
    expect((body['forbidden_names'] as Map)['en'], isNot(contains('Late blight')));
    expect((body['forbidden_names'] as Map)['en'], contains('Early blight'));

    final unsure = svc.fromFeatures(
        rules, 'potato', pred('Late_Blight', unsure: true, label: 'Not sure - confirm with an expert'), f);
    expect(unsure.verdict, isNull);
    expect(unsure.spray, isNull);
    expect(unsure.templates['en']!.risk, contains('not clear enough'));
    expect(unsure.templates['en']!.fit, isNull);

    final healthy = svc.fromFeatures(rules, 'potato', pred('Healthy'), f);
    expect(healthy.verdict, isNull);
    expect(healthy.healthy, isTrue);
    expect(healthy.templates['ur']!.risk, isNotNull);
  });

  test('writes sample request bodies for the backend contract test', () {
    final d = fixture('wx_lahore_forecast');
    final f = WeatherFeatures.compute(d, nowUtc: nowFor(d));
    final svc = DiseaseContextService.instance;
    final samples = {
      'disease': svc.requestBody(
          svc.fromFeatures(rules, 'potato', pred('Late_Blight', label: 'Late Blight'), f), rules),
      'unsure': svc.requestBody(
          svc.fromFeatures(rules, 'chilli',
              pred('Leaf_Curl', unsure: true, label: 'Not sure - confirm with an expert'), f),
          rules),
      'healthy': svc.requestBody(svc.fromFeatures(rules, 'wheat', pred('Healthy'), f), rules),
    };
    Directory('build').createSync(recursive: true);
    File('build/sample_context_requests.json')
        .writeAsStringSync(const JsonEncoder.withIndent('  ').convert(samples));
  });

  test('LLM guard rejects text that names another disease', () {
    const ok = ContextTexts(weather: 'Last 7 days: dry.', fit: 'The weather fits Late blight.');
    const bad = ContextTexts(weather: 'Last 7 days: dry.', fit: 'This may also be Early blight.');
    expect(DiseaseContextService.namesOtherDisease(ok, ['Early blight']), isFalse);
    expect(DiseaseContextService.namesOtherDisease(bad, ['Early blight']), isTrue);
  });

  test('historical check (Okara, potato): print late-blight verdicts for Jan vs May 2025', () {
    for (final name in ['wx_okara_2025_jan', 'wx_okara_2025_may']) {
      final d = fixture(name);
      final f = WeatherFeatures.compute(d, nowUtc: nowFor(d));
      final lb = rules.verdict('potato', 'Late_Blight', f)!;
      final eb = rules.verdict('potato', 'Early_Blight', f)!;
      // ignore: avoid_print
      print('$name: temp ${f['temp_mean_7d'].toStringAsFixed(1)} °C, '
          'RH>=90 ${f['rh90_hours_7d']} h, Hutton days ${f['hutton_days_7d']}, '
          'rain ${f['rain_mm_7d'].toStringAsFixed(1)} mm -> '
          'Late_Blight ${fitCode(lb.fit)}, Early_Blight ${fitCode(eb.fit)}');
      if (name.endsWith('may')) {
        expect(lb.fit, isNot(WeatherFit.supports), reason: 'May in Okara is hot and dry');
      }
    }
  });
}
