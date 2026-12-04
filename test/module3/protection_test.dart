import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:zarailink_app/features/crop/engine/crop_engine.dart';
import 'package:zarailink_app/features/crop/engine/crop_notify.dart';
import 'package:zarailink_app/features/crop/engine/crop_protection.dart';
import 'package:zarailink_app/features/crop/models/crop_calendar.dart';
import 'package:zarailink_app/features/crop/models/crop_models.dart';
import 'package:zarailink_app/features/crop/models/crop_protection.dart';

// Disease / pest → medicine → dated sprays with deadlines and new dates →
// check → next round; soil test and soil fixes; fertiliser rain rule; the
// farmer moving a date; folded steps. Every case says what the farmer sees.

late CropCalendar cal;
late ProtectionBook book;
final now = DateTime(2026, 12, 4, 10);
final today = day(now);

Crop crop(String type, {required int daysAgo, String id = 'aaaa1111-crop', String? plot}) => Crop(
  id: id,
  cropType: type,
  farmPlotId: plot,
  sowingDate: today.subtract(Duration(days: daysAgo)),
  createdAt: today.subtract(Duration(days: daysAgo)),
  updatedAt: now,
);

ProblemEvent scan(String label, int daysAgo, {bool healthy = false, bool unsure = false}) => ProblemEvent(
  at: today.subtract(Duration(days: daysAgo)).add(const Duration(hours: 9)),
  source: 'scan',
  label: label,
  healthy: healthy,
  unsure: unsure,
);

CropAction act(Crop c, String type, String? step, DateTime on, {String? notes, DateTime? to, String? disease, String? outcome}) =>
    CropAction(
      id: '$type-$step-${on.millisecondsSinceEpoch}',
      cropId: c.id,
      type: type,
      stepId: step,
      completedAt: on,
      notes: notes,
      scheduledFor: to,
      disease: disease,
      outcome: outcome,
    );

CropDashboard dash(
  Crop c, {
  List<ProblemEvent> scans = const [],
  List<CropAction> actions = const [],
  WeatherOutlook? weather,
  SoilStatus? soil,
}) => buildDashboard(
  crop: c,
  calendar: cal,
  actions: actions,
  now: now,
  weather: weather,
  protection: book,
  problems: scans,
  soil: soil,
);

WeatherOutlook wx(List<double> rain, {double? next24, double last48 = 0, List<double?>? wind}) => WeatherOutlook(
  nowWall: now,
  ageHours: 1,
  rainNext24: next24 ?? rain.first,
  rainLast48: last48,
  maxRain24InWindow: rain.reduce((a, b) => a > b ? a : b),
  tMinWindow: 8,
  tMaxWindow: 22,
  windMaxWindow: 10,
  rainLast14: 0,
  tMaxMean14: 22,
  days: [
    for (var i = 0; i < rain.length; i++)
      DayWeather(today.add(Duration(days: i)), 8, 22, rain[i], wind == null ? 10 : wind[i]),
  ],
);

String ymd(DateTime d) => dateOnly(d).replaceAll('-', '');

