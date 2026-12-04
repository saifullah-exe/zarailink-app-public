/// Module 3 advisory engine: growth stage, irrigation and fertiliser
/// schedule, weather / pest / stage alerts, planting and harvest dates.
///
/// Pure Dart (no Flutter, no I/O) so it runs offline on the phone, is unit
/// tested, and mirrors exactly what the backend jobs do with the same
/// crop_calendar.json (see docs/module3_crop_advisory_backend.md).
library;

import 'dart:math' as math;

import '../../disease_detection/context/disease_rules.dart' show RuleEntry;
import '../../disease_detection/context/weather_data.dart';
import '../models/crop_calendar.dart';
import '../models/crop_models.dart';
import '../models/crop_protection.dart';
import 'crop_protection.dart';

// ─────────────────────────────── growth stage ───────────────────────────────

class StageStatus {
  /// Days since day 0; negative while the crop is only planned.
  final int day;
  final int stageIndex; // -1 = not started
  final StageSpec? stage;
  final StageSpec? nextStage;
  final DateTime? nextStageStart;
  final double stageProgress; // 0..1 inside the current stage
  final double seasonProgress; // 0..1 of the longest duration
  final bool planned;
  final bool harvestDue; // past the shortest duration
  final bool overdue; // past the longest duration

  const StageStatus({
    required this.day,
    required this.stageIndex,
    required this.stage,
    required this.nextStage,
    required this.nextStageStart,
    required this.stageProgress,
    required this.seasonProgress,
    required this.planned,
    required this.harvestDue,
    required this.overdue,
  });
}

StageStatus stageOf(CropSpec s, DateTime day0, DateTime today) {
  final d = day(today).difference(day(day0)).inDays;
  if (d < 0) {
    return StageStatus(
      day: d,
      stageIndex: -1,
      stage: null,
      nextStage: s.stages.first,
      nextStageStart: day(day0),
      stageProgress: 0,
      seasonProgress: 0,
      planned: true,
      harvestDue: false,
      overdue: false,
    );
  }
  var i = s.stages.indexWhere((st) => d >= st.from && d < st.to);
  if (i < 0) i = s.stages.length - 1; // past the end: stays at harvest
  final st = s.stages[i];
  final next = i + 1 < s.stages.length ? s.stages[i + 1] : null;
  final span = math.max(1, st.to - st.from);
  return StageStatus(
    day: d,
    stageIndex: i,
    stage: st,
    nextStage: next,
    nextStageStart: next == null ? null : day(day0).add(Duration(days: next.from)),
    stageProgress: ((d - st.from) / span).clamp(0.0, 1.0),
    seasonProgress: (d / s.durationMax).clamp(0.0, 1.0),
    planned: false,
    harvestDue: d >= s.durationMin,
    overdue: d > s.durationMax,
  );
}

// ─────────────────────────────── weather outlook ────────────────────────────

class DayWeather {
  final DateTime date; // local wall-clock date
  final double? tMin, tMax, windMax;
  final double rainMm;
  const DayWeather(this.date, this.tMin, this.tMax, this.rainMm, this.windMax);

  Map<String, dynamic> toJson() => {
    'date': dateOnly(date),
    't_min': tMin?.round(),
    't_max': tMax?.round(),
    'rain_mm': double.parse(rainMm.toStringAsFixed(1)),
    'wind_max_kmh': windMax?.round(),
  };
}

/// What the advisory needs from the saved hourly weather (14 past days +
/// 3 forecast days, WeatherCache).
class WeatherOutlook {
  final DateTime nowWall;
  final double ageHours;
  final double rainNext24, rainLast48, maxRain24InWindow;
  final double? tMinWindow, tMaxWindow, windMaxWindow;
  final double rainLast14;
  final double? tMaxMean14;
  final List<DayWeather> days; // today and the next two days
  final DateTime? frostAt, heatAt, windAt, heavyRainAt;

  const WeatherOutlook({
    required this.nowWall,
    required this.ageHours,
    required this.rainNext24,
    required this.rainLast48,
    required this.maxRain24InWindow,
    required this.tMinWindow,
    required this.tMaxWindow,
    required this.windMaxWindow,
    required this.rainLast14,
    required this.tMaxMean14,
    required this.days,
    this.frostAt,
    this.heatAt,
    this.windAt,
    this.heavyRainAt,
  });

  Map<String, dynamic> toJson() => {
    'age_hours': double.parse(ageHours.toStringAsFixed(1)),
    'rain_next_24h_mm': double.parse(rainNext24.toStringAsFixed(1)),
    'rain_last_48h_mm': double.parse(rainLast48.toStringAsFixed(1)),
    'rain_last_14d_mm': double.parse(rainLast14.toStringAsFixed(1)),
    'min_temp_next_48h': tMinWindow?.round(),
    'max_temp_next_48h': tMaxWindow?.round(),
    'max_wind_next_48h_kmh': windMaxWindow?.round(),
    'days': [for (final d in days) d.toJson()],
  };
}

/// Null when the saved data is too old to say anything about the coming days.
WeatherOutlook? outlookFrom(WeatherData d, {int windowHours = 48, DateTime? nowUtc, double heavyRainMm = 20}) {
  final now = d.nowWall(nowUtc);
  final n = d.times.length;
  if (n == 0) return null;
  double v(List<double?> l, int i) => (i < l.length ? l[i] : null) ?? double.nan;

  final ahead = <int>[], ahead24 = <int>[], last48 = <int>[], last14d = <int>[];
  for (var i = 0; i < n; i++) {
    final t = d.times[i];
    final dt = t.difference(now).inMinutes / 60.0;
    if (dt > 0 && dt <= windowHours) ahead.add(i);
    if (dt > 0 && dt <= 24) ahead24.add(i);
    if (dt <= 0 && dt > -48) last48.add(i);
    if (dt <= 0 && dt > -24 * 14) last14d.add(i);
  }
  if (ahead.length < 12) return null; // forecast part used up

  double sumRain(Iterable<int> idx) => idx.fold(0.0, (a, i) => a + (v(d.rain, i).isNaN ? 0 : v(d.rain, i)));
  double? extreme(Iterable<int> idx, List<double?> l, bool max) {
    double? out;
    for (final i in idx) {
      final x = v(l, i);
      if (x.isNaN) continue;
      if (out == null || (max ? x > out : x < out)) out = x;
    }
    return out;
  }

  // Wettest rolling 24 h inside the window.
  var maxRain24 = 0.0;
  DateTime? heavyAt;
  for (var k = 0; k < ahead.length; k++) {
    final start = d.times[ahead[k]];
    var s = 0.0;
    for (final j in ahead.skip(k)) {
      if (d.times[j].difference(start).inHours >= 24) break;
      final r = v(d.rain, j);
      if (!r.isNaN) s += r;
    }
    if (s > maxRain24) {
      maxRain24 = s;
      if (s >= heavyRainMm) heavyAt ??= start;
    }
  }

  DateTime? firstWhere(bool Function(int i) test) {
    for (final i in ahead) {
      if (test(i)) return d.times[i];
    }
    return null;
  }

  // Daily max temperature over the last 14 complete days.
  final byDay = <DateTime, List<int>>{};
  for (final i in last14d) {
    final t = d.times[i];
    byDay.putIfAbsent(DateTime.utc(t.year, t.month, t.day), () => []).add(i);
  }
  final tmaxes = [
    for (final idx in byDay.values)
      if (idx.length >= 18) ?extreme(idx, d.temp, true),
  ];

  final days = <DayWeather>[];
  for (var k = 0; k < 3; k++) {
    final dd = DateTime.utc(now.year, now.month, now.day + k);
    final idx = [
      for (var i = 0; i < n; i++)
        if (d.times[i].year == dd.year && d.times[i].month == dd.month && d.times[i].day == dd.day) i,
    ];
    if (idx.isEmpty) continue;
    final future = k == 0 ? idx.where((i) => !d.times[i].isBefore(now)) : idx;
    days.add(
      DayWeather(
        DateTime(dd.year, dd.month, dd.day),
        extreme(idx, d.temp, false),
        extreme(idx, d.temp, true),
        sumRain(future),
        extreme(idx, d.wind, true),
      ),
    );
  }

  return WeatherOutlook(
    nowWall: now,
    ageHours: d.ageHours(nowUtc),
    rainNext24: sumRain(ahead24),
    rainLast48: sumRain(last48),
    maxRain24InWindow: maxRain24,
    tMinWindow: extreme(ahead, d.temp, false),
    tMaxWindow: extreme(ahead, d.temp, true),
    windMaxWindow: extreme(ahead, d.wind, true),
    rainLast14: sumRain(last14d),
    tMaxMean14: tmaxes.isEmpty ? null : tmaxes.reduce((a, b) => a + b) / tmaxes.length,
    days: days,
    heavyRainAt: heavyAt,
    frostAt: firstWhere((i) => !v(d.temp, i).isNaN && v(d.temp, i) < 4),
    heatAt: firstWhere((i) => !v(d.temp, i).isNaN && v(d.temp, i) >= 40),
    windAt: firstWhere((i) => !v(d.wind, i).isNaN && v(d.wind, i) > 60),
  );
}

