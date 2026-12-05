import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:zarailink_app/features/crop/engine/crop_engine.dart';
import 'package:zarailink_app/features/crop/models/crop_calendar.dart';
import 'package:zarailink_app/features/crop/models/crop_models.dart';

// SDS Module 3: FR3.1 planting advice, FR3.2 adaptive irrigation, FR3.4
// dashboard stage, FR3.5 / Table 2.3 alerts, and the calendar data itself.

late CropCalendar cal;

Crop crop(String type, DateTime sown, {String id = 'crop-0001-test'}) =>
    Crop(id: id, cropType: type, sowingDate: sown, createdAt: sown, updatedAt: sown);

WeatherOutlook wx({
  DateTime? now,
  double rainNext24 = 0,
  double rainLast48 = 0,
  double maxRain24 = 0,
  double? tMin = 12,
  double? tMax = 24,
  double? wind = 10,
  double rainLast14 = 10,
  double? tMaxMean14 = 25,
  List<DayWeather> days = const [],
}) => WeatherOutlook(
  nowWall: now ?? DateTime(2026, 11, 16, 9),
  ageHours: 1,
  rainNext24: rainNext24,
  rainLast48: rainLast48,
  maxRain24InWindow: maxRain24,
  tMinWindow: tMin,
  tMaxWindow: tMax,
  windMaxWindow: wind,
  rainLast14: rainLast14,
  tMaxMean14: tMaxMean14,
  days: days,
);

