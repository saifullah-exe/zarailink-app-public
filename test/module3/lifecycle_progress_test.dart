import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:zarailink_app/core/l10n/app_strings.dart';
import 'package:zarailink_app/features/crop/engine/crop_engine.dart';
import 'package:zarailink_app/features/crop/engine/crop_notify.dart';
import 'package:zarailink_app/features/crop/models/crop_calendar.dart';
import 'package:zarailink_app/features/crop/models/crop_models.dart';
import 'package:zarailink_app/features/notifications/push_service.dart' show cropAdvisoryPushTypes;
import 'package:zarailink_app/features/zarai_bot/services/assistant_service.dart';

// Crop lifecycle driven by the farmer's progress: the schedule moves with
// what was logged, deadlines are reminded (before, on, and repeatedly after
// the date), harvest is reminded, overdue steps are asked about in the app,
// and ZaraiDost walks through every crop.

late CropCalendar cal;
final now = DateTime(2026, 11, 18, 10);

/// Followed in the app since sowing unless [addedDaysAgo] says otherwise.
Crop crop(String type, {required int daysAgo, String id = 'aaaa1111-crop', int? addedDaysAgo}) => Crop(
  id: id,
  cropType: type,
  sowingDate: day(now).subtract(Duration(days: daysAgo)),
  createdAt: day(now).subtract(Duration(days: addedDaysAgo ?? daysAgo)),
  updatedAt: now,
);

CropAction did(Crop c, String type, String step, DateTime on) =>
    CropAction(id: '$type-$step', cropId: c.id, type: type, stepId: step, completedAt: on);

CropDashboard dash(Crop c, [List<CropAction> actions = const []]) =>
    buildDashboard(crop: c, calendar: cal, actions: actions, now: now);

CropTask step(List<CropTask> l, String id) => l.firstWhere((t) => t.step.id == id);