// ─────────────────────────────── schedule ───────────────────────────────────

/// irrigation / nutrient: from the crop calendar · spray: a medicine course
/// for a disease or pest · care: field work for it (pull out plants…) ·
/// check: scan the crop again · soil: soil test and soil-report fixes.
enum TaskKind { irrigation, nutrient, spray, care, check, soil }

/// The `crop_actions.action_type` that completes a step of [k].
String actionTypeOf(TaskKind k) => switch (k) {
  TaskKind.irrigation => 'irrigation',
  TaskKind.nutrient => 'fertilizer',
  TaskKind.spray => 'pesticide',
  TaskKind.care => 'treatment',
  TaskKind.check => 'disease_check',
  TaskKind.soil => 'fertilizer',
};

/// done: logged · due: within the due window · overdue: missed its deadline
/// and has a new date · postponed: held back by the weather, with a new date
/// · upcoming · missed: no new date of its own: folded into the next step of
/// the same kind (see [CropTask.mergedInto]), or past the last day it is any
/// use ([CropTask.closedReason]).
enum TaskState { done, due, overdue, postponed, upcoming, missed }

/// A farmer moving a step: `crop_actions` row with action_type `note`,
/// the step's `step_id`, `scheduled_for` = the new date and
/// `notes` = `reschedule:<reason>`.
const kRescheduleNote = 'reschedule:';

bool isReschedule(CropAction a) => a.type == 'note' && (a.notes ?? '').startsWith(kRescheduleNote);
String? rescheduleReason(CropAction a) => isReschedule(a) ? a.notes!.substring(kRescheduleNote.length) : null;

class CropTask {
  final StepSpec step;
  final TaskKind kind;

  /// The date to do it: the calendar date moved by earlier logged steps,
  /// then moved again when this step missed its deadline, the weather holds
  /// it, or the farmer moved it.
  final DateTime dueDate;
  final TaskState state;
  final CropAction? doneBy;

  /// Why the weather holds it: 'rain_next24' | 'rain_last48' |
  /// 'waterlogged' | 'wind'.
  final String? postponeReason;
  final double? rainMm;

  /// Days this step moved from the calendar because an earlier step was
  /// logged late (+) or early (-), or its linked irrigation moved.
  final int shiftDays;

  /// The date before a missed deadline or the weather moved it (= [dueDate]
  /// when it did not move). For a step the farmer moved: the date they chose.
  final DateTime plannedDue;

  /// Last day of the "due" window ([plannedDue] + due window). Not logged by
  /// then = missed deadline, and the step gets a new date.
  final DateTime deadline;

  /// Rain forecast on [dueDate] (mm), for a step still to come.
  final double? rainExpectedMm;

  /// Its date was before the crop was added to the app: the farmer may have
  /// done it without logging it. Never called "missed"; asked about once.
  final bool beforeTracking;

  /// Too late on its own because the next step of the same kind is already
  /// due: do it together with that step (on that step's date).
  final StepSpec? mergedInto;

  /// Missed with no new date: 'too_late' (past the last useful day) |
  /// 'phi' (a spray too close to harvest) | 'closed' (its course ended) |
  /// 'before_tracking' (dated before the crop was added; asked once).
  final String? closedReason;

  /// The farmer moved it ([rescheduleReason]).
  final String? movedReason;

  /// For spray / care / check steps: the course they belong to.
  final String? courseId;

  CropTask(
    this.step,
    this.kind,
    this.dueDate,
    this.state, {
    this.doneBy,
    this.postponeReason,
    this.rainMm,
    this.shiftDays = 0,
    DateTime? plannedDue,
    DateTime? deadline,
    this.rainExpectedMm,
    this.beforeTracking = false,
    this.mergedInto,
    this.closedReason,
    this.movedReason,
    this.courseId,
  }) : plannedDue = plannedDue ?? dueDate,
       deadline = deadline ?? dueDate;

  CropTask _copy({DateTime? dueDate, TaskState? state, String? closedReason, String? courseId}) => CropTask(
    step,
    kind,
    dueDate ?? this.dueDate,
    state ?? this.state,
    doneBy: doneBy,
    postponeReason: postponeReason,
    rainMm: rainMm,
    shiftDays: shiftDays,
    plannedDue: plannedDue,
    deadline: deadline,
    rainExpectedMm: rainExpectedMm,
    beforeTracking: beforeTracking,
    mergedInto: mergedInto,
    closedReason: closedReason ?? this.closedReason,
    movedReason: movedReason,
    courseId: courseId ?? this.courseId,
  );

  bool get isOpen => state == TaskState.due || state == TaskState.overdue || state == TaskState.postponed;
  int daysFrom(DateTime today) => day(dueDate).difference(day(today)).inDays;

  /// Moved to a new date (missed deadline or weather; not a farmer's move).
  bool get rescheduled => day(dueDate) != day(plannedDue);

  /// Missed its deadline and was given a new date.
  bool get missedDeadline => state == TaskState.overdue;

  /// Days past its (planned) date without being logged; 0 when not late.
  int lateDays(DateTime today) =>
      state == TaskState.done ? 0 : day(today).difference(day(plannedDue)).inDays.clamp(0, 1 << 20);

