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
  'spray' || 'care' || 'check' => 'protection_reminder',
  'soil' => 'soil_reminder',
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

/// The reminder kind (alert type / id prefix) of a step kind.
String reminderKind(TaskKind k) => switch (k) {
  TaskKind.irrigation => 'irrigation',
  TaskKind.nutrient => 'fertilizer',
  TaskKind.spray => 'spray',
  TaskKind.care => 'care',
  TaskKind.check => 'check',
  TaskKind.soil => 'soil',
};

/// The reminder kind of a logged `crop_actions` row, or null.
String? reminderKindOfAction(String actionType, String? stepId) {
  if (stepId == null) return null;
  if (stepId.startsWith('soil_')) return 'soil';
  return switch (actionType) {
    'irrigation' => 'irrigation',
    'fertilizer' => 'fertilizer',
    'pesticide' => 'spray',
    'treatment' => 'care',
    'disease_check' => 'check',
    _ => null,
  };
}

const _suffixes = ['', '_soon', '_postponed', '_merged', '_closed'];

/// Every reminder id a step can have, so logging it clears all of them
/// ([moves]: dates the farmer moved it to).
List<String> reminderIdsFor(String kind, String stepId, String cropId, {List<DateTime> moves = const []}) => [
  for (final m in ['', for (final d in moves) '_m${_ymdKey(d)}'])
    for (final sfx in [..._suffixes, for (var n = 1; n <= 6; n++) '_late$n'])
      taskAlertId(kind, stepId, cropId, suffix: '$m$sfx'),
];

String _ymdKey(DateTime d) =>
    '${d.year}${d.month.toString().padLeft(2, '0')}${d.day.toString().padLeft(2, '0')}';

/// Soil steps are nudged weekly, the rest every [kNudgeEveryDays].
int _nudgeEvery(TaskKind k) => k == TaskKind.soil ? 7 : kNudgeEveryDays;

/// Irrigation and fertiliser reminders for the next open step of each kind
/// (backend jobs 4.5 and 4.6): green the day before, amber on the due date,
/// amber again every [kNudgeEveryDays] while overdue (the farmer has not
/// logged it), and a green "postponed: rain" note when FR3.2 holds watering
/// back. Fertiliser is never postponed for rain.
///
/// Sprays, field work, checks and soil steps are reminded the same way, each
/// open one, and a step folded into the next one or closed as too late gets
/// one note saying so: nothing goes quiet without the farmer being told.
List<CropAlert> taskReminders(CropDashboard d, DateTime now) {
  if (!d.crop.isActive) return const [];
  return [
    ?_reminder(d, d.nextIrrigation, now),
    ?_reminder(d, nextTask(d.nutrients), now),
    for (final t in [...d.protection, ...d.soil]) ?_reminder(d, t, now),
    for (final t in d.allTasks) ?_foldedOrClosed(d, t, now),
  ];
}

/// One note when a step stops having its own date: folded into the next
/// step (do them together), or too late / too close to harvest.
CropAlert? _foldedOrClosed(CropDashboard d, CropTask t, DateTime now) {
  if (t.state != TaskState.missed) return null;
  final kind = reminderKind(t.kind);
  final cropEn = d.spec?.name.en ?? d.crop.cropType;
  final cropUr = d.spec?.name.ur ?? d.crop.cropType;
  final step = t.step.name;
  final target = t.mergedInto;
  if (target != null) {
    // Only while the step it joined is still ahead (within a week).
    final days = t.daysFrom(now);
    if (days < -3 || days > 7) return null;
    final on = _onDay(t.dueDate, now);
    return CropAlert(
      id: taskAlertId(kind, t.step.id, d.crop.id, suffix: '_merged'),
      cropId: d.crop.id,
      type: kind,
      severity: AlertSeverity.amber,
      title: {'en': '$cropEn: ${step.en} was missed', 'ur': '$cropUr: ${step.ur} رہ گیا'},
      message: {
        'en':
            'Its time has passed and the next one is due, so do it together with ${target.name.en} ${on['en']}. Do not do it twice. If you already did it, mark it done.',
        'ur':
            'اس کا وقت گزر گیا اور اگلا کام آ گیا ہے، اس لیے اسے ${target.name.ur} کے ساتھ ${on['ur']} کریں۔ دو بار نہ کریں۔ اگر کر چکے ہیں تو ایپ میں "کام ہو گیا" دبائیں۔',
      },
      createdAt: now,
      validUntil: day(now).add(const Duration(days: 1)),
    );
  }
  if (t.closedReason == 'too_late' || t.closedReason == 'phi') {
    if (day(now).difference(day(t.plannedDue)).inDays > 14) return null;
    final phi = t.closedReason == 'phi';
    return CropAlert(
      id: taskAlertId(kind, t.step.id, d.crop.id, suffix: '_closed'),
      cropId: d.crop.id,
      type: kind,
      severity: AlertSeverity.green,
      title: phi
          ? {'en': '$cropEn: do not spray now', 'ur': '$cropUr: اب سپرے نہ کریں'}
          : {'en': '$cropEn: too late for ${step.en}', 'ur': '$cropUr: ${step.ur} کا وقت نکل گیا'},
      message: phi
          ? {
              'en': '${step.en}: harvest is too close for this medicine\'s waiting time. Do not spray it; ask ZaraiDost what is safe now.',
              'ur': '${step.ur}: اس دوا کے انتظار کے وقت کے لحاظ سے کٹائی بہت قریب ہے۔ یہ سپرے نہ کریں؛ زرعی دوست سے پوچھیں کہ اب کیا محفوظ ہے۔',
            }
          : {
              'en': 'It no longer helps the crop this season. Follow the next steps in the plan.',
              'ur': 'اس سیزن میں اب اس کا فائدہ نہیں۔ منصوبے کے اگلے کام کریں۔',
            },
      createdAt: now,
      validUntil: day(now).add(const Duration(days: 1)),
    );
  }
  return null;
}