void main() {
  setUpAll(() {
    cal = CropCalendar.fromJson(
      jsonDecode(File('assets/crop_advisory/crop_calendar.json').readAsStringSync()) as Map<String, dynamic>,
    );
  });

  group('every crop has a full schedule', () {
    test('all 11 crops have irrigation and fertiliser dates with Urdu names, in season order', () {
      for (final spec in cal.crops.values) {
        expect(spec.irrigations, isNotEmpty, reason: spec.key);
        expect(spec.nutrients, isNotEmpty, reason: spec.key);
        for (final list in [spec.irrigations, spec.nutrients]) {
          final days = [for (final s in list) s.day];
          expect(days, orderedEquals([...days]..sort()), reason: spec.key);
          for (final s in list) {
            expect(s.name.ur, isNotEmpty, reason: '${spec.key} ${s.id}');
            expect(s.day, inInclusiveRange(0, spec.durationMin), reason: '${spec.key} ${s.id}');
          }
        }
        for (final s in spec.nutrients) {
          expect(s.detail?.ur, isNotEmpty, reason: '${spec.key} ${s.id} needs a dose');
        }
        // The harvest stage starts when the harvest window opens.
        expect(spec.stages.last.from, spec.durationMin, reason: spec.key);
      }
    });
  });

  group('schedule follows logged progress', () {
    // Wheat: irr_1 day 22, irr_2 day 50; nut_2 with irr_1, nut_3 with irr_2.
    // Added to the app today, so its past steps keep their dates (asked once).
    final c = crop('Wheat', daysAgo: 40, addedDaysAgo: 0);
    final irr1 = day(c.sowingDate).add(const Duration(days: 22));
    final irr2 = day(c.sowingDate).add(const Duration(days: 50));

    test('a late irrigation moves the next ones by the same number of days', () {
      final d = dash(c, [did(c, 'irrigation', 'irr_1', irr1.add(const Duration(days: 6)))]);
      expect(step(d.irrigations, 'irr_2').dueDate, irr2.add(const Duration(days: 6)));
      expect(step(d.irrigations, 'irr_2').shiftDays, 6);
      expect(step(d.irrigations, 'irr_2').toJson('en', now)['moved_by_days'], 6);
    });

    test('an early irrigation brings the next ones forward', () {
      final d = dash(c, [did(c, 'irrigation', 'irr_1', irr1.subtract(const Duration(days: 4)))]);
      expect(step(d.irrigations, 'irr_2').dueDate, irr2.subtract(const Duration(days: 4)));
    });

    test('the shift is capped', () {
      final d = dash(c, [did(c, 'irrigation', 'irr_1', irr1.add(const Duration(days: 40)))]);
      expect(step(d.irrigations, 'irr_2').shiftDays, kMaxScheduleShiftDays);
    });

    test('fertiliser given "with" an irrigation follows that irrigation', () {
      final late = irr1.add(const Duration(days: 6));
      final d = dash(c, [did(c, 'irrigation', 'irr_1', late)]);
      expect(step(d.nutrients, 'nut_2').dueDate, late);
      expect(step(d.nutrients, 'nut_3').dueDate, irr2.add(const Duration(days: 6)));
    });

    test('nothing logged: the calendar dates stand', () {
      final d = dash(c);
      expect(step(d.irrigations, 'irr_2').dueDate, irr2);
      expect(step(d.irrigations, 'irr_2').shiftDays, 0);
    });
  });

  group('deadline reminders (phone and FCM, same ids)', () {
    test('the day before: green heads-up for irrigation and fertiliser', () {
      // (The basal dose, missed at sowing, has its own "do it with the next dose" note.)
      final r = taskReminders(dash(crop('Wheat', daysAgo: 21)), now).where((a) => !a.id.endsWith('_merged')).toList();
      expect(r.map((a) => a.id), containsAll(['irrigation_irr_1_aaaa1111_soon', 'fertilizer_nut_2_aaaa1111_soon']));
      expect(r.every((a) => a.severity == AlertSeverity.green), isTrue);
      expect(r.firstWhere((a) => a.type == 'fertilizer').messageOf('ur'), contains('یوریا'));
    });

    test('on the day: amber reminders with the dose', () {
      final r = taskReminders(dash(crop('Wheat', daysAgo: 22)), now).where((a) => !a.id.endsWith('_merged')).toList();
      expect(r.map((a) => a.id), ['irrigation_irr_1_aaaa1111', 'fertilizer_nut_2_aaaa1111']);
      expect(r.every((a) => a.severity == AlertSeverity.amber), isTrue);
    });

    test('not logged: "late" wording, and a fresh nudge every 3 days', () {
      final two = taskReminders(dash(crop('Wheat', daysAgo: 24)), now).first;
      expect(two.id, 'irrigation_irr_1_aaaa1111');
      expect(two.titleOf('en'), contains('2 days late'));
      expect(taskReminders(dash(crop('Wheat', daysAgo: 26)), now).first.id, 'irrigation_irr_1_aaaa1111_late1');
      expect(taskReminders(dash(crop('Wheat', daysAgo: 29)), now).first.id, 'irrigation_irr_1_aaaa1111_late2');
    });

    test('logging a step clears every reminder id it can have', () {
      final ids = reminderIdsFor('fertilizer', 'nut_2', 'aaaa1111-crop');
      expect(ids, containsAll(['fertilizer_nut_2_aaaa1111', 'fertilizer_nut_2_aaaa1111_soon', 'fertilizer_nut_2_aaaa1111_late3']));
      final c = crop('Wheat', daysAgo: 22);
      final logged = dash(c, [did(c, 'fertilizer', 'nut_2', now)]);
      expect(taskReminders(logged, now).where((a) => a.type == 'fertilizer' && a.id.contains('nut_2')), isEmpty);
    });

    test('harvest: window open once, then weekly when past due', () {
      expect(harvestReminders(dash(crop('Wheat', daysAgo: 150)), now).single.id, 'harvest_open_aaaa1111');
      final late = harvestReminders(dash(crop('Wheat', daysAgo: 175)), now).single;
      expect(late.id, 'harvest_overdue_aaaa1111_1');
      expect(late.severity, AlertSeverity.amber);
      expect(harvestReminders(dash(crop('Wheat', daysAgo: 60)), now), isEmpty);
    });

    test('reminders are notification candidates and their push types are routed', () {
      final ids = notificationCandidates([dash(crop('Wheat', daysAgo: 22))], const [], now).map((a) => a.id);
      expect(ids, containsAll(['irrigation_irr_1_aaaa1111', 'fertilizer_nut_2_aaaa1111']));
      expect(cropAdvisoryPushTypes, containsAll(['fertilizer_reminder', 'harvest_reminder']));
      expect(pushTypeFor('fertilizer'), 'fertilizer_reminder');
      expect(pushTypeFor('harvest'), 'harvest_reminder');
    });

    test('every crop gets reminders on its own dates', () {
      for (final spec in cal.crops.values) {
        final first = spec.irrigations.first.day;
        final c = crop(spec.appCrop, daysAgo: first, id: '${spec.key}-crop-id');
        expect(irrigationAlerts(dash(c), now), isNotEmpty, reason: spec.key);
      }
    });
  });

  group('in-app check-in', () {
    test('asks about unlogged past-due steps, most overdue first', () {
      final c = crop('Wheat', daysAgo: 27); // irr_1 / nut_2 5 days late
      final asks = pendingCheckIns([dash(c)], now);
      expect(asks.map((a) => a.task.step.id), containsAll(['irr_1', 'nut_2']));
      expect(asks.first.task.lateDays(now), 5);
      // Both got today as their new date (missed deadline: 5 days > 3).
      expect(asks.first.task.dueDate, day(now));
    });

    test('logging the late irrigation today also settles its fertiliser date', () {
      final c = crop('Wheat', daysAgo: 27);
      final asks = pendingCheckIns([dash(c, [did(c, 'irrigation', 'irr_1', now)])], now);
      expect(asks, isEmpty);
    });

    test('a crop added late: its earlier steps are asked about once, never renewed on their own', () {
      final c = crop('Wheat', daysAgo: 27, addedDaysAgo: 0);
      final d = dash(c);
      final irr1 = step(d.irrigations, 'irr_1');
      expect(irr1.state, TaskState.missed);
      expect(irr1.closedReason, 'before_tracking');
      final asks = pendingCheckIns([d], now);
      expect(asks.map((a) => a.task.step.id), contains('irr_1'));
      expect(asks.every((a) => a.once), isTrue);
    });

    test('only the given crop, and nothing for a crop on schedule', () {
      final late = crop('Wheat', daysAgo: 27);
      final fine = crop('Cotton', daysAgo: 0, id: 'bbbb2222-crop'); // basal dose due today, not late
      expect(pendingCheckIns([dash(late), dash(fine)], now, cropId: 'bbbb2222-crop'), isEmpty);
    });
  });

  group('ZaraiDost knows every crop', () {
    Map<String, dynamic> ctxOf(List<Crop> crops) => {
      'crops': [for (final c in crops) dash(c).toContext('ur', now)],
    };

    test('"what should I do today" walks through all crops', () {
      final m = OfflineDost.answer(
        'آج میرے کھیتوں میں کیا کام کرنا ہے؟',
        ctxOf([crop('Wheat', daysAgo: 27), crop('Cotton', daysAgo: 29, id: 'bbbb2222-crop')]),
        'ur',
      );
      expect(m.text, tr('dost_off_today'));
      final all = m.keyPoints.join('\n');
      expect(all, contains('گندم'));
      expect(all, contains('کپاس'));
    });

    test('a question naming a non-focused crop answers from that crop', () {
      final cotton = crop('Cotton', daysAgo: 29, id: 'bbbb2222-crop');
      final m = OfflineDost.answer('کپاس کو پانی کب لگاؤں', ctxOf([crop('Wheat', daysAgo: 27), cotton]), 'ur');
      expect(m.text, contains(dateOnly(day(cotton.sowingDate).add(const Duration(days: 30)))));
    });

    test('a crop the farmer does not grow is not answered from another crop', () {
      final wheat = crop('Wheat', daysAgo: 27);
      final m = OfflineDost.answer('کپاس کو پانی کب لگاؤں', ctxOf([wheat]), 'ur');
      expect(m.text, isNot(contains(dateOnly(day(wheat.sowingDate).add(const Duration(days: 22))))));
    });
  });
}