  /// The `crop_actions.action_type` that logs it (a soil test is a note).
  String get actionType => step.id == 'soil_test' ? 'note' : actionTypeOf(kind);

  Map<String, dynamic> toJson(String lang, DateTime today) => {
    'id': step.id,
    'kind': kind.name,
    'name': step.name.of(lang),
    if (step.detail != null) 'detail': step.detail!.of(lang),
    'due_date': dateOnly(dueDate),
    'in_days': daysFrom(today),
    'state': state.name,
    if (rescheduled) 'planned_date': dateOnly(plannedDue),
    if (state != TaskState.done) 'deadline': dateOnly(deadline),
    if (missedDeadline) 'missed_deadline_by_days': day(today).difference(day(deadline)).inDays,
    if (shiftDays != 0) 'moved_by_days': shiftDays,
    if (postponeReason != null) 'postponed_because': postponeReason,
    if (rainExpectedMm != null) 'rain_forecast_mm': rainExpectedMm,
    if (beforeTracking && state == TaskState.missed) 'before_crop_was_added': true,
    if (mergedInto != null) 'do_with': mergedInto!.id,
    if (closedReason != null) 'closed_because': closedReason,
    if (movedReason != null) 'moved_by_farmer_because': movedReason,
    if (courseId != null) 'course': courseId,
    if (step.critical) 'critical': true,
  };
}

/// How far a late (or early) step can move the rest of the schedule.
const kMaxScheduleShiftDays = 21;

/// What the weather allows for one kind of step.
class StepWeather {
  /// Why doing it today is held back, with the rain in mm.
  final (String?, double?) Function(WeatherOutlook wx) holdToday;

  /// The first day from a date on which it can be done.
  final DateTime Function(DateTime from, WeatherOutlook? wx) goodDay;

  /// Rain (mm) forecast on a day when it is above this kind's limit.
  final double? Function(WeatherOutlook? wx, DateTime date) rainOn;

  const StepWeather({required this.holdToday, required this.goodDay, required this.rainOn});
}

StepWeather irrigationWeather(IrrigationRules r) => StepWeather(
  holdToday: (wx) => irrigationHold(wx, r),
  goodDay: (from, wx) => goodIrrigationDay(from, wx, r),
  rainOn: (wx, d) => _rainAbove(wx, d, r.skipIfRainNext24Mm),
);

StepWeather fertilizerWeather(FertilizerRules r) => StepWeather(
  holdToday: (wx) => fertilizerHold(wx, r),
  goodDay: (from, wx) => _goodDay(from, wx, r.skipIfRainNext24Mm, r.skipIfRainLast48Mm),
  rainOn: (wx, d) => _rainAbove(wx, d, r.skipIfRainNext24Mm),
);

/// Sprays need a calm, dry day: rain at most [rainMaxMm] that day and wind
/// at most [windMaxKmh].
StepWeather sprayWeather(double rainMaxMm, double windMaxKmh) => StepWeather(
  holdToday: (wx) {
    if (wx.rainNext24 > rainMaxMm) return ('rain_next24', wx.rainNext24);
    final w = wx.days.isEmpty ? null : wx.days.first.windMax;
    if (w != null && w > windMaxKmh) return ('wind', w);
    return (null, null);
  },
  goodDay: (from, wx) => _goodDay(from, wx, rainMaxMm, double.infinity, windMax: windMaxKmh),
  rainOn: (wx, d) => _rainAbove(wx, d, rainMaxMm),
);

/// The steps of one kind, adjusted to what the farmer logged, to the weather
/// and to missed deadlines. Every step not done always has a date to act on:
/// - a step logged late or early moves every later step by the same number
///   of days, so the gaps stay as planned (capped at ±[kMaxScheduleShiftDays]);
/// - a step the farmer moved ("can't do it now": rain, flood, no canal water,
///   no stock, away…) is due on the date they chose, and the later steps move
///   with it;
/// - each step has a deadline: its date + [window]. Not logged by then, it
///   gets a NEW date: the first day the weather allows from today, and the
///   later steps move with it. This repeats until it is logged;
/// - only when the next step of the same kind is already due ([mergeLate]),
///   the late step folds into it ("do it with the next one"), so nothing is
///   done twice; a last step past [lastUseful] closes as too late;
/// - a step due today while the weather is wrong ([weatherRules]) is held back
///   and dated to the first good day.
/// [anchors] pins a step to another schedule's date by its `day`: fertiliser
/// "with the first irrigation" follows that irrigation, and [follow] gives
/// the irrigation's new date when it moved.
List<CropTask> scheduleSteps({
  required Crop crop,
  required List<StepSpec> steps,
  required DateTime start,
  required TaskKind kind,
  required List<CropAction> actions,
  required int window,
  required DateTime today,
  WeatherOutlook? weather,
  StepWeather? weatherRules,
  bool mergeLate = true,
  DateTime? Function(StepSpec s, bool last)? lastUseful,
  Map<int, DateTime> anchors = const {},
  Map<int, DateTime> follow = const {},
  String? courseId,
  String? closedReasonAfterLastUseful,
}) {
  final type = actionTypeOf(kind);
  final mine = actions.where((a) => a.cropId == crop.id).toList();
  final t = day(today);
  final day0 = day(start);
  final out = <CropTask>[];
  var shift = 0;
  for (var i = 0; i < steps.length; i++) {
    final s = steps[i];
    final last = i == steps.length - 1;
    final planned = day0.add(Duration(days: s.day));
    var due = anchors[s.day] ?? planned.add(Duration(days: shift));
    final done = mine.where((a) => a.type == type && a.stepId == s.id && !isReschedule(a)).firstOrNull;
    if (done != null) {
      final moved = due.difference(planned).inDays;
      out.add(
        CropTask(
          s,
          kind,
          due,
          TaskState.done,
          doneBy: done,
          shiftDays: moved,
          deadline: due.add(Duration(days: window)),
          courseId: courseId,
        ),
      );
      shift = day(done.completedAt).difference(planned).inDays.clamp(-kMaxScheduleShiftDays, kMaxScheduleShiftDays);
      continue;
    }
    // The farmer moved it: their date counts as its date.
    final move = (mine.where((a) => isReschedule(a) && a.stepId == s.id && a.scheduledFor != null).toList()
          ..sort((a, b) => a.completedAt.compareTo(b.completedAt)))
        .lastOrNull;
    if (move != null) due = day(move.scheduledFor!);
    final moved = due.difference(planned).inDays;
    final deadline = due.add(Duration(days: window));
    final diff = due.difference(t).inDays; // + future, - past
    var when = due;
    StepSpec? merged;
    String? closed;
    TaskState state;
    if (diff > window) {
      state = TaskState.upcoming;
    } else if (diff >= -window) {
      state = TaskState.due;
    } else {
      // Past its deadline and not logged.
      final next = last ? null : day0.add(Duration(days: steps[i + 1].day + shift));
      final limit = lastUseful?.call(s, last);
      if (mergeLate && next != null && !next.isAfter(t.add(Duration(days: window)))) {
        state = TaskState.missed;
        merged = steps[i + 1];
        when = next;
      } else if (move == null && due.isBefore(day(crop.createdAt))) {
        // Its date was before the crop was added: maybe done, never logged.
        // Not renewed on its own; the farmer is asked once (done / new date).
        state = TaskState.missed;
        closed = 'before_tracking';
      } else if (limit != null && t.isAfter(limit)) {
        state = TaskState.missed;
        closed = closedReasonAfterLastUseful ?? 'too_late';
      } else {
        state = TaskState.overdue;
        when = weatherRules?.goodDay(t, weather) ?? t;
      }
    }
    String? reason;
    double? mm;
    if (weatherRules != null && weather != null && (state == TaskState.due || state == TaskState.overdue)) {
      final (r, rainMm) = weatherRules.holdToday(weather);
      if (r != null && !when.isAfter(t)) {
        reason = r;
        mm = rainMm;
        state = TaskState.postponed;
        when = weatherRules.goodDay(t, weather);
        if (when.isBefore(due)) when = due;
      }
    }
    // Given "with" an irrigation that moved: on the irrigation's new date.
    final linked = follow[s.day];
    if (linked != null && state != TaskState.missed && state != TaskState.upcoming) when = linked;
    // Never past its last useful day (a spray's waiting time before harvest).
    final limit = lastUseful?.call(s, last);
    if (limit != null && state != TaskState.missed && when.isAfter(limit) && kind == TaskKind.spray) {
      state = TaskState.missed;
      closed = closedReasonAfterLastUseful ?? 'too_late';
    }
    // A new date moves the later steps too, keeping the gaps.
    if (state != TaskState.missed && when != planned) {
      shift = when.difference(planned).inDays.clamp(-kMaxScheduleShiftDays, kMaxScheduleShiftDays);
    }
    final rainThen = state != TaskState.postponed && state != TaskState.missed
        ? weatherRules?.rainOn(weather, when)
        : null;
    out.add(
      CropTask(
        s,
        kind,
        when,
        state,
        postponeReason: reason,
        rainMm: mm,
        shiftDays: moved,
        plannedDue: due,
        deadline: deadline,
        rainExpectedMm: rainThen,
        beforeTracking: due.isBefore(day(crop.createdAt)),
        mergedInto: merged,
        closedReason: closed,
        movedReason: move == null ? null : rescheduleReason(move),
        courseId: courseId,
      ),
    );
  }
  // A step folded into the next one is due on that step's real date (follow
  // chains: 1 → 2 → 3).
  for (var i = out.length - 1; i >= 0; i--) {
    final m = out[i].mergedInto;
    if (m == null) continue;
    final target = out.where((x) => x.step.id == m.id).firstOrNull;
    if (target != null) out[i] = out[i]._copy(dueDate: target.dueDate);
  }
  return out;
}