/// Irrigation reminders only (backend job 4.5).
List<CropAlert> irrigationAlerts(CropDashboard d, DateTime now) =>
    taskReminders(d, now).where((a) => a.type == 'irrigation').toList();

const _monthsEn = ['Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun', 'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec'];
const _monthsUr = ['جنوری', 'فروری', 'مارچ', 'اپریل', 'مئی', 'جون', 'جولائی', 'اگست', 'ستمبر', 'اکتوبر', 'نومبر', 'دسمبر'];

/// "today", "tomorrow" or "on 12 Dec" for a notification.
Map<String, String> _onDay(DateTime date, DateTime now) {
  final n = day(date).difference(day(now)).inDays;
  if (n == 0) return {'en': 'today', 'ur': 'آج'};
  if (n == 1) return {'en': 'tomorrow', 'ur': 'کل'};
  return {'en': 'on ${date.day} ${_monthsEn[date.month - 1]}', 'ur': '${date.day} ${_monthsUr[date.month - 1]} کو'};
}

CropAlert? _reminder(CropDashboard d, CropTask? t, DateTime now) {
  if (t == null) return null;
  final days = t.daysFrom(now);
  final soon = t.state != TaskState.postponed && days == 1 && !t.missedDeadline;
  if (!t.isOpen && !soon) return null;
  // "Due" spans ±3 days; remind the day before and from the due date on.
  if (t.state == TaskState.due && days > 1) return null;
  final irrigation = t.kind == TaskKind.irrigation;
  final kind = reminderKind(t.kind);
  final cropEn = d.spec?.name.en ?? d.crop.cropType;
  final cropUr = d.spec?.name.ur ?? d.crop.cropType;
  final step = t.step.name;
  final dose = t.step.detail;
  final postponed = t.state == TaskState.postponed;
  final mm = (t.rainMm ?? 0).round();
  // Late = past its (planned) date and not logged, whether still inside the
  // ±3 day "due" window or already past its deadline (and given a new date).
  final late = t.lateDays(now);
  final isLate = !postponed && late > 0;
  final nudge = isLate ? late ~/ _nudgeEvery(t.kind) : 0;
  // A step the farmer moved gets fresh ids for its new date.
  final moved = t.movedReason != null ? '_m${_ymdKey(t.plannedDue)}' : '';
  final suffix = moved + (soon ? '_soon' : (postponed ? '_postponed' : (nudge > 0 ? '_late$nudge' : '')));
  final (doEn, doUr) = switch (t.kind) {
    TaskKind.irrigation => ('Water the field', 'کھیت کو پانی لگائیں'),
    TaskKind.nutrient => ('Apply it', 'کھاد ڈالیں'),
    TaskKind.spray => ('Spray it on a calm, dry morning or evening', 'پرسکون اور خشک صبح یا شام کو سپرے کریں'),
    TaskKind.care => ('Do it', 'یہ کام کریں'),
    TaskKind.check => ('Scan a leaf', 'پتا اسکین کریں'),
    TaskKind.soil => ('Do it', 'یہ کام کریں'),
  };
  final on = _onDay(t.dueDate, now);
  final by = _onDay(t.deadline, now);
  final Map<String, String> title, message;
  if (postponed && !irrigation) {
    final spray = t.kind == TaskKind.spray;
    title = spray
        ? {'en': '$cropEn: spray postponed', 'ur': '$cropUr: سپرے ابھی نہ کریں'}
        : {'en': '$cropEn: fertiliser postponed', 'ur': '$cropUr: کھاد ابھی نہ ڈالیں'};
    final why = switch (t.postponeReason) {
      'wind' => {'en': 'Strong wind (about $mm km/h) would blow the spray away.', 'ur': 'تیز ہوا (تقریباً $mm کلومیٹر فی گھنٹہ) سپرے اڑا دے گی۔'},
      'waterlogged' => {'en': 'About $mm mm of rain fell in two days; the field is too wet.', 'ur': 'دو دن میں تقریباً $mm ملی میٹر بارش ہوئی؛ کھیت بہت گیلا ہے۔'},
      _ => {
        'en': 'About $mm mm of rain is expected within a day and would wash it off.',
        'ur': 'ایک دن میں تقریباً $mm ملی میٹر بارش متوقع ہے جو اسے بہا لے جائے گی۔',
      },
    };
    message = {
      'en': '${why['en']} Skip ${step.en} for now. New date: ${on['en']}.',
      'ur': '${why['ur']} ابھی ${step.ur} نہ کریں۔ نئی تاریخ: ${on['ur']}۔',
    };
  } else if (postponed) {
    title = {'en': '$cropEn: irrigation postponed', 'ur': '$cropUr: پانی ابھی نہ لگائیں'};
    final next = {
      'en': ' New date: ${on['en']}.',
      'ur': ' نئی تاریخ: ${on['ur']}۔',
    };
    message = t.postponeReason == 'rain_last48'
        ? {
            'en': 'About $mm mm of rain fell in the last two days. Skip ${step.en} for now.${next['en']}',
            'ur': 'پچھلے دو دن میں تقریباً $mm ملی میٹر بارش ہوئی۔ ابھی ${step.ur} نہ لگائیں۔${next['ur']}',
          }
        : {
            'en': 'About $mm mm of rain is expected within a day. Skip ${step.en} and save water.${next['en']}',
            'ur': 'ایک دن میں تقریباً $mm ملی میٹر بارش متوقع ہے۔ ${step.ur} نہ لگائیں، پانی بچائیں۔${next['ur']}',
          };
  } else if (soon) {
    title = {'en': '$cropEn: ${step.en} tomorrow', 'ur': '$cropUr: کل ${step.ur} کا دن ہے'};
    message = {
      'en': 'Get ready for tomorrow.${dose == null ? '' : ' ${dose.en}'}',
      'ur': 'کل کے لیے تیاری کر لیں۔${dose == null ? '' : ' ${dose.ur}'}',
    };
  } else if (t.missedDeadline) {
    title = {'en': '$cropEn: ${step.en} missed its deadline', 'ur': '$cropUr: ${step.ur} کی آخری تاریخ گزر گئی'};
    message = {
      'en':
          'It was due by ${by['en']}. New date: ${on['en']}. $doEn then and mark it done; the next dates move with it. If you already did it, mark it done with the real date.',
      'ur':
          'یہ ${by['ur']} تک ہونا تھا۔ نئی تاریخ: ${on['ur']}۔ اس دن $doUr اور ایپ میں درج کریں؛ اگلی تاریخیں بھی اسی حساب سے بدل جائیں گی۔ اگر پہلے کر چکے ہیں تو اصل تاریخ کے ساتھ درج کریں۔',
    };
  } else if (isLate) {
    title = {'en': '$cropEn: ${step.en} is $late days late', 'ur': '$cropUr: ${step.ur} میں $late دن کی تاخیر'};
    message = {
      'en':
          '$doEn by ${by['en']} at the latest, then mark it done in the app. If you already did, mark it done so the next dates are set correctly.',
      'ur':
          'زیادہ سے زیادہ ${by['ur']} تک $doUr، پھر ایپ میں "کام ہو گیا" دبائیں۔ اگر پہلے کر چکے ہیں تو بھی درج کریں تاکہ اگلی تاریخیں درست ہو جائیں۔',
    };
  } else if (t.movedReason != null) {
    title = {'en': '$cropEn: ${step.en} is due today', 'ur': '$cropUr: آج ${step.ur} کا دن ہے'};
    message = {
      'en': 'This is the new date you chose. $doEn and mark it done in the app.${dose == null ? '' : ' ${dose.en}'}',
      'ur': 'یہ آپ کی چنی ہوئی نئی تاریخ ہے۔ $doUr اور ایپ میں "کام ہو گیا" دبائیں۔${dose == null ? '' : ' ${dose.ur}'}',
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
        'ur': 'فصل کٹائی کی عمر کو پہنچ گئی ہے۔ دیکھیں کہ فصل تیار ہے۔ بارش آنے والی ہو تو کٹائی بارش گزرنے تک روک لیں۔ کٹائی کے بعد "کٹائی ہو گئی" دبائیں۔',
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
