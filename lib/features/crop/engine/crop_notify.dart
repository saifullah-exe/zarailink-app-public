/// Which Module 3 alerts become phone notifications, and when.
///
/// Pure Dart (no Flutter, no I/O) so it is unit tested. The rules are the
/// same as the backend's push rules (module3_crop_advisory_backend.md §4), so
/// the on-device notifications and the FCM pushes behave alike:
/// - never an alert the farmer dismissed, or one already notified (same id,
///   whether shown by this phone or pushed by the server);
/// - no amber / green between 21:00 and 06:00; red is always sent;
/// - at most 3 a day (red does not count against the cap), highest first.
library;

import 'dart:math' as math;

import '../models/crop_models.dart';
import 'crop_engine.dart';

const kMaxNotificationsPerDay = 3;
const kQuietFromHour = 21;
const kQuietToHour = 6;

/// Ledger entries older than this are dropped (alert ids carry their date).
const kLedgerDays = 30;

/// One notified alert, kept so it is never shown twice (by this phone or by
/// an FCM push with the same `alert_id`).
class Notified {
  final DateTime at;
  final AlertSeverity severity;
  const Notified(this.at, this.severity);

  factory Notified.fromJson(Map<String, dynamic> j) =>
      Notified(DateTime.tryParse('${j['at']}') ?? DateTime.now(), severityFrom(j['severity'] as String?));

  Map<String, dynamic> toJson() => {'at': at.toIso8601String(), 'severity': severity.name};
}

/// FCM `data.type` for an alert type (module3_crop_advisory_backend.md §6).
/// Local notifications carry the same data, so a tap opens the same screen.
String pushTypeFor(String alertType) => switch (alertType) {
  'pest' => 'pest_alert',
  'stage' => 'crop_stage',
  'stale' => 'advisory_stale',
  'irrigation' => 'irrigation_reminder',
  'fertilizer' => 'fertilizer_reminder',
  'harvest' => 'harvest_reminder',
  _ => 'weather_alert',
};

/// The FCM-shaped `data` of a notification for [a].
Map<String, String> pushDataFor(CropAlert a) => {
  'type': pushTypeFor(a.type),
  'alert_id': a.id,
  'severity': a.severity.name,
  if (a.cropId != null) 'crop_id': a.cropId!,
};

bool isQuietHour(DateTime now) => now.hour >= kQuietFromHour || now.hour < kQuietToHour;

/// An overdue step is reminded again every this many days until it is
/// logged or becomes "missed".
const kNudgeEveryDays = 3;

String _cropKey(String cropId) => cropId.substring(0, math.min(8, cropId.length));

/// Id of the reminder for [stepId] of [cropId] (backend jobs 4.5 / 4.6):
/// `<kind>_<step>_<crop key>` plus `_soon` (the day before), `_postponed`
/// (rain), or `_late<n>` (the n-th nudge while overdue).
String taskAlertId(String kind, String stepId, String cropId, {String suffix = ''}) =>
    '${kind}_${stepId}_${_cropKey(cropId)}$suffix';

/// Id of the irrigation reminder for [stepId] of [cropId] (backend job 4.5).
String irrigationAlertId(String stepId, String cropId, {bool postponed = false}) =>
    taskAlertId('irrigation', stepId, cropId, suffix: postponed ? '_postponed' : '');

/// Every reminder id a step can have, so logging it clears all of them.
List<String> reminderIdsFor(String kind, String stepId, String cropId) => [
  for (final sfx in ['', '_soon', '_postponed', for (var n = 1; n <= 4; n++) '_late$n'])
    taskAlertId(kind, stepId, cropId, suffix: sfx),
];

/// Irrigation and fertiliser reminders for the next open step of each kind
/// (backend jobs 4.5 and 4.6): green the day before, amber on the due date,
/// amber again every [kNudgeEveryDays] while overdue (the farmer has not
/// logged it), and a green "postponed: rain" note when FR3.2 holds watering
/// back. Fertiliser is never postponed for rain.
List<CropAlert> taskReminders(CropDashboard d, DateTime now) {
  if (!d.crop.isActive) return const [];
  return [
    ?_reminder(d, d.nextIrrigation, now),
    ?_reminder(d, nextTask(d.nutrients), now),
  ];
}

/// Irrigation reminders only (backend job 4.5).
List<CropAlert> irrigationAlerts(CropDashboard d, DateTime now) =>
    taskReminders(d, now).where((a) => a.type == 'irrigation').toList();