/// The irrigation or fertiliser schedule of [crop] (see [scheduleSteps]).
/// A last irrigation is useful until a week before harvest; a last
/// fertiliser dose for `last_dose_useful_days` after its date.
List<CropTask> scheduleFor(
  Crop crop,
  CropSpec spec,
  List<CropAction> actions,
  IrrigationRules rules, {
  required DateTime today,
  WeatherOutlook? weather,
  TaskKind kind = TaskKind.irrigation,
  FertilizerRules fertilizer = const FertilizerRules(),
  Map<int, DateTime> anchors = const {},
  Map<int, DateTime> follow = const {},
}) {
  final irrigation = kind == TaskKind.irrigation;
  final day0 = day(crop.sowingDate);
  final harvestFrom = day0.add(Duration(days: spec.durationMin));
  return scheduleSteps(
    crop: crop,
    steps: irrigation ? spec.irrigations : spec.nutrients,
    start: day0,
    kind: kind,
    actions: actions,
    window: irrigation ? rules.dueWindowDays : fertilizer.dueWindowDays,
    today: today,
    weather: weather,
    weatherRules: irrigation ? irrigationWeather(rules) : fertilizerWeather(fertilizer),
    lastUseful: (s, last) => !last
        ? null
        : irrigation
        ? harvestFrom.subtract(const Duration(days: 7))
        : day0.add(Duration(days: s.day + fertilizer.lastDoseUsefulDays)),
    anchors: anchors,
    follow: follow,
  );
}

/// Why watering today is held back (FR3.2), with the rain in mm.
(String?, double?) irrigationHold(WeatherOutlook wx, IrrigationRules r) {
  if (wx.rainNext24 > r.skipIfRainNext24Mm) return ('rain_next24', wx.rainNext24);
  if (wx.rainLast48 >= r.skipIfRainLast48Mm) return ('rain_last48', wx.rainLast48);
  return (null, null);
}

/// Why spreading fertiliser today is held back: heavy rain within a day
/// washes it away; a field soaked by heavy rain cannot take it.
(String?, double?) fertilizerHold(WeatherOutlook wx, FertilizerRules r) {
  if (wx.rainNext24 > r.skipIfRainNext24Mm) return ('rain_next24', wx.rainNext24);
  if (wx.rainLast48 >= r.skipIfRainLast48Mm) return ('waterlogged', wx.rainLast48);
  return (null, null);
}

/// The first day from [from] on which FR3.2 allows watering: no rain above
/// `skip_if_rain_next24_mm` that day and no heavy rain
/// (`skip_if_rain_last48_mm`) in the two days before. Beyond the forecast,
/// the day after it ends. No weather: [from].
DateTime goodIrrigationDay(DateTime from, WeatherOutlook? wx, IrrigationRules r) =>
    _goodDay(from, wx, r.skipIfRainNext24Mm, r.skipIfRainLast48Mm);

DateTime _goodDay(DateTime from, WeatherOutlook? wx, double rainMax, double rainBeforeMax, {double? windMax}) {
  final start = day(from);
  if (wx == null || wx.days.isEmpty) return start;
  final days = wx.days;
  for (var i = 0; i < days.length; i++) {
    final d = day(days[i].date);
    if (d.isBefore(start)) continue;
    final rainSoon = i == 0 ? wx.rainNext24 : days[i].rainMm;
    final rainBefore = i == 0 ? wx.rainLast48 : days[i - 1].rainMm + (i >= 2 ? days[i - 2].rainMm : 0);
    final w = days[i].windMax;
    final calm = windMax == null || w == null || w <= windMax;
    if (rainSoon <= rainMax && rainBefore < rainBeforeMax && calm) return d;
  }
  final after = day(days.last.date).add(const Duration(days: 1));
  return after.isBefore(start) ? start : after;
}

/// Rain forecast on [date] when above [limit], else null.
double? _rainAbove(WeatherOutlook? wx, DateTime date, double limit) {
  if (wx == null) return null;
  for (final d in wx.days) {
    if (day(d.date) == day(date) && d.rainMm > limit) return d.rainMm;
  }
  return null;
}

/// The irrigation to show as "next": the first open one, else the first upcoming.
CropTask? nextTask(List<CropTask> tasks) =>
    tasks.where((t) => t.isOpen).firstOrNull ?? tasks.where((t) => t.state == TaskState.upcoming).firstOrNull;

// ─────────────────────────────── alerts ─────────────────────────────────────

String _ymd(DateTime d) => dateOnly(d).replaceAll('-', '');

