import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:zarailink_app/features/crop/engine/crop_engine.dart';
import 'package:zarailink_app/features/crop/engine/crop_notify.dart';
import 'package:zarailink_app/features/crop/models/crop_calendar.dart';
import 'package:zarailink_app/features/crop/models/crop_models.dart';
import 'package:zarailink_app/features/notifications/push_service.dart' show cropAdvisoryPushTypes;

// On-device crop alert notifications: which alerts are shown, and the rules
// shared with the backend's FCM pushes (module3_crop_advisory_backend.md §4).

late CropCalendar cal;
final now = DateTime(2026, 11, 18, 10); // a Wednesday morning, not quiet hours

/// Wheat whose first irrigation (day 22) is [dueInDays] from [now]. Created
/// today, so it is not stale.
Crop wheat({int dueInDays = 0, String id = 'aaaa1111-crop'}) => Crop(
  id: id,
  cropType: 'Wheat',
  sowingDate: day(now).subtract(Duration(days: 22 - dueInDays)),
  createdAt: now,
  updatedAt: now,
);

WeatherOutlook wx({double rainNext24 = 0, double? tMin = 12}) => WeatherOutlook(
  nowWall: now,
  ageHours: 1,
  rainNext24: rainNext24,
  rainLast48: 0,
  maxRain24InWindow: rainNext24,
  tMinWindow: tMin,
  tMaxWindow: 24,
  windMaxWindow: 10,
  rainLast14: 10,
  tMaxMean14: 25,
  days: const [],
);

CropDashboard dash(Crop c, {WeatherOutlook? weather}) =>
    buildDashboard(crop: c, calendar: cal, actions: const [], now: now, weather: weather);

CropAlert alert(String id, AlertSeverity s, {String type = 'pest', String? cropId = 'aaaa1111-crop'}) =>
    CropAlert(
      id: id,
      cropId: cropId,
      type: type,
      severity: s,
      title: const {'en': 't', 'ur': 't'},
      message: const {'en': 'm', 'ur': 'm'},
      createdAt: now,
    );