void main() {
  setUpAll(() {
    cal = CropCalendar.fromJson(
      jsonDecode(File('assets/crop_advisory/crop_calendar.json').readAsStringSync()) as Map<String, dynamic>,
    );
    book = ProtectionBook.fromJson(
      jsonDecode(File('assets/crop_advisory/crop_protection.json').readAsStringSync()) as Map<String, dynamic>,
    );
  });

  group('the medicine book', () {
    test('every disease the scanner reports for an app crop has a treatment, found by its label', () {
      final rules = jsonDecode(File('assets/disease_context/disease_weather_rules.json').readAsStringSync()) as Map;
      for (final e in (rules['crops'] as Map).entries) {
        if (!cal.crops.containsKey(e.key)) continue;
        for (final label in (e.value as Map).keys) {
          if (label == 'Healthy') continue;
          expect(book.find(e.key as String, label as String), isNotNull, reason: '${e.key} $label');
          // The scanner's label form ("Late_Blight") and the readable one.
          expect(book.find(e.key as String, label.replaceAll('_', ' ')), isNotNull);
        }
      }
    });

    test('all 11 crops have problems to report, each medicine has an Urdu name, a dose and a waiting time', () {
      for (final key in cal.crops.keys) {
        expect(book.problemsOf(key).where((p) => p.canReport), isNotEmpty, reason: key);
      }
      for (final p in book.products.values) {
        expect(p.name.ur, isNotEmpty);
        expect(p.dose.ur, isNotEmpty);
        expect(p.group, isNotEmpty);
        expect(p.phiDays, greaterThanOrEqualTo(0));
      }
      for (final problems in book.crops.values) {
        for (final p in problems.values) {
          expect(p.products.every(book.products.containsKey), isTrue, reason: p.key);
          expect(p.hasSprays || p.care.isNotEmpty, isTrue, reason: '${p.key}: something to do');
          if (p.sprays > 1) expect(p.everyDays, greaterThan(0), reason: p.key);
        }
      }
      expect(book.safety.length, greaterThanOrEqualTo(5));
    });
  });

  group('a scan finds a disease: medicine and dated sprays', () {
    test('wheat yellow rust found today: field work today, spray 1 today, spray 2 after 15 days, then a check', () {
      final c = crop('Wheat', daysAgo: 60);
      final d = dash(c, scans: [scan('Yellow Rust', 0)]);
      final course = d.activeCourses.single;
      expect(course.problem!.name.en, contains('Yellow'));
      expect(course.product!.id, 'propiconazole');
      expect(course.product!.dose.en, contains('200 ml per acre'));
      expect(course.others.map((p) => p.id), containsAll(['tebuconazole', 'azoxy_difeno']));
      final care = course.tasks.firstWhere((t) => t.kind == TaskKind.care);
      expect(care.dueDate, today);
      final sprays = course.sprays;
      expect(sprays, hasLength(2));
      expect(sprays[0].dueDate, today);
      expect(sprays[0].state, TaskState.due);
      expect(sprays[1].dueDate, today.add(const Duration(days: 15)));
      final check = course.tasks.firstWhere((t) => t.kind == TaskKind.check);
      expect(check.dueDate, today.add(const Duration(days: 15 + 7)));
      expect(d.health, isNot('healthy'), reason: 'untreated disease');
      expect(d.toContext('en', now)['treatments'], isNotEmpty);
    });

    test('spray not done by its deadline: new date (today), the next spray moves with it', () {
      final c = crop('Wheat', daysAgo: 60);
      final d = dash(c, scans: [scan('Yellow Rust', 5)]);
      final s = d.activeCourses.single.sprays;
      expect(s[0].state, TaskState.overdue);
      expect(s[0].dueDate, today);
      expect(s[0].plannedDue, today.subtract(const Duration(days: 5)));
      expect(s[1].dueDate, today.add(const Duration(days: 15)), reason: 'gap kept');
      final r = taskReminders(d, now).where((a) => a.type == 'spray').single;
      expect(r.messageOf('en'), contains('New date: today'));
      expect(pushTypeFor(r.type), 'protection_reminder');
    });

    test('spray logged: the next spray is 15 days after the day it was done; after both, the check', () {
      final c = crop('Wheat', daysAgo: 60);
      final id = 'yellow-rust_${ymd(today.subtract(const Duration(days: 20)))}';
      final d = dash(
        c,
        scans: [scan('Yellow Rust', 20)],
        actions: [act(c, 'pesticide', 'spray_${id}_1', today.subtract(const Duration(days: 18)))],
      );
      final s = d.activeCourses.single.sprays;
      expect(s[0].state, TaskState.done);
      expect(s[1].plannedDue, today.subtract(const Duration(days: 3)), reason: '15 days after spray 1 was done');
      // 3 days late > the 2-day spray window: missed deadline, new date today.
      expect(s[1].state, TaskState.overdue);
      expect(s[1].dueDate, today);
    });

    test('rain or wind today: the spray waits for the first calm, dry day', () {
      final c = crop('Wheat', daysAgo: 60);
      var s = dash(c, scans: [scan('Yellow Rust', 0)], weather: wx([6, 0, 0])).activeCourses.single.sprays.first;
      expect(s.state, TaskState.postponed);
      expect(s.dueDate, today.add(const Duration(days: 1)));
      s = dash(c, scans: [scan('Yellow Rust', 0)], weather: wx([0, 0, 0], wind: [30, 25, 10])).activeCourses.single.sprays.first;
      expect(s.state, TaskState.postponed);
      expect(s.postponeReason, 'wind');
      expect(s.dueDate, today.add(const Duration(days: 2)));
    });

    test('one healthy leaf before any spray does not cancel it; after a spray it closes the course', () {
      final c = crop('Wheat', daysAgo: 60);
      expect(dash(c, scans: [scan('Yellow Rust', 2), scan('Healthy', 1, healthy: true)]).activeCourses, hasLength(1));
      final id = 'yellow-rust_${ymd(today.subtract(const Duration(days: 10)))}';
      final d = dash(
        c,
        scans: [scan('Yellow Rust', 10), scan('Healthy', 0, healthy: true)],
        actions: [act(c, 'pesticide', 'spray_${id}_1', today.subtract(const Duration(days: 9)))],
      );
      expect(d.activeCourses, isEmpty);
      expect(d.courses.single.status, 'healthy');
    });

    test('back after the course: round 2 with a medicine from another resistance group', () {
      final c = crop('Wheat', daysAgo: 90);
      final first = 'yellow-rust_${ymd(today.subtract(const Duration(days: 40)))}';
      final d = dash(
        c,
        scans: [scan('Yellow Rust', 40), scan('Yellow Rust', 0)],
        actions: [
          act(c, 'pesticide', 'spray_${first}_1', today.subtract(const Duration(days: 40))),
          act(c, 'pesticide', 'spray_${first}_2', today.subtract(const Duration(days: 25))),
        ],
      );
      final active = d.activeCourses.single;
      expect(active.round, 2);
      expect(active.product!.group, isNot('FRAC 3'));
      expect(d.courses.first.status, 'finished');
    });

    test('seen again during the course: the same course continues', () {
      final c = crop('Wheat', daysAgo: 60);
      final d = dash(c, scans: [scan('Yellow Rust', 4), scan('Yellow Rust', 1)]);
      expect(d.courses, hasLength(1));
    });

    test('"worse" after spraying: a new round now', () {
      final c = crop('Wheat', daysAgo: 60);
      final id = 'yellow-rust_${ymd(today.subtract(const Duration(days: 8)))}';
      final d = dash(
        c,
        scans: [scan('Yellow Rust', 8)],
        actions: [
          act(c, 'pesticide', 'spray_${id}_1', today.subtract(const Duration(days: 8))),
          act(c, 'treatment', null, today.subtract(const Duration(hours: 1)), outcome: 'worse', disease: 'Yellow rust'),
        ],
      );
      expect(d.courses.first.status, 'not_working');
      expect(d.activeCourses.single.round, 2);
    });

    test('close to harvest: only a medicine whose waiting time fits, or none', () {
      // Wheat harvest from day 145. 125 days: 20 left → azoxystrobin (14 d) only.
      var course = dash(crop('Wheat', daysAgo: 125), scans: [scan('Yellow Rust', 0)]).activeCourses.single;
      expect(course.product!.id, 'azoxy_difeno');
      expect(course.sprays.first.state, TaskState.due);
      expect(course.sprays.last.closedReason, 'phi', reason: 'spray 2 would fall inside the waiting time');
      // 140 days: 5 left → nothing may be sprayed.
      course = dash(crop('Wheat', daysAgo: 140), scans: [scan('Yellow Rust', 0)]).activeCourses.single;
      expect(course.tooCloseToHarvest, isTrue);
      expect(course.sprays, isEmpty);
    });

    test('a virus: no medicine for it, field work + the insect that carries it, then a check', () {
      final course = dash(crop('Cotton', daysAgo: 70), scans: [scan('Curl_Virus', 0)]).activeCourses.single;
      expect(course.problem!.kind, 'viral');
      expect(course.tasks.first.step.detail!.en, contains('no medicine'));
      expect(course.product!.id, 'pyriproxyfen');
      expect(course.tasks.map((t) => t.kind), containsAll([TaskKind.care, TaskKind.spray, TaskKind.check]));
    });

    test('a soil-borne disease: no spray at all, field work and next season advice', () {
      final course = dash(crop('Sugarcane', daysAgo: 120), scans: [scan('Red_Rot', 0)]).activeCourses.single;
      expect(course.sprays, isEmpty);
      expect(course.product, isNull);
      expect(course.problem!.prevent, isNotEmpty);
    });

    test('an unclear scan: scan again (renewed until done)', () {
      final d = dash(crop('Wheat', daysAgo: 60), scans: [scan('Possible virus problem', 5, unsure: true)]);
      final t = d.activeCourses.single.tasks.single;
      expect(t.kind, TaskKind.check);
      expect(t.state, TaskState.overdue);
      expect(t.dueDate, today);
    });

    test('rice has no scanner: a problem the farmer reports starts the same course', () {
      final c = crop('Rice', daysAgo: 60);
      final d = dash(c, actions: [act(c, 'disease_check', null, now, notes: 'reported', disease: 'Blast')]);
      final course = d.activeCourses.single;
      expect(course.source, 'report');
      expect(course.product!.id, 'tricyclazole');
    });
  });

  group('every missed date gets a new one, for any reason', () {
    test('the farmer moves a step (canal closed): due on their date, later steps move, fresh reminder ids', () {
      final c = crop('Wheat', daysAgo: 22); // irr_1 due today
      final to = today.add(const Duration(days: 4));
      final d = dash(c, actions: [act(c, 'note', 'irr_1', now, notes: '${kRescheduleNote}no_canal_water', to: to)]);
      final t = d.irrigations.first;
      expect(t.dueDate, to);
      expect(t.movedReason, 'no_canal_water');
      expect(d.irrigations[1].shiftDays, 4);
      final atNew = buildDashboard(crop: c, calendar: cal, actions: [act(c, 'note', 'irr_1', now, notes: '${kRescheduleNote}no_canal_water', to: to)], now: to.add(const Duration(hours: 9)), protection: book);
      final r = taskReminders(atNew, to.add(const Duration(hours: 9))).firstWhere((a) => a.type == 'irrigation');
      expect(r.id, 'irrigation_irr_1_aaaa1111_m${ymd(to)}');
      expect(r.messageOf('en'), contains('new date you chose'));
    });

    test('a moved step missed again: a new date again', () {
      final c = crop('Wheat', daysAgo: 40);
      final to = today.subtract(const Duration(days: 8));
      final t = dash(c, actions: [act(c, 'note', 'irr_1', to, notes: '${kRescheduleNote}flood', to: to)]).irrigations.first;
      expect(t.state, TaskState.overdue);
      expect(t.dueDate, today);
    });

    test('fertiliser: heavy rain coming or a soaked field holds it, with a new date', () {
      // Potato nut_2 (day 30) is not tied to an irrigation.
      final c = crop('Potato', daysAgo: 30);
      var n = dash(c, weather: wx([20, 0, 0])).nutrients.firstWhere((t) => t.step.id == 'nut_2');
      expect(n.state, TaskState.postponed);
      expect(n.postponeReason, 'rain_next24');
      expect(n.dueDate, today.add(const Duration(days: 1)));
      n = dash(c, weather: wx([0, 0, 0], last48: 35)).nutrients.firstWhere((t) => t.step.id == 'nut_2');
      expect(n.state, TaskState.postponed);
      expect(n.postponeReason, 'waterlogged');
      // Light rain helps urea in: not held.
      expect(dash(c, weather: wx([3, 0, 0])).nutrients.firstWhere((t) => t.step.id == 'nut_2').state, TaskState.due);
      // A dose given "with" an irrigation goes on that irrigation's new date.
      final w = crop('Wheat', daysAgo: 22);
      final wd = dash(w, weather: wx([20, 0, 0]));
      expect(wd.nutrients.firstWhere((t) => t.step.id == 'nut_2').dueDate, wd.irrigations.first.dueDate);
    });

    test('folded into the next step: one note saying do it with that step', () {
      final c = crop('Wheat', daysAgo: 48); // irr_1 (day 22) long late, irr_2 (day 50) due
      final d = dash(c);
      final t = d.irrigations.first;
      expect(t.state, TaskState.missed);
      expect(t.mergedInto!.id, 'irr_2');
      expect(t.dueDate, d.irrigations[1].dueDate);
      final r = taskReminders(d, now).where((a) => a.id.endsWith('_merged'));
      expect(r.map((a) => a.id), contains('irrigation_irr_1_aaaa1111_merged'));
    });

    test('logging clears every reminder id a step can have, moved dates included', () {
      final ids = reminderIdsFor('spray', 'spray_x_1', 'aaaa1111-crop', moves: [DateTime(2026, 12, 9)]);
      expect(ids, containsAll(['spray_spray_x_1_aaaa1111', 'spray_spray_x_1_aaaa1111_m20261209_late1', 'spray_spray_x_1_aaaa1111_merged']));
    });
  });

  group('soil', () {
    test('no soil report: a soil test step; a report from this year completes it', () {
      final c = crop('Wheat', daysAgo: 10);
      final t = dash(c).soil.single;
      expect(t.step.id, 'soil_test');
      expect(t.actionType, 'note');
      expect(t.state, isNot(TaskState.done));
      final done = dash(c, soil: SoilStatus(lastTestAt: today.subtract(const Duration(days: 30)))).soil.single;
      expect(done.state, TaskState.done);
    });

    test('a planned crop: soil test 3 weeks before sowing', () {
      final c = Crop(
        id: 'aaaa1111-crop',
        cropType: 'Wheat',
        sowingDate: today.add(const Duration(days: 40)),
        createdAt: today,
        updatedAt: now,
      );
      expect(dash(c).soil.single.dueDate, today.add(const Duration(days: 19)));
    });

    test('the soil report\'s fixes become dated steps with the dose', () {
      final c = crop('Wheat', daysAgo: 10);
      final d = dash(
        c,
        soil: SoilStatus(
          lastTestAt: today.subtract(const Duration(days: 2)),
          analysisId: 'abcdef123456',
          fixes: const [SoilFix(name: 'Gypsum', bagsPerAcre: 8, timing: 'Before the next irrigation')],
        ),
      );
      final fix = d.soil.firstWhere((t) => t.step.id.startsWith('soil_fix_'));
      expect(fix.step.name.en, 'Soil report: Gypsum');
      expect(fix.step.detail!.en, '8 bags per acre · Before the next irrigation');
      expect(fix.dueDate, today.subtract(const Duration(days: 2)));
      expect(d.toContext('en', now)['soil_tested_on'], isNotNull);
    });

    test('a soil fix without timing has no trailing separator', () {
      final d = dash(
        crop('Wheat', daysAgo: 10),
        soil: SoilStatus(
          lastTestAt: today.subtract(const Duration(days: 2)),
          analysisId: 'abcdef123456',
          fixes: const [SoilFix(name: 'Gypsum', bagsPerAcre: 8, timing: ''), SoilFix(name: 'DAP', bagsPerAcre: 1)],
        ),
      );
      final fixes = d.soil.where((t) => t.step.id.startsWith('soil_fix_')).toList();
      expect(fixes.map((t) => t.step.detail!.en), ['8 bags per acre', '1 bags per acre']);
    });
  });
}