String _when(DateTime? t, DateTime now, String lang) {
  if (t == null) return lang == 'ur' ? 'اگلے دو دن میں' : 'in the next two days';
  final days = day(t).difference(day(now)).inDays;
  if (lang == 'ur') return days <= 0 ? 'آج' : (days == 1 ? 'کل' : 'پرسوں');
  return days <= 0 ? 'today' : (days == 1 ? 'tomorrow' : 'the day after tomorrow');
}

const _frostSensitive = {'potato', 'tomato', 'chilli', 'gram', 'mustard', 'onion'};

/// SDS Table 2.3 "Weather Threshold Exceeded": rain > 20 mm in 24 h, < 4 °C,
/// wind > 60 km/h within 48 h; plus heatwave and dry spell. Red / amber by
/// magnitude. One alert per kind per day (stable id).
List<CropAlert> weatherAlerts(
  WeatherOutlook wx,
  WeatherAlertRules r, {
  CropSpec? spec,
  StageStatus? stage,
  String? cropId,
}) {
  final now = wx.nowWall;
  final key = cropId == null ? 'all' : cropId.substring(0, math.min(8, cropId.length));
  final created = DateTime.now();
  final until = created.add(Duration(hours: r.windowHours));
  final out = <CropAlert>[];
  final cropEn = spec?.name.en ?? 'your crop';
  final cropUr = spec?.name.ur ?? 'فصل';

  CropAlert make(
    String type,
    AlertSeverity sev,
    DateTime? at,
    Map<String, String> title,
    Map<String, String> msg,
    Map<String, String> act,
  ) => CropAlert(
    id: '${type}_${_ymd(at ?? now)}_$key',
    cropId: cropId,
    type: type,
    severity: sev,
    title: title,
    message: msg,
    action: act,
    createdAt: created,
    validUntil: until,
  );

  final rain = wx.maxRain24InWindow;
  if (rain > r.rain24hMm.amber) {
    final sev = rain >= r.rain24hMm.red ? AlertSeverity.red : AlertSeverity.amber;
    final mm = rain.round().toString();
    final harvest = stage != null && (stage.stage?.code == 'harvest' || stage.harvestDue);
    out.add(
      make(
        'rain',
        sev,
        wx.heavyRainAt,
        {
          'en': 'Heavy rain $mm mm ${_when(wx.heavyRainAt, now, 'en')}',
          'ur': '${_when(wx.heavyRainAt, now, 'ur')} $mm ملی میٹر تیز بارش متوقع',
        },
        {
          'en':
              'About $mm mm of rain is forecast within a day. Hold irrigation and sprays; open drains so water does not stand.',
          'ur':
              'ایک دن میں تقریباً $mm ملی میٹر بارش کی پیشگوئی ہے۔ پانی اور سپرے روک دیں؛ نالیاں کھولیں تاکہ پانی کھڑا نہ ہو۔',
        },
        harvest
            ? {
                'en': 'Harvest ready produce before the rain and keep it under cover.',
                'ur': 'جو فصل تیار ہے اسے بارش سے پہلے کاٹ لیں اور ڈھانپ کر رکھیں۔',
              }
            : {'en': 'Skip the next irrigation.', 'ur': 'اگلا پانی نہ لگائیں۔'},
      ),
    );
  }

  final tMin = wx.tMinWindow;
  if (tMin != null && tMin < r.frostC.amber) {
    final sensitive = spec != null && _frostSensitive.contains(spec.key);
    final sev = tMin <= r.frostC.red || (sensitive && tMin <= 2) ? AlertSeverity.red : AlertSeverity.amber;
    final c = tMin.round().toString();
    out.add(
      make(
        'frost',
        sev,
        wx.frostAt,
        {
          'en': 'Frost risk: $c°C ${_when(wx.frostAt, now, 'en')}',
          'ur': 'کہر کا خطرہ: ${_when(wx.frostAt, now, 'ur')} $c°C',
        },
        {
          'en': 'Night temperature may fall to $c°C. Frost burns leaves and flowers of $cropEn.',
          'ur': 'رات کا درجہ حرارت $c°C تک گر سکتا ہے۔ کہر $cropUr کے پتے اور پھول جلا دیتا ہے۔',
        },
        {
          'en': 'Give a light irrigation in the evening before the cold night; do not spray then.',
          'ur': 'ٹھنڈی رات سے پہلے شام کو ہلکا پانی لگائیں؛ اس وقت سپرے نہ کریں۔',
        },
      ),
    );
  }

  final tMax = wx.tMaxWindow;
  if (tMax != null && tMax >= r.heatC.amber) {
    final sev = tMax >= r.heatC.red ? AlertSeverity.red : AlertSeverity.amber;
    final c = tMax.round().toString();
    out.add(
      make(
        'heat',
        sev,
        wx.heatAt,
        {'en': 'Heatwave: $c°C ${_when(wx.heatAt, now, 'en')}', 'ur': 'شدید گرمی: ${_when(wx.heatAt, now, 'ur')} $c°C'},
        {
          'en': 'Temperature may reach $c°C. Heat dries the soil fast and can drop flowers.',
          'ur': 'درجہ حرارت $c°C تک جا سکتا ہے۔ گرمی زمین جلد خشک کرتی ہے اور پھول گرا سکتی ہے۔',
        },
        {
          'en': 'Irrigate in the evening or early morning; spray only before 10 am.',
          'ur': 'شام یا صبح سویرے پانی لگائیں؛ سپرے صرف صبح 10 بجے سے پہلے کریں۔',
        },
      ),
    );
  }

  final wind = wx.windMaxWindow;
  if (wind != null && wind > r.windKmh.amber) {
    final sev = wind >= r.windKmh.red ? AlertSeverity.red : AlertSeverity.amber;
    final k = wind.round().toString();
    out.add(
      make(
        'wind',
        sev,
        wx.windAt,
        {
          'en': 'Strong wind: $k km/h ${_when(wx.windAt, now, 'en')}',
          'ur': 'تیز ہوا: ${_when(wx.windAt, now, 'ur')} $k کلومیٹر فی گھنٹہ',
        },
        {
          'en': 'Winds up to $k km/h can flatten tall crops, worst on freshly watered fields.',
          'ur': '$k کلومیٹر فی گھنٹہ تک ہوا اونچی فصل گرا سکتی ہے، خاص طور پر تازہ پانی لگے کھیت میں۔',
        },
        {'en': 'Do not irrigate or spray until the wind drops.', 'ur': 'ہوا تھمنے تک پانی اور سپرے نہ کریں۔'},
      ),
    );
  }

  final tMean = wx.tMaxMean14;
  final growing = stage != null && !stage.planned && stage.stage?.code != 'harvest';
  if (growing && wx.rainLast14 <= r.drySpellRainMax && tMean != null && tMean >= r.drySpellTmaxMin) {
    out.add(
      make(
        'dry',
        AlertSeverity.amber,
        now,
        {'en': 'Dry spell: no rain for ${r.drySpellDays} days', 'ur': 'خشک موسم: ${r.drySpellDays} دن سے بارش نہیں ہوئی'},
        {
          'en': 'Hot days (about ${tMean.round()}°C) and no rain dry the root zone of $cropEn quickly.',
          'ur': 'گرم دن (تقریباً ${tMean.round()}°C) اور بارش نہ ہونے سے $cropUr کی جڑوں کی نمی جلد ختم ہوتی ہے۔',
        },
        {
          'en': 'Check soil moisture and do not delay the next irrigation.',
          'ur': 'زمین کی نمی دیکھیں اور اگلا پانی دیر سے نہ لگائیں۔',
        },
      ),
    );
  }
  return out;
}