void main() {
  setUpAll(() {
    cal = CropCalendar.fromJson(
      jsonDecode(File('assets/crop_advisory/crop_calendar.json').readAsStringSync()) as Map<String, dynamic>,
    );
  });

  group('irrigation reminders (backend job 4.5)', () {
    test('due today: amber reminder with the backend id', () {
      final a = irrigationAlerts(dash(wheat()), now);
      expect(a, hasLength(1));
      expect(a.single.id, 'irrigation_irr_1_aaaa1111');
      expect(a.single.severity, AlertSeverity.amber);
      expect(a.single.type, 'irrigation');
      expect(a.single.titleOf('ur'), isNotEmpty);
    });

    test('not reminded before the due date, even inside the ±3 day window', () {
      expect(irrigationAlerts(dash(wheat(dueInDays: 2)), now), isEmpty);
    });

    test('rain expected (FR3.2): green "postponed" note with its own id', () {
      final a = irrigationAlerts(dash(wheat(), weather: wx(rainNext24: 12)), now);
      expect(a.single.id, 'irrigation_irr_1_aaaa1111_postponed');
      expect(a.single.severity, AlertSeverity.green);
      expect(a.single.messageOf('en'), contains('12 mm'));
    });

    test('done irrigation: no reminder', () {
      final c = wheat();
      final d = buildDashboard(
        crop: c,
        calendar: cal,
        now: now,
        actions: [CropAction(id: 'x', cropId: c.id, type: 'irrigation', stepId: 'irr_1', completedAt: now)],
      );
      expect(irrigationAlerts(d, now), isEmpty);
    });
  });

  group('candidates', () {
    test('one frost notification for two crops, area alerts only with no active crop', () {
      final cold = wx(tMin: 1);
      final a = wheat(id: 'aaaa1111-crop'), b = wheat(id: 'bbbb2222-crop', dueInDays: 5);
      final area = weatherAlerts(cold, cal.alerts);
      final c = notificationCandidates([dash(a, weather: cold), dash(b, weather: cold)], area, now);
      expect(c.where((x) => x.type == 'frost'), hasLength(1));
      expect(c.any((x) => x.id.endsWith('_all')), isFalse);

      final none = notificationCandidates(const [], area, now);
      expect(none.where((x) => x.type == 'frost').single.id, endsWith('_all'));
    });
  });

  group('pickNotifications (same rules as the FCM pushes)', () {
    test('skips alerts already notified (by the phone or a push) and dismissed ones', () {
      final p = pickNotifications(
        [alert('a', AlertSeverity.amber), alert('b', AlertSeverity.amber), alert('c', AlertSeverity.amber)],
        ledger: {'a': Notified(now.subtract(const Duration(days: 2)), AlertSeverity.amber)},
        dismissed: {'b'},
        now: now,
      );
      expect(p.map((x) => x.id), ['c']);
    });

    test('quiet hours 21:00–06:00: only red goes out', () {
      for (final h in [21, 23, 2, 5]) {
        final p = pickNotifications(
          [alert('r', AlertSeverity.red), alert('a', AlertSeverity.amber), alert('g', AlertSeverity.green)],
          ledger: const {},
          dismissed: const {},
          now: DateTime(2026, 11, 18, h),
        );
        expect(p.map((x) => x.id), ['r'], reason: 'hour $h');
      }
      expect(isQuietHour(DateTime(2026, 11, 18, 6)), isFalse);
      expect(isQuietHour(DateTime(2026, 11, 18, 20, 59)), isFalse);
    });

    test('at most 3 a day, highest severity first; red is not capped', () {
      final today = {
        'x1': Notified(now.subtract(const Duration(hours: 3)), AlertSeverity.amber),
        'x2': Notified(now.subtract(const Duration(hours: 2)), AlertSeverity.red),
        'old': Notified(now.subtract(const Duration(days: 1)), AlertSeverity.amber),
      };
      final p = pickNotifications(
        [
          alert('g1', AlertSeverity.green),
          alert('a1', AlertSeverity.amber),
          alert('a2', AlertSeverity.amber),
          alert('r1', AlertSeverity.red),
          alert('a3', AlertSeverity.amber),
        ],
        ledger: today,
        dismissed: const {},
        now: now,
      );
      // 1 amber already today (red and yesterday's don't count): 2 more + red.
      expect(p.map((x) => x.id), ['r1', 'a1', 'a2']);
    });

    test('expired alerts are not notified', () {
      final old = CropAlert(
        id: 'e',
        type: 'pest',
        severity: AlertSeverity.amber,
        title: const {'en': 't'},
        message: const {'en': 'm'},
        createdAt: now.subtract(const Duration(days: 2)),
        validUntil: now.subtract(const Duration(hours: 1)),
      );
      expect(pickNotifications([old], ledger: const {}, dismissed: const {}, now: now), isEmpty);
    });

    test('ledger keeps 30 days', () {
      final l = pruneLedger({
        'new': Notified(now.subtract(const Duration(days: 3)), AlertSeverity.amber),
        'old': Notified(now.subtract(const Duration(days: 40)), AlertSeverity.red),
      }, now);
      expect(l.keys, ['new']);
    });
  });

  test('tap data has the FCM shape, so a tap opens the same screen as a push', () {
    for (final t in ['rain', 'frost', 'heat', 'wind', 'dry', 'pest', 'stage', 'stale', 'irrigation']) {
      final d = pushDataFor(alert('id_$t', AlertSeverity.amber, type: t));
      expect(cropAdvisoryPushTypes, contains(d['type']), reason: t);
      expect(d['alert_id'], 'id_$t');
      expect(d['crop_id'], 'aaaa1111-crop');
    }
    expect(pushDataFor(alert('w', AlertSeverity.red, type: 'frost', cropId: null)).containsKey('crop_id'), isFalse);
  });
}
