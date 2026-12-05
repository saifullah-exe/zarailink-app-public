import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:zarailink_app/features/crop/engine/crop_engine.dart';
import 'package:zarailink_app/features/crop/engine/crop_notify.dart';
import 'package:zarailink_app/features/crop/models/crop_calendar.dart';
import 'package:zarailink_app/features/crop/models/crop_models.dart';
import 'package:zarailink_app/features/crop/widgets/season_plan.dart';

/// The schedule follows the farmer and the weather: a step not logged by its
/// deadline (date + due_window_days) gets a new date and moves the later
/// steps; a step far too late, or whose next step is already due, is
/// skipped; rain holds watering and dates it to the first dry day.
late CropCalendar cal;
final now = DateTime(2026, 12, 4, 10);
final today = day(now);

Crop crop(String type, {required int daysAgo, String id = 'aaaa1111-crop'}) => Crop(
  id: id,
  cropType: type,
  sowingDate: today.subtract(Duration(days: daysAgo)),
  // Followed in the app since sowing (steps before it are "before tracking").
  createdAt: today.subtract(Duration(days: daysAgo)),
  updatedAt: now,
);

CropDashboard dash(Crop c, {List<CropAction> actions = const [], WeatherOutlook? weather}) =>
    buildDashboard(crop: c, calendar: cal, actions: actions, now: now, weather: weather);

CropTask step(List<CropTask> l, String id) => l.firstWhere((t) => t.step.id == id);

/// Weather with [rain] mm on today, tomorrow and the day after.
WeatherOutlook wx(List<double> rain, {double? next24, double last48 = 0}) => WeatherOutlook(
  nowWall: now,
  ageHours: 1,
  rainNext24: next24 ?? rain.first,
  rainLast48: last48,
  maxRain24InWindow: rain.reduce((a, b) => a > b ? a : b),
  tMinWindow: 8,
  tMaxWindow: 22,
  windMaxWindow: 10,
  rainLast14: last48,
  tMaxMean14: 22,
  days: [for (var i = 0; i < rain.length; i++) DayWeather(today.add(Duration(days: i)), 8, 22, rain[i], 10)],
);

/// A three-irrigation crop: days 10, 15 and 30.
CropSpec tight() => CropSpec(
  key: 'test',
  appCrop: 'Test',
  name: const LText('Test', 'ٹیسٹ'),
  season: 'rabi',
  day0: 'sowing',
  durationMin: 60,
  durationMax: 70,
  germMinC: 10,
  germMaxC: 30,
  sowing: {
    'Punjab': [SowingWindow('rabi', const MonthDay(11, 1), const MonthDay(11, 20), const MonthDay(12, 10))],
  },
  stages: const [
    StageSpec('sowing', 0, 10, LText('Sowing', ''), LText('tip', '')),
    StageSpec('harvest', 10, 70, LText('Harvest', ''), LText('tip', '')),
  ],
  irrigations: const [
    StepSpec('i1', 10, LText('First', '')),
    StepSpec('i2', 15, LText('Second', '')),
    StepSpec('i3', 30, LText('Third', '')),
  ],
  nutrients: const [StepSpec('n1', 0, LText('Basal', ''), detail: LText('dose', ''))],
);

List<CropTask> irr(Crop c, CropSpec s, {WeatherOutlook? weather, List<CropAction> actions = const []}) =>
    scheduleFor(c, s, actions, cal.irrigation, today: now, weather: weather);