/// "This week's weather favours yellow rust": from the disease-weather rules
/// (assets/disease_context). Amber, never a diagnosis.
List<CropAlert> pestRiskAlerts(List<RuleEntry> risks, {String? cropId, required DateTime now, CropSpec? spec}) {
  final key = cropId == null ? 'all' : cropId.substring(0, math.min(8, cropId.length));
  return [
    for (final e in risks.take(3))
      CropAlert(
        id: 'pest_${e.key.replaceAll(' ', '_')}_${_ymd(now)}_$key',
        cropId: cropId,
        type: 'pest',
        severity: AlertSeverity.amber,
        title: {'en': 'Weather favours ${e.nameEn}', 'ur': 'خطرہ: موسم ${e.nameUr} پھیلنے کے لیے موافق ہے'},
        message: {
          'en': e.whySupports['en'] ?? 'Last week\'s weather suits ${e.nameEn}.',
          'ur': e.whySupports['ur'] ?? 'پچھلے ہفتے کا موسم ${e.nameUr} پھیلنے کے لیے موافق رہا ہے۔',
        },
        action: {
          'en': 'Walk the field and check leaves; scan a suspicious leaf with Disease Detection.',
          'ur': 'کھیت میں جا کر پتے دیکھیں۔ جس پتے پر شک ہو، ایپ میں "بیماری کی پہچان" سے اس کی تصویر جانچیں۔',
        },
        createdAt: now,
        validUntil: now.add(const Duration(hours: 24)),
      ),
  ];
}

/// Green milestone note for the first 3 days of a new stage (Table 2.3
/// "Crop Growth Stage Milestone Reached").
CropAlert? stageAlert(Crop crop, CropSpec spec, StageStatus st) {
  final s = st.stage;
  if (s == null || st.stageIndex == 0) return null;
  if (st.day - s.from > 3) return null;
  return CropAlert(
    id: 'stage_${s.code}_${crop.id.substring(0, math.min(8, crop.id.length))}',
    cropId: crop.id,
    type: 'stage',
    severity: AlertSeverity.green,
    title: {'en': '${spec.name.en} entered ${s.name.en}', 'ur': '${spec.name.ur}: ${s.name.ur} کا مرحلہ شروع'},
    message: {'en': s.tip.en, 'ur': s.tip.ur},
    createdAt: DateTime.now(),
  );
}

/// Table 2.3 "Advisory Recommendation Stale": nothing logged for the crop
/// (no field action, no disease check) for more than [days].
CropAlert? staleAlert(Crop crop, List<CropAction> actions, int days, DateTime now, {CropSpec? spec}) {
  final mine = actions.where((a) => a.cropId == crop.id).map((a) => a.completedAt);
  final last = [crop.createdAt, ...mine].reduce((a, b) => a.isAfter(b) ? a : b);
  final idle = now.difference(last).inDays;
  if (idle <= days) return null;
  return CropAlert(
    id: 'stale_${crop.id.substring(0, math.min(8, crop.id.length))}_${idle ~/ 7}',
    cropId: crop.id,
    type: 'stale',
    severity: AlertSeverity.amber,
    title: {
      'en': '${spec?.name.en ?? crop.cropType}: advice may be out of date',
      'ur': '${spec?.name.ur ?? 'فصل'}: مشورہ پرانا ہو سکتا ہے',
    },
    message: {
      'en': 'Nothing has been logged for this crop for $idle days, so advice is based on the calendar only.',
      'ur': 'اس فصل کے لیے $idle دن سے کچھ درج نہیں ہوا، اس لیے مشورہ صرف کیلنڈر پر مبنی ہے۔',
    },
    action: {
      'en': 'Do a quick disease check or log your last irrigation.',
      'ur': 'ایک پتے کی تصویر سے بیماری جانچیں، یا آخری بار لگایا گیا پانی ایپ میں درج کریں۔',
    },
    createdAt: now,
  );
}

int _rank(AlertSeverity s) => switch (s) {
  AlertSeverity.red => 0,
  AlertSeverity.amber => 1,
  AlertSeverity.green => 2,
};

List<CropAlert> sortAlerts(Iterable<CropAlert> alerts) {
  final seen = <String>{};
  final list = [
    for (final a in alerts)
      if (seen.add(a.id)) a,
  ];
  list.sort((a, b) {
    final c = _rank(a.severity).compareTo(_rank(b.severity));
    return c != 0 ? c : b.createdAt.compareTo(a.createdAt);
  });
  return list;
}

/// SDS HealthStatus machine: alerts and untreated disease degrade it,
/// a logged treatment that worked restores it.
String healthOf(
  Crop crop,
  List<CropAlert> alerts,
  List<CropAction> actions, {
  List<CropTask> irrigations = const [],
  List<CropTask> protection = const [],
}) {
  final mine = actions.where((a) => a.cropId == crop.id).toList()
    ..sort((a, b) => a.completedAt.compareTo(b.completedAt));
  final lastSick = mine
      .where((a) => a.type == 'disease_check' && a.disease != null && a.outcome != 'healthy')
      .lastOrNull;
  // A spray or field work logged for it counts as treating it.
  final lastTreat = mine.where((a) => a.type == 'treatment' || a.type == 'pesticide').lastOrNull;
  final untreated = lastSick != null && (lastTreat == null || lastTreat.completedAt.isBefore(lastSick.completedAt));
  final worse = lastTreat != null && lastTreat.outcome == 'worse';
  final cured = lastTreat != null && !untreated && (lastTreat.outcome == 'cured' || lastTreat.outcome == 'better');
  final mineAlerts = alerts.where((a) => a.cropId == null || a.cropId == crop.id);
  if (worse || mineAlerts.any((a) => a.severity == AlertSeverity.red)) return 'critical';
  final missedCritical =
      irrigations.any((t) => t.step.critical && t.state == TaskState.overdue) ||
      protection.any((t) => t.kind != TaskKind.check && t.state == TaskState.overdue);
  // A running treatment with sprays or field work still to do.
  final underTreatment = protection.any((t) => t.kind != TaskKind.check && t.isOpen);
  if (untreated || missedCritical || underTreatment || mineAlerts.any((a) => a.severity == AlertSeverity.amber && a.type != 'stale')) {
    return 'attention';
  }
  if (cured) return 'healthy';
  return crop.healthStatus == 'critical' ? 'attention' : 'healthy';
}

// ─────────────────────────────── planting & harvest ─────────────────────────

/// early: before the window · best: inside the best part · late: inside the
/// window but after the best part · tooLate: after the window.
enum SowingFit { early, best, late, tooLate }

class SowingCheck {
  final SowingFit fit;
  final SowingWindow window;
  final ({DateTime start, DateTime bestEnd, DateTime end}) dates;
  const SowingCheck(this.fit, this.window, this.dates);
}