CropAlert? _reminder(CropDashboard d, CropTask? t, DateTime now) {
  if (t == null) return null;
  final days = t.daysFrom(now);
  final soon = t.state != TaskState.postponed && days == 1;
  if (!t.isOpen && !soon) return null;
  // "Due" spans ±3 days; remind the day before and from the due date on.
  if (t.state == TaskState.due && days > 1) return null;
  final irrigation = t.kind == TaskKind.irrigation;
  final kind = irrigation ? 'irrigation' : 'fertilizer';
  final cropEn = d.spec?.name.en ?? d.crop.cropType;
  final cropUr = d.spec?.name.ur ?? d.crop.cropType;
  final step = t.step.name;
  final dose = t.step.detail;
  final late = -days;
  final postponed = t.state == TaskState.postponed;
  final mm = (t.rainMm ?? 0).round();
  // Late = past its date and not logged, whether still inside the ±3 day
  // "due" window or already "overdue".
  final isLate = !postponed && days < 0;
  final nudge = isLate ? late ~/ kNudgeEveryDays : 0;
  final suffix = soon ? '_soon' : (postponed ? '_postponed' : (nudge > 0 ? '_late$nudge' : ''));
  final doEn = irrigation ? 'Water the field' : 'Apply it';
  final doUr = irrigation ? 'کھیت کو پانی لگائیں' : 'کھاد ڈالیں';
  final Map<String, String> title, message;
  if (postponed) {
    title = {'en': '$cropEn: irrigation postponed', 'ur': '$cropUr: پانی ابھی نہ لگائیں'};
    message = t.postponeReason == 'rain_last48'
        ? {
            'en': 'About $mm mm of rain fell in the last two days. Skip ${step.en} for now.',
            'ur': 'پچھلے دو دن میں تقریباً $mm ملی میٹر بارش ہوئی۔ ابھی ${step.ur} نہ لگائیں۔',
          }
        : {
            'en': 'About $mm mm of rain is expected within a day. Skip ${step.en} and save water.',
            'ur': 'ایک دن میں تقریباً $mm ملی میٹر بارش متوقع ہے۔ ${step.ur} نہ لگائیں، پانی بچائیں۔',
          };
  } else if (soon) {
    title = {'en': '$cropEn: ${step.en} tomorrow', 'ur': '$cropUr: کل ${step.ur} کا دن ہے'};
    message = {
      'en': 'Get ready for tomorrow.${dose == null ? '' : ' ${dose.en}'}',
      'ur': 'کل کے لیے تیاری کر لیں۔${dose == null ? '' : ' ${dose.ur}'}',
    };
  } else if (isLate) {
    title = {'en': '$cropEn: ${step.en} is $late days late', 'ur': '$cropUr: ${step.ur} میں $late دن کی تاخیر'};
    message = {
      'en':
          '$doEn as soon as you can, then mark it done in the app. If you already did, mark it done so the next dates are set correctly.',
      'ur':
          'جلد از جلد $doUr، پھر ایپ میں "کام ہو گیا" دبائیں۔ اگر پہلے کر چکے ہیں تو بھی درج کریں تاکہ اگلی تاریخیں درست ہو جائیں۔',
    };
  } else {
    title = {'en': '$cropEn: ${step.en} is due today', 'ur': '$cropUr: آج ${step.ur} کا دن ہے'};
    message = {
      'en': '$doEn and mark it done in the app.${dose == null ? '' : ' ${dose.en}'}',
      'ur': '$doUr اور ایپ میں "کام ہو گیا" دبائیں۔${dose == null ? '' : ' ${dose.ur}'}',
    };
  }
  return CropAlert(
    id: taskAlertId(kind, t.step.id, d.crop.id, suffix: suffix),
    cropId: d.crop.id,
    type: kind,
    severity: postponed || soon ? AlertSeverity.green : AlertSeverity.amber,
    title: title,
    message: message,
    createdAt: now,
    validUntil: day(now).add(const Duration(days: 1)),
  );
}