void main() {
  setUpAll(() {
    cal = CropCalendar.fromJson(
      jsonDecode(File('assets/crop_advisory/crop_calendar.json').readAsStringSync()) as Map<String, dynamic>,
    );
  });

  group('crop calendar data', () {
    test('has the 11 crops, each with contiguous stages and steps inside the season', () {
      expect(cal.crops.length, 11);
      for (final s in cal.crops.values) {
        expect(s.stages.first.from, 0, reason: s.key);
        for (var i = 1; i < s.stages.length; i++) {
          expect(s.stages[i].from, s.stages[i - 1].to, reason: '${s.key} stage $i');
        }
        expect(s.stages.last.to, s.durationMax, reason: s.key);
        expect(s.durationMin, lessThanOrEqualTo(s.durationMax));
        for (final st in [...s.irrigations, ...s.nutrients]) {
          expect(st.day, inInclusiveRange(0, s.durationMax), reason: '${s.key} ${st.id}');
        }
        final ids = [...s.irrigations, ...s.nutrients].map((x) => x.id).toList();
        expect(ids.toSet().length, ids.length, reason: '${s.key} step ids unique');
        expect(s.windowsFor('Punjab'), isNotEmpty, reason: s.key);
        expect(s.name.ur, isNotEmpty);
        expect(s.stages.every((x) => x.tip.ur.isNotEmpty && x.tip.en.isNotEmpty), isTrue, reason: s.key);
      }
    });

    test('app names and aliases resolve', () {
      expect(cal.specFor('Wheat')?.key, 'wheat');
      expect(cal.specFor('corn')?.key, 'maize');
      expect(cal.specFor('Canola')?.key, 'mustard');
      expect(cal.specFor('Mango'), isNull);
    });

    test('thresholds match SDS Table 2.3 / FR3.2', () {
      expect(cal.irrigation.skipIfRainNext24Mm, 5);
      expect(cal.alerts.windowHours, 48);
      expect(cal.alerts.rain24hMm.amber, 20);
      expect(cal.alerts.frostC.amber, 4);
      expect(cal.alerts.windKmh.amber, 60);
      expect(cal.staleAfterDays, 7);
    });
  });

  group('growth stage (FR3.4)', () {
    test('wheat sown 1 Nov is tillering on day 30', () {
      final st = stageOf(cal.specFor('Wheat')!, DateTime(2026, 11, 1), DateTime(2026, 12, 1));
      expect(st.day, 30);
      expect(st.stage?.code, 'tillering');
      expect(st.nextStage?.code, 'heading');
      expect(st.planned, isFalse);
      expect(st.harvestDue, isFalse);
    });

    test('a future sowing date is planned, past the season the harvest is due', () {
      final spec = cal.specFor('Wheat')!;
      expect(stageOf(spec, DateTime(2026, 12, 1), DateTime(2026, 11, 16)).planned, isTrue);
      final late = stageOf(spec, DateTime(2026, 11, 1), DateTime(2027, 3, 30)); // day 149
      expect(late.harvestDue, isTrue);
    });
  });

  group('adaptive irrigation (FR3.2)', () {
    final today = DateTime(2026, 11, 16);
    // wheat irr_1 is on day 22: sown 25 Oct -> due 16 Nov
    final c = crop('Wheat', DateTime(2026, 10, 25));

    List<CropTask> plan({WeatherOutlook? weather, List<CropAction> done = const []}) =>
        scheduleFor(c, cal.specFor('Wheat')!, done, cal.irrigation, today: today, weather: weather);

    test('the first irrigation is due today without rain', () {
      final first = plan(weather: wx()).first;
      expect(first.step.id, 'irr_1');
      expect(first.state, TaskState.due);
      expect(nextTask(plan())?.step.id, 'irr_1');
    });

    test('no watering within 24 h of forecast rain above 5 mm', () {
      final first = plan(weather: wx(rainNext24: 8)).first;
      expect(first.state, TaskState.postponed);
      expect(first.postponeReason, 'rain_next24');
      expect(plan(weather: wx(rainNext24: 4)).first.state, TaskState.due);
    });

    test('heavy rain in the last 48 h postpones too', () {
      final first = plan(weather: wx(rainLast48: 25)).first;
      expect(first.state, TaskState.postponed);
      expect(first.postponeReason, 'rain_last48');
    });

    test('a logged irrigation is done, and the next one becomes "next"', () {
      final done = [CropAction(id: 'a1', cropId: c.id, type: 'irrigation', stepId: 'irr_1', completedAt: today)];
      final tasks = plan(done: done);
      expect(tasks.first.state, TaskState.done);
      expect(nextTask(tasks)?.step.id, 'irr_2');
    });

    test('an old unwatered step is never dropped: it gets a new date, however late', () {
      final old = crop('Wheat', DateTime(2026, 10, 15)); // irr_1 due 6 Nov, 10 days ago
      final t = scheduleFor(old, cal.specFor('Wheat')!, const [], cal.irrigation, today: today).first;
      expect(t.state, TaskState.overdue);
      expect(t.dueDate, day(today));
      final older = crop('Wheat', DateTime(2026, 10, 1)); // due 23 Oct, 24 days late
      final l = scheduleFor(older, cal.specFor('Wheat')!, const [], cal.irrigation, today: today);
      expect(l.first.state, TaskState.overdue);
      expect(l.first.dueDate, day(today));
      expect(l[1].shiftDays, kMaxScheduleShiftDays, reason: 'the next irrigation moves too (capped)');
    });
  });

  group('weather alerts (Table 2.3, FR3.5)', () {
    AlertSeverity? sev(List<CropAlert> l, String type) => l.where((a) => a.type == type).firstOrNull?.severity;

    test('calm weather raises nothing', () {
      expect(weatherAlerts(wx(), cal.alerts), isEmpty);
    });

    test('rain over 20 mm is amber, over 50 mm red', () {
      expect(sev(weatherAlerts(wx(maxRain24: 25), cal.alerts), 'rain'), AlertSeverity.amber);
      expect(sev(weatherAlerts(wx(maxRain24: 60), cal.alerts), 'rain'), AlertSeverity.red);
      expect(sev(weatherAlerts(wx(maxRain24: 15), cal.alerts), 'rain'), isNull);
    });

    test('below 4 °C is frost, below 0 °C red', () {
      expect(sev(weatherAlerts(wx(tMin: 3), cal.alerts), 'frost'), AlertSeverity.amber);
      expect(sev(weatherAlerts(wx(tMin: -1), cal.alerts), 'frost'), AlertSeverity.red);
    });

    test('wind over 60 km/h', () {
      expect(sev(weatherAlerts(wx(wind: 65), cal.alerts), 'wind'), AlertSeverity.amber);
      expect(sev(weatherAlerts(wx(wind: 85), cal.alerts), 'wind'), AlertSeverity.red);
    });

    test('alerts have stable ids, so a dismissal sticks for the day', () {
      final a = weatherAlerts(wx(maxRain24: 25), cal.alerts, cropId: 'crop-0001-test').single;
      final b = weatherAlerts(wx(maxRain24: 30), cal.alerts, cropId: 'crop-0001-test').single;
      expect(a.id, b.id);
      expect(a.titleOf('ur'), isNotEmpty);
    });

    test('red alerts sort first and duplicates are dropped', () {
      final l = sortAlerts([
        ...weatherAlerts(wx(maxRain24: 25), cal.alerts),
        ...weatherAlerts(wx(tMin: -2), cal.alerts),
        ...weatherAlerts(wx(maxRain24: 25), cal.alerts),
      ]);
      expect(l.first.severity, AlertSeverity.red);
      expect(l.length, 2);
    });
  });

  group('dashboard (FR3.4)', () {
    test('stale crop: no field activity for over 7 days', () {
      final c = crop('Wheat', DateTime(2026, 11, 1));
      expect(staleAlert(c, const [], cal.staleAfterDays, DateTime(2026, 11, 16)), isNotNull);
      final recent = [CropAction(id: 'x', cropId: c.id, type: 'note', completedAt: DateTime(2026, 11, 14))];
      expect(staleAlert(c, recent, cal.staleAfterDays, DateTime(2026, 11, 16)), isNull);
    });

    test('an untreated diagnosis lowers health; a cure restores it', () {
      final c = crop('Wheat', DateTime(2026, 11, 1));
      final sick = CropAction(
        id: 's',
        cropId: c.id,
        type: 'disease_check',
        disease: 'Yellow rust',
        completedAt: DateTime(2026, 11, 10),
      );
      expect(healthOf(c, const [], [sick]), isNot('healthy'));
      final cured = CropAction(
        id: 't',
        cropId: c.id,
        type: 'treatment',
        outcome: 'cured',
        completedAt: DateTime(2026, 11, 14),
      );
      expect(healthOf(c, const [], [sick, cured]), 'healthy');
    });

    test('builds a full dashboard and an LLM context packet', () {
      final c = crop('Wheat', DateTime(2026, 10, 25));
      final d = buildDashboard(
        crop: c,
        calendar: cal,
        actions: const [],
        now: DateTime(2026, 11, 16, 9),
        weather: wx(rainNext24: 8),
      );
      expect(d.stage?.stage?.code, 'tillering');
      expect(d.nextIrrigation?.state, TaskState.postponed);
      final ctx = d.toContext('ur', DateTime(2026, 11, 16));
      expect(ctx['crop'], 'Wheat');
      expect(ctx['next_irrigation'], isA<Map>());
      expect(jsonEncode(ctx), isNotEmpty); // must be JSON-safe for the request
    });
  });

  group('planting date advice (FR3.1)', () {
    CropSpec wheat() => cal.specFor('Wheat')!;

    test('wheat in Punjab: 10 Nov best, 1 Dec late, 1 Oct early, 15 Jan too late', () {
      expect(checkSowingDate(wheat(), 'Punjab', DateTime(2026, 11, 10)).fit, SowingFit.best);
      expect(checkSowingDate(wheat(), 'Punjab', DateTime(2026, 12, 1)).fit, SowingFit.late);
      expect(checkSowingDate(wheat(), 'Punjab', DateTime(2026, 10, 1)).fit, SowingFit.early);
      expect(checkSowingDate(wheat(), 'Punjab', DateTime(2027, 1, 15)).fit, SowingFit.tooLate);
    });

    test('16 Nov: wheat is still "now"; potato waits for its spring window', () {
      final now = plantingAdvice(wheat(), 'Punjab', DateTime(2026, 11, 16));
      expect(now.status, 'now');
      expect(now.harvestFrom, DateTime(2026, 11, 16).add(Duration(days: wheat().durationMin)));
      final potato = plantingAdvice(cal.specFor('Potato')!, 'Punjab', DateTime(2026, 11, 16));
      expect(potato.window.season, 'spring');
      expect(potato.start, DateTime(2027, 1, 10));
      expect(potato.status, 'wait');
    });

    test('a window opening within 30 days is "soon"', () {
      final a = plantingAdvice(cal.specFor('Potato')!, 'Punjab', DateTime(2026, 12, 20));
      expect(a.status, 'soon');
      expect(a.daysToStart, 21);
    });

    test('unknown province falls back to Punjab', () {
      expect(plantingAdvice(wheat(), 'Balochistan', DateTime(2026, 11, 16)).province, 'Punjab');
    });

    test('heavy rain in the next 3 days holds sowing', () {
      final rainy = wx(
        days: [DayWeather(DateTime(2026, 11, 16), 10, 22, 15, 10), DayWeather(DateTime(2026, 11, 17), 10, 22, 12, 10)],
      );
      expect(plantingAdvice(wheat(), 'Punjab', DateTime(2026, 11, 16), weather: rainy).weatherHold, 'rain');
    });
  });
}