/// How [date] fits the nearest sowing window for [province].
SowingCheck checkSowingDate(CropSpec spec, String? province, DateTime date) {
  final d = day(date);
  SowingCheck? best;
  var bestGap = 1 << 30;
  for (final w in spec.windowsFor(province)) {
    for (final o in [
      for (final y in [d.year - 1, d.year, d.year + 1]) w.inYear(y),
    ]) {
      final SowingFit fit;
      int gap;
      if (d.isBefore(o.start)) {
        fit = SowingFit.early;
        gap = o.start.difference(d).inDays;
      } else if (!d.isAfter(o.bestEnd)) {
        fit = SowingFit.best;
        gap = 0;
      } else if (!d.isAfter(o.end)) {
        fit = SowingFit.late;
        gap = 0;
      } else {
        fit = SowingFit.tooLate;
        gap = d.difference(o.end).inDays;
      }
      if (gap < bestGap) {
        bestGap = gap;
        best = SowingCheck(fit, w, o);
      }
    }
  }
  return best!;
}

class PlantingAdvice {
  final CropSpec spec;
  final String province;
  final SowingWindow window;
  final DateTime start, bestEnd, end;

  /// now: sow now (inside the best part) · soon: window opens within 30 days
  /// · late: still possible, yield drops · wait: next window is far.
  final String status;
  final int daysToStart;

  /// rain | cold | hot when the next 3 days are bad for sowing.
  final String? weatherHold;
  final DateTime harvestFrom, harvestTo;

  const PlantingAdvice({
    required this.spec,
    required this.province,
    required this.window,
    required this.start,
    required this.bestEnd,
    required this.end,
    required this.status,
    required this.daysToStart,
    required this.harvestFrom,
    required this.harvestTo,
    this.weatherHold,
  });

  Map<String, dynamic> toJson(String lang) => {
    'crop': spec.appCrop,
    'province': province,
    'season': window.season,
    'window_start': dateOnly(start),
    'best_until': dateOnly(bestEnd),
    'window_end': dateOnly(end),
    'status': status,
    'days_to_start': daysToStart,
    if (weatherHold != null) 'weather_hold': weatherHold,
    'expected_harvest_from': dateOnly(harvestFrom),
    'expected_harvest_to': dateOnly(harvestTo),
  };
}

/// FR3.1: the best sowing (or transplanting) dates for [spec] in [province],
/// checked against the next 3 days of weather, with the expected harvest.
PlantingAdvice plantingAdvice(CropSpec spec, String? province, DateTime today, {WeatherOutlook? weather}) {
  final t = day(today);
  final prov = spec.sowing.containsKey(province) ? province! : 'Punjab';
  ({DateTime start, DateTime bestEnd, DateTime end})? pick;
  SowingWindow? win;
  for (final w in spec.windowsFor(prov)) {
    final o = w.occurrence(t);
    if (pick == null || o.end.isBefore(pick.end)) {
      pick = o;
      win = w;
    }
  }
  final o = pick!;
  final String status;
  if (t.isBefore(o.start)) {
    status = o.start.difference(t).inDays <= 30 ? 'soon' : 'wait';
  } else if (!t.isAfter(o.bestEnd)) {
    status = 'now';
  } else {
    status = 'late';
  }
  String? hold;
  if (weather != null && (status == 'now' || status == 'late' || o.start.difference(t).inDays <= 3)) {
    final next3 = weather.days;
    final rain = next3.fold(0.0, (a, d) => a + d.rainMm);
    final mins = next3.map((d) => d.tMin).whereType<double>();
    final maxs = next3.map((d) => d.tMax).whereType<double>();
    if (rain >= 20) {
      hold = 'rain';
    } else if (mins.isNotEmpty && maxs.isNotEmpty) {
      final mean = (mins.reduce((a, b) => a + b) / mins.length + maxs.reduce((a, b) => a + b) / maxs.length) / 2;
      if (mean < spec.germMinC) hold = 'cold';
      if (mean > spec.germMaxC) hold = 'hot';
    }
  }
  final sowOn = t.isBefore(o.start) ? o.start : t;
  return PlantingAdvice(
    spec: spec,
    province: prov,
    window: win!,
    start: o.start,
    bestEnd: o.bestEnd,
    end: o.end,
    status: status,
    daysToStart: math.max(0, o.start.difference(t).inDays),
    weatherHold: hold,
    harvestFrom: sowOn.add(Duration(days: spec.durationMin)),
    harvestTo: sowOn.add(Duration(days: spec.durationMax)),
  );
}

class HarvestOutlook {
  final DateTime from, to;

  /// The farmer's own date, if they set one.
  final DateTime? expected;
  final bool rainSoon; // harvest window is open and rain is forecast
  const HarvestOutlook(this.from, this.to, this.expected, this.rainSoon);
}

HarvestOutlook harvestOutlook(Crop crop, CropSpec spec, StageStatus st, {WeatherOutlook? weather}) {
  final from = day(crop.sowingDate).add(Duration(days: spec.durationMin));
  final to = day(crop.sowingDate).add(Duration(days: spec.durationMax));
  final rain = weather != null && st.harvestDue && weather.days.any((d) => d.rainMm >= 5);
  return HarvestOutlook(from, to, crop.expectedHarvestDate, rain);
}

// ─────────────────────────────── dashboard ──────────────────────────────────

/// Everything the Crop Lifecycle Dashboard (FR3.4) shows for one crop.
class CropDashboard {
  final Crop crop;
  final CropSpec? spec; // null: no calendar for this crop
  final StageStatus? stage;
  final List<CropTask> irrigations, nutrients;
  final List<CropAlert> alerts; // not dismissed, red first
  final String health;
  final WeatherOutlook? weather;
  final HarvestOutlook? harvest;
  final CropAlert? stale;
  final List<LText> watch;

  /// Disease / pest treatment courses this season (active and past).
  final List<ProtectionCourse> courses;

  /// Soil test and soil-report fixes.
  final List<CropTask> soil;
  final SoilStatus? soilStatus;

  const CropDashboard({
    required this.crop,
    required this.spec,
    required this.stage,
    required this.irrigations,
    required this.nutrients,
    required this.alerts,
    required this.health,
    required this.weather,
    required this.harvest,
    required this.stale,
    required this.watch,
    this.courses = const [],
    this.soil = const [],
    this.soilStatus,
  });

  CropTask? get nextIrrigation => nextTask(irrigations);

  List<ProtectionCourse> get activeCourses => courses.where((c) => c.active).toList();

  /// Steps of the running treatment courses (field work, sprays, checks).
  List<CropTask> get protection => [for (final c in activeCourses) ...c.tasks];

  /// Every dated step of the crop.
  List<CropTask> get allTasks => [...irrigations, ...nutrients, ...protection, ...soil];
  List<CropTask> get pendingNutrients =>
      nutrients.where((t) => t.isOpen || t.state == TaskState.upcoming).take(3).toList();