/// Harvest reminders (backend job 4.7): green once when the harvest window
/// opens, amber weekly once the crop is past its longest duration and still
/// not marked harvested.
List<CropAlert> harvestReminders(CropDashboard d, DateTime now) {
  final st = d.stage;
  final spec = d.spec;
  if (!d.crop.isActive || st == null || spec == null || !st.harvestDue) return const [];
  final key = _cropKey(d.crop.id);
  final cropEn = spec.name.en, cropUr = spec.name.ur;
  if (st.overdue) {
    final week = (st.day - spec.durationMax) ~/ 7;
    return [
      CropAlert(
        id: 'harvest_overdue_${key}_$week',
        cropId: d.crop.id,
        type: 'harvest',
        severity: AlertSeverity.amber,
        title: {'en': '$cropEn: past harvest time', 'ur': '$cropUr: کٹائی کا وقت گزر رہا ہے'},
        message: {
          'en':
              'Day ${st.day} of ${spec.durationMax}. Harvest soon. If you already have, tap "Mark harvested" so reminders stop.',
          'ur':
              'بوائی کو ${st.day} دن ہو گئے (مدت ${spec.durationMax} دن)۔ جلد کٹائی کریں۔ اگر کٹائی ہو چکی ہے تو "کٹائی ہو گئی" دبائیں تاکہ یاد دہانیاں بند ہوں۔',
        },
        createdAt: now,
        validUntil: day(now).add(const Duration(days: 7)),
      ),
    ];
  }
  return [
    CropAlert(
      id: 'harvest_open_$key',
      cropId: d.crop.id,
      type: 'harvest',
      severity: AlertSeverity.green,
      title: {'en': '$cropEn: harvest window is open', 'ur': '$cropUr: کٹائی کا وقت شروع'},
      message: {
        'en':
            'Your crop has reached harvest age. Check that it is ready, avoid cutting before rain, then mark it harvested.',
        'ur': 'فصل کٹائی کی عمر کو پہنچ گئی ہے۔ دیکھیں کہ تیار ہے، بارش سے پہلے کٹائی سے بچیں، پھر "کٹائی ہو گئی" دبائیں۔',
      },
      createdAt: now,
      validUntil: day(now).add(const Duration(days: 3)),
    ),
  ];
}

/// Everything that could be notified right now: each active crop's alerts
/// and irrigation reminder, plus area-wide alerts when there is no active
/// crop (as the backend does). A weather event shown for several crops is
/// notified once.
List<CropAlert> notificationCandidates(
  List<CropDashboard> dashboards,
  List<CropAlert> areaAlerts,
  DateTime now,
) {
  final active = dashboards.where((d) => d.crop.isActive).toList();
  final all = <CropAlert>[
    for (final d in active) ...[...d.alerts, ?d.stale, ...taskReminders(d, now), ...harvestReminders(d, now)],
    if (active.isEmpty) ...areaAlerts,
  ];
  final seenEvents = <String>{};
  final out = <CropAlert>[];
  for (final a in sortAlerts(all)) {
    // Weather ids are <type>_<date>_<crop key>: one notification per event.
    final isWeather = pushTypeFor(a.type) == 'weather_alert' && a.source == 'local';
    final event = isWeather ? a.id.substring(0, a.id.lastIndexOf('_')) : a.id;
    if (seenEvents.add(event)) out.add(a);
  }
  return out;
}

/// The alerts to notify now, highest severity first.
///
/// [ledger]: alert id → when it was notified (by this phone or by an FCM
/// push). [dismissed]: ids the farmer dismissed in the app.
List<CropAlert> pickNotifications(
  List<CropAlert> candidates, {
  required Map<String, Notified> ledger,
  required Set<String> dismissed,
  required DateTime now,
}) {
  final today = day(now);
  var sentToday = ledger.values.where((n) => !n.at.isBefore(today) && n.severity != AlertSeverity.red).length;
  final out = <CropAlert>[];
  for (final a in sortAlerts(candidates)) {
    if (ledger.containsKey(a.id) || dismissed.contains(a.id)) continue;
    if (a.validUntil != null && a.validUntil!.isBefore(now)) continue;
    final red = a.severity == AlertSeverity.red;
    if (!red) {
      if (isQuietHour(now)) continue;
      if (sentToday >= kMaxNotificationsPerDay) continue;
      sentToday++;
    }
    out.add(a);
  }
  return out;
}

/// Ledger without entries older than [kLedgerDays].
Map<String, Notified> pruneLedger(Map<String, Notified> ledger, DateTime now) {
  final cutoff = now.subtract(const Duration(days: kLedgerDays));
  return {
    for (final e in ledger.entries)
      if (e.value.at.isAfter(cutoff)) e.key: e.value,
  };
}