void main() {
  setUpAll(() {
    cal = CropCalendar.fromJson(
      jsonDecode(File('assets/crop_advisory/crop_calendar.json').readAsStringSync()) as Map<String, dynamic>,
    );
  });

  group('sown today: every date comes from the calendar', () {
    test('wheat sown today: 5 irrigations and 3 doses on their calendar days, nothing late', () {
      final d = dash(crop('Wheat', daysAgo: 0));
      final spec = cal.specFor('Wheat')!;
      for (final t in d.irrigations) {
        final s = spec.irrigations.firstWhere((x) => x.id == t.step.id);
        expect(t.dueDate, today.add(Duration(days: s.day)), reason: t.step.id);
        expect(t.rescheduled, isFalse);
        expect(t.deadline, t.dueDate.add(Duration(days: cal.irrigation.dueWindowDays)));
      }
      expect(step(d.nutrients, 'nut_1').state, TaskState.due, reason: 'basal dose is on day 0');
      expect(step(d.nutrients, 'nut_2').dueDate, step(d.irrigations, 'irr_1').dueDate, reason: 'with irrigation 1');
      expect([...d.irrigations, ...d.nutrients].where((t) => t.lateDays(now) > 0), isEmpty);
    });

    test('every crop in the app gets a full, ordered plan with its harvest window', () {
      for (final spec in cal.crops.values) {
        final d = dash(crop(spec.appCrop, daysAgo: 0, id: '${spec.key}-crop-id'));
        final plan = SeasonPlan.of(d, province: 'Punjab')!;
        final kinds = plan.events.map((e) => e.kind).toSet();
        expect(kinds, containsAll([SeasonEventKind.sowWindow, SeasonEventKind.sown, SeasonEventKind.stage, SeasonEventKind.irrigation, SeasonEventKind.fertiliser, SeasonEventKind.harvestWindow]), reason: spec.key);
        expect(plan.events.where((e) => e.kind == SeasonEventKind.irrigation), hasLength(spec.irrigations.length));
        expect(plan.events.where((e) => e.kind == SeasonEventKind.stage), hasLength(spec.stages.length));
        final harvest = plan.events.firstWhere((e) => e.kind == SeasonEventKind.harvestWindow);
        expect(harvest.from, today.add(Duration(days: spec.durationMin)), reason: spec.key);
        expect(harvest.end, today.add(Duration(days: spec.durationMax)), reason: spec.key);
        expect(plan.start.isAfter(plan.sowing.dates.start), isFalse);
        expect(plan.end.isBefore(harvest.end), isFalse);
        final dates = [for (final e in plan.events) e.from];
        expect(dates, orderedEquals([...dates]..sort()), reason: spec.key);
        // Stages tile the season with no gaps.
        final stages = plan.events.where((e) => e.kind == SeasonEventKind.stage).toList();
        for (var i = 1; i < stages.length; i++) {
          expect(stages[i].from, stages[i - 1].end.add(const Duration(days: 1)), reason: '${spec.key} stage $i');
        }
      }
    });
  });

  group('missed deadline: new date, later steps move', () {
    test('2 days late is still inside the window: same date, "do it by" the deadline', () {
      final t = step(dash(crop('Wheat', daysAgo: 24)).irrigations, 'irr_1');
      expect(t.state, TaskState.due);
      expect(t.dueDate, today.subtract(const Duration(days: 2)));
      expect(t.lateDays(now), 2);
      expect(t.deadline, today.add(const Duration(days: 1)));
    });

    test('5 days late: new date today, irrigation 2 and its nitrogen move 5 days', () {
      final d = dash(crop('Wheat', daysAgo: 27)); // irr_1 on day 22
      final i1 = step(d.irrigations, 'irr_1');
      expect(i1.state, TaskState.overdue);
      expect(i1.missedDeadline, isTrue);
      expect(i1.dueDate, today);
      expect(i1.plannedDue, today.subtract(const Duration(days: 5)));
      expect(i1.deadline, today.subtract(const Duration(days: 2)));
      final i2 = step(d.irrigations, 'irr_2'); // calendar day 50 = 23 days from now
      expect(i2.dueDate, today.add(const Duration(days: 23 + 5)));
      expect(i2.shiftDays, 5);
      expect(step(d.nutrients, 'nut_2').dueDate, today, reason: 'nitrogen goes with the moved irrigation');
      expect(step(d.nutrients, 'nut_3').dueDate, i2.dueDate);
    });

    test('logging it today keeps the new gaps; logging the real past date restores them', () {
      final c = crop('Wheat', daysAgo: 27);
      CropAction did(DateTime on) => CropAction(id: 'a', cropId: c.id, type: 'irrigation', stepId: 'irr_1', completedAt: on);
      final todayDone = dash(c, actions: [did(now)]);
      expect(step(todayDone.irrigations, 'irr_1').state, TaskState.done);
      expect(step(todayDone.irrigations, 'irr_2').shiftDays, 5);
      final onTime = dash(c, actions: [did(today.subtract(const Duration(days: 5)))]);
      expect(step(onTime.irrigations, 'irr_2').shiftDays, 0);
    });

    test('very late (11 days) is still renewed, and the next step moves with it', () {
      final d = dash(crop('Wheat', daysAgo: 33));
      final t = step(d.irrigations, 'irr_1');
      expect(t.state, TaskState.overdue);
      expect(t.dueDate, today);
      expect(step(d.irrigations, 'irr_2').shiftDays, 11);
      expect(step(d.irrigations, 'irr_2').state, TaskState.upcoming);
    });

    test('skipped when the next step is already due (no double watering), the next one takes over', () {
      final s = tight();
      final c = crop('Test', daysAgo: 19); // i1 9 days late, i2 (day 15) 4 days late
      final l = irr(c, s);
      expect(l[0].state, TaskState.missed);
      expect(l[1].state, TaskState.overdue);
      expect(l[1].dueDate, today);
      expect(l[2].dueDate, today.add(const Duration(days: 11 + 4)), reason: 'day 30 moves by 4');
    });
  });

  group('weather', () {
    test('missed deadline + rain today: the new date is the first dry day', () {
      final s = tight();
      final c = crop('Test', daysAgo: 20); // i2 (day 15) 5 days late, i3 still 10 days away
      final l = irr(c, s, weather: wx([12, 1, 0]));
      expect(l[1].state, TaskState.overdue);
      expect(l[1].dueDate, today.add(const Duration(days: 1)));
      expect(l[2].dueDate, today.add(const Duration(days: 10 + 6)), reason: 'moved by 6 days with it');
    });

    test('heavy rain fell: the day after it is not dry enough either', () {
      final s = tight();
      final c = crop('Test', daysAgo: 20);
      // 25 mm today: tomorrow and the day after still have 25 mm in the 2 days before them.
      final l = irr(c, s, weather: wx([25, 0, 0], next24: 25));
      expect(l[1].dueDate, today.add(const Duration(days: 3)), reason: 'beyond the forecast: the day after it');
    });

    test('due today with rain coming: held back, dated to the first dry day, later steps follow', () {
      final s = tight();
      final c = crop('Test', daysAgo: 10); // i1 due today
      final l = irr(c, s, weather: wx([8, 0, 0], next24: 8));
      expect(l[0].state, TaskState.postponed);
      expect(l[0].postponeReason, 'rain_next24');
      expect(l[0].dueDate, today.add(const Duration(days: 1)));
      expect(l[1].dueDate, today.add(const Duration(days: 5 + 1)));
    });

    test('an irrigation coming on a rainy forecast day is flagged, not moved', () {
      final s = tight();
      final c = crop('Test', daysAgo: 8); // i1 in 2 days
      final l = irr(c, s, weather: wx([0, 0, 15], next24: 0));
      expect(l[0].dueDate, today.add(const Duration(days: 2)));
      expect(l[0].rainExpectedMm, 15);
      expect(l[0].state, TaskState.due);
    });

    test('no weather saved: missed steps are dated today', () {
      expect(goodIrrigationDay(today, null, cal.irrigation), today);
    });
  });

  group('reminders and check-in', () {
    test('the missed-deadline reminder gives the new date and keeps the late id', () {
      final a = taskReminders(dash(crop('Wheat', daysAgo: 27)), now).firstWhere((a) => a.type == 'irrigation');
      expect(a.id, 'irrigation_irr_1_aaaa1111_late1');
      expect(a.title['en'], contains('missed its deadline'));
      expect(a.message['en'], contains('New date: today'));
    });

    test('a rain hold reminder says when to water instead', () {
      final s = cal.specFor('Wheat')!;
      final c = crop('Wheat', daysAgo: s.irrigations.first.day);
      final a = taskReminders(dash(c, weather: wx([9, 0, 0], next24: 9)), now).firstWhere((a) => a.type == 'irrigation');
      expect(a.id, endsWith('_postponed'));
      expect(a.message['en'], contains('New date: tomorrow'));
    });

    test('check-in lists every late step of the crop, most late first', () {
      final asks = pendingCheckIns([dash(crop('Wheat', daysAgo: 27))], now);
      expect(asks.map((a) => a.task.step.id), containsAll(['irr_1', 'nut_2']));
      expect(asks.first.task.lateDays(now), 5);
    });

    test('the ZaraiDost context carries the new date, the old one and the deadline', () {
      final j = step(dash(crop('Wheat', daysAgo: 27)).irrigations, 'irr_1').toJson('en', now);
      expect(j['due_date'], dateOnly(today));
      expect(j['planned_date'], dateOnly(today.subtract(const Duration(days: 5))));
      expect(j['missed_deadline_by_days'], 2);
    });
  });

  group('sowing time', () {
    test('wheat sown on 10 Nov in Punjab is in the best time; 1 Dec is late', () {
      final s = cal.specFor('Wheat')!;
      expect(checkSowingDate(s, 'Punjab', DateTime(2026, 11, 10)).fit, SowingFit.best);
      expect(checkSowingDate(s, 'Punjab', DateTime(2026, 12, 1)).fit, SowingFit.late);
      expect(checkSowingDate(s, 'Punjab', DateTime(2026, 12, 20)).fit, SowingFit.tooLate);
    });
  });
}