  /// Compact summary for the ZaraiDost context packet.
  Map<String, dynamic> toContext(String lang, DateTime today) => {
    'crop_id': crop.id,
    'crop': crop.cropType,
    if (crop.variety != null) 'variety': crop.variety,
    if (crop.plotName != null) 'plot': crop.plotName,
    if (crop.areaAcres != null) 'area_acres': crop.areaAcres,
    'status': crop.status,
    'day0_kind': spec?.day0 ?? 'sowing',
    'sowing_date': dateOnly(crop.sowingDate),
    if (stage != null) ...{
      'days_since_sowing': stage!.day,
      'stage': stage!.stage?.name.of(lang) ?? 'planned',
      'stage_code': stage!.stage?.code ?? 'planned',
      if (stage!.nextStage != null && stage!.nextStageStart != null)
        'next_stage': '${stage!.nextStage!.name.of(lang)} (${dateOnly(stage!.nextStageStart!)})',
      'stage_tip': stage!.stage?.tip.of(lang),
    },
    'health': health,
    if (nextIrrigation != null) 'next_irrigation': nextIrrigation!.toJson(lang, today),
    if (irrigations.isNotEmpty) ...{
      'irrigations_done': irrigations.where((t) => t.state == TaskState.done).length,
      'irrigations_missed': irrigations.where((t) => t.state == TaskState.missed).length,
      'irrigations_total': irrigations.length,
    },
    'fertiliser_due': [for (final t in pendingNutrients) t.toJson(lang, today)],
    if (harvest != null) 'harvest_window': '${dateOnly(harvest!.from)} – ${dateOnly(harvest!.to)}',
    if (crop.isActive && stage != null && stage!.harvestDue) 'harvest_due_now': true,
    if (crop.isActive && stage != null && stage!.overdue) 'harvest_overdue': true,
    'active_alerts': [
      for (final a in alerts.take(4))
        {'severity': a.severity.name, 'title': a.titleOf(lang), 'action': a.actionOf(lang)},
    ],
    if (watch.isNotEmpty) 'watch_for_now': [for (final w in watch) w.of(lang)],
    if (activeCourses.isNotEmpty) 'treatments': [for (final c in activeCourses) c.toJson(lang, today)],
    if (courses.any((c) => !c.active))
      'past_treatments': [
        for (final c in courses.where((c) => !c.active))
          {'problem': c.problem?.name.of(lang) ?? 'unclear scan', 'found_on': dateOnly(c.start), 'status': c.status},
      ],
    if (soil.any((t) => t.state != TaskState.done)) 'soil_steps': [for (final t in soil) t.toJson(lang, today)],
    if (soilStatus?.lastTestAt != null) 'soil_tested_on': dateOnly(soilStatus!.lastTestAt!),
  };
}

CropDashboard buildDashboard({
  required Crop crop,
  required CropCalendar calendar,
  required List<CropAction> actions,
  required DateTime now,
  WeatherOutlook? weather,
  List<RuleEntry> pestRisks = const [],
  List<CropAlert> serverAlerts = const [],
  Set<String> dismissed = const {},
  ProtectionBook? protection,
  List<ProblemEvent> problems = const [],
  SoilStatus? soil,
}) {
  final spec = calendar.specFor(crop.cropType);
  final active = crop.isActive;
  final st = spec == null ? null : stageOf(spec, crop.sowingDate, now);
  final irr = spec == null || !active
      ? const <CropTask>[]
      : scheduleFor(crop, spec, actions, calendar.irrigation, today: now, weather: weather);
  // Fertiliser given "with" an irrigation follows that irrigation's real date.
  final irrDates = {
    for (final t in irr) t.step.day: t.doneBy != null ? day(t.doneBy!.completedAt) : t.plannedDue,
  };
  final irrMoved = {
    for (final t in irr)
      if (t.doneBy == null && t.state != TaskState.missed && t.rescheduled) t.step.day: t.dueDate,
  };
  final nut = spec == null || !active
      ? const <CropTask>[]
      : scheduleFor(
          crop,
          spec,
          actions,
          calendar.irrigation,
          today: now,
          weather: weather,
          kind: TaskKind.nutrient,
          fertilizer: calendar.fertilizer,
          anchors: irrDates,
          follow: irrMoved,
        );
  final courses = spec == null || protection == null
      ? const <ProtectionCourse>[]
      : protectionCourses(
          crop: crop,
          spec: spec,
          book: protection,
          events: [...problems, ...problemEventsFromActions(crop, actions)],
          actions: actions,
          today: now,
          weather: weather,
        );
  final soilSteps = spec == null || !active || protection == null
      ? const <CropTask>[]
      : soilTasks(
          crop: crop,
          spec: spec,
          rules: protection.soil,
          soil: soil ?? const SoilStatus(),
          actions: actions,
          today: now,
        );
  final stale = active ? staleAlert(crop, actions, calendar.staleAfterDays, now, spec: spec) : null;
  final all = <CropAlert>[
    if (active && weather != null) ...weatherAlerts(weather, calendar.alerts, spec: spec, stage: st, cropId: crop.id),
    if (active) ...pestRiskAlerts(pestRisks, cropId: crop.id, now: now, spec: spec),
    if (active && spec != null && st != null) ?stageAlert(crop, spec, st),
    for (final a in serverAlerts)
      if (a.cropId == null || a.cropId == crop.id) a,
  ];
  final alerts = sortAlerts(all.where((a) => !dismissed.contains(a.id)));
  final code = st?.stage?.code;
  return CropDashboard(
    crop: crop,
    spec: spec,
    stage: st,
    irrigations: irr,
    nutrients: nut,
    alerts: alerts,
    health: active
        ? healthOf(crop, all, actions, irrigations: irr, protection: [for (final c in courses.where((c) => c.active)) ...c.tasks])
        : crop.healthStatus,
    weather: weather,
    harvest: spec == null || st == null ? null : harvestOutlook(crop, spec, st, weather: weather),
    stale: stale == null || dismissed.contains(stale.id) ? null : stale,
    watch: spec == null || code == null ? const [] : (spec.watch[code] ?? const []),
    courses: active ? courses : const [],
    soil: soilSteps,
    soilStatus: soil,
  );
}

// ─────────────────────────────── progress check-in ──────────────────────────

/// A past-due step the farmer has not logged, to ask about in the app.
class CheckIn {
  final CropDashboard dash;
  final CropTask task;
  const CheckIn(this.dash, this.task);

  /// Asked at most once a day per step.
  String get key => 'm3_checkin_${task.kind.name}_${task.step.id}_${dash.crop.id}';

  /// A step from before the crop was added and now past its time: asked
  /// once only, never again after.
  bool get once => task.state == TaskState.missed;
}

/// Irrigation and fertiliser steps of every active crop (or only [cropId])
/// whose date has passed without being logged, most overdue first. Steps
/// held back for rain and steps already "missed" are not asked about.
List<CheckIn> pendingCheckIns(List<CropDashboard> dashes, DateTime now, {String? cropId}) {
  final out = <CheckIn>[
    for (final d in dashes)
      if (d.crop.isActive && (cropId == null || d.crop.id == cropId))
        for (final t in d.allTasks)
          if (((t.state == TaskState.due || t.state == TaskState.overdue) && t.lateDays(now) > 0) ||
              (t.state == TaskState.missed && t.closedReason == 'before_tracking'))
            CheckIn(d, t),
  ];
  // Steps the farmer can still act on first (most late first), then the
  // ones from before the crop was added.
  out.sort((a, b) {
    if (a.once != b.once) return a.once ? 1 : -1;
    return b.task.lateDays(now).compareTo(a.task.lateDays(now));
  });
  return out;
}
