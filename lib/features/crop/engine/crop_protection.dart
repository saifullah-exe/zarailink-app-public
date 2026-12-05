/// Plant protection and soil work as dated steps in the crop's plan.
///
/// A disease or pest found by a leaf scan, or reported by the farmer, starts
/// a treatment course from assets/crop_advisory/crop_protection.json:
/// field work now, the medicine (one that is allowed this close to harvest,
/// from another resistance group than last time), its dose, each spray on a
/// calm dry day with the right gap, and a check (scan again) after the last
/// spray. Every step has a deadline and gets a new date when it is missed,
/// like irrigation and fertiliser ([scheduleSteps]). The check decides what
/// happens next: healthy closes the course, the same problem again starts a
/// new round with another medicine.
///
/// Soil: a soil test when the field has none from the last few years, and
/// the soil report's fixes (gypsum, extra fertiliser…) as steps.
///
/// Pure Dart, like crop_engine.dart.
library;

import '../models/crop_calendar.dart';
import '../models/crop_models.dart';
import '../models/crop_protection.dart';
import 'crop_engine.dart';

/// Something seen on the crop.
class ProblemEvent {
  final DateTime at;

  /// The scan label / reported problem key (null for a healthy check).
  final String? label;
  final bool unsure, healthy;

  /// scan | report | check | outcome
  final String source;

  /// For 'outcome' (the cure-confirmation sheet): cured | better | same | worse.
  final String? outcome;

  const ProblemEvent({
    required this.at,
    required this.source,
    this.label,
    this.unsure = false,
    this.healthy = false,
    this.outcome,
  });
}

/// Problems the farmer reported or checked by hand (`crop_actions` rows of
/// type disease_check / treatment), as events. Scans come from the phone's
/// scan history.
List<ProblemEvent> problemEventsFromActions(Crop crop, List<CropAction> actions) => [
  for (final a in actions)
    if (a.cropId == crop.id && !a.id.startsWith('scan_'))
      if (a.type == 'disease_check')
        ProblemEvent(
          at: a.completedAt,
          source: a.notes == 'reported' ? 'report' : 'check',
          label: a.disease,
          healthy: a.outcome == 'healthy',
          unsure: a.disease == null && a.outcome != 'healthy',
        )
      else if (a.type == 'treatment' && a.stepId == null && a.outcome != null)
        ProblemEvent(at: a.completedAt, source: 'outcome', label: a.disease, outcome: a.outcome),
];

/// One treatment course.
class ProtectionCourse {
  final String id;

  /// null: an unclear scan to check again.
  final ProtectProblem? problem;
  final DateTime start;

  /// scan | report | outcome
  final String source;

  /// 1 = first course of this problem this season, 2 = it came back…
  final int round;
  final ProtectProduct? product;

  /// The other listed medicines still allowed this close to harvest.
  final List<ProtectProduct> others;

  /// Last day a spray of [product] is allowed (harvest − waiting time).
  final DateTime? sprayUntil;

  /// No listed medicine is allowed this close to harvest.
  final bool tooCloseToHarvest;
  final List<CropTask> tasks;

  /// active | finished | healthy | cured | not_working
  final String status;
  final DateTime? closedAt;

  const ProtectionCourse({
    required this.id,
    required this.problem,
    required this.start,
    required this.source,
    required this.round,
    required this.product,
    required this.others,
    required this.sprayUntil,
    required this.tooCloseToHarvest,
    required this.tasks,
    required this.status,
    this.closedAt,
  });

  bool get active => status == 'active';
  List<CropTask> get sprays => tasks.where((t) => t.kind == TaskKind.spray).toList();

  Map<String, dynamic> toJson(String lang, DateTime today) => {
    'id': id,
    'problem': problem?.name.of(lang) ?? 'unclear scan',
    if (problem != null) 'problem_key': problem!.key,
    if (problem != null) 'kind': problem!.kind,
    'found_on': dateOnly(start),
    'source': source,
    'round': round,
    'status': status,
    if (product != null) ...{
      'medicine': product!.name.of(lang),
      'dose': product!.dose.of(lang),
      'group': product!.group,
      'wait_before_harvest_days': product!.phiDays,
    },
    if (sprayUntil != null) 'last_spray_allowed': dateOnly(sprayUntil!),
    if (tooCloseToHarvest) 'too_close_to_harvest': true,
    'steps': [for (final t in tasks) t.toJson(lang, today)],
  };
}

String _slug(String s) => s.toLowerCase().replaceAll(RegExp(r'[^a-z0-9]+'), '-').replaceAll(RegExp(r'^-|-$'), '');
String _ymd(DateTime d) => dateOnly(d).replaceAll('-', '');

/// After the last spray, a scan this many days later counts as the check
/// (sooner is the same infection still drying off).
const kCheckAfterSprayMinDays = 3;

/// Every treatment course of [crop] this season, oldest first.
List<ProtectionCourse> protectionCourses({
  required Crop crop,
  required CropSpec spec,
  required ProtectionBook book,
  required List<ProblemEvent> events,
  required List<CropAction> actions,
  required DateTime today,
  WeatherOutlook? weather,
}) {
  final day0 = day(crop.sowingDate);
  final harvestFrom = day0.add(Duration(days: spec.durationMin));
  final evs = events.where((e) => !day(e.at).isBefore(day0)).toList()..sort((a, b) => a.at.compareTo(b.at));
  final drafts = <_Draft>[];

  _Draft open(ProtectProblem? p, DateTime at, String source) {
    final round = drafts.where((d) => d.problem == p).length + 1;
    final prev = drafts.where((d) => d.problem == p && d.product != null).lastOrNull?.product;
    return _Draft(p, day(at), source, round, prev);
  }

  for (final e in evs) {
    final at = day(e.at);
    if (e.source == 'outcome') {
      for (final d in drafts.where((d) => d.status == 'active' && !d.start.isAfter(at)).toList()) {
        if (e.outcome == 'cured') {
          d.close('cured', at);
        } else if ((e.outcome == 'same' || e.outcome == 'worse') && d.problem != null && d.spraysDone(actions) > 0) {
          d.close('not_working', at);
          drafts.add(open(d.problem, at, 'outcome'));
        }
      }
      continue;
    }
    if (e.healthy) {
      // One healthy leaf right after a diagnosis proves little: it closes a
      // course once a spray was given, or when there is nothing to spray, or
      // from the check date on.
      for (final d in drafts.where((d) => d.status == 'active' && d.start.isBefore(at)).toList()) {
        final p = d.problem;
        final checkDue = d.start.add(Duration(days: p?.recheckAfterDays ?? 0));
        if (p == null || !p.hasSprays || d.spraysDone(actions) > 0 || !at.isBefore(checkDue)) d.close('healthy', at);
      }
      continue;
    }
    final p = e.unsure ? null : book.find(spec.key, e.label);
    if (p == null) {
      if (!drafts.any((d) => d.problem == null && d.status == 'active')) drafts.add(open(null, at, e.source));
      continue;
    }
    // Seen again while its course is still running: the same infection.
    final running = drafts.where((d) => d.problem == p && d.status == 'active').lastOrNull;
    if (running != null) {
      final until = running.activeUntil(book, spec, crop, actions, today, weather, harvestFrom);
      if (!at.isAfter(until)) continue;
      // Came back after the course: this is its check, and a new round.
      running.close('finished', at);
    }
    drafts.add(open(p, at, e.source));
  }

  return [for (final d in drafts) d.build(book, spec, crop, actions, evs, today, weather, harvestFrom)];
}

class _Draft {
  final ProtectProblem? problem;
  final DateTime start;
  final String source;
  final int round;
  final ProtectProduct? previous;
  String status = 'active';
  DateTime? closedAt;
  ProtectProduct? product;

  _Draft(this.problem, this.start, this.source, this.round, this.previous);

  String get id => '${problem == null ? 'unclear' : _slug(problem!.key)}_${_ymd(start)}';

  void close(String s, DateTime at) {
    status = s;
    closedAt = at;
  }

  int spraysDone(List<CropAction> actions) =>
      actions.where((a) => a.type == 'pesticide' && (a.stepId ?? '').startsWith('spray_${id}_')).length;

  /// Medicines allowed from [start] (harvest − waiting time not passed),
  /// the chosen one first: rotated by round, another resistance group than
  /// last time when there is one.
  List<ProtectProduct> _choices(ProtectionBook book, DateTime harvestFrom) {
    final all = book.productsOf(problem!);
    if (all.isEmpty) return const [];
    final r = (round - 1) % all.length;
    final rotated = [...all.sublist(r), ...all.sublist(0, r)];
    final allowed = rotated
        .where((p) => !harvestFrom.subtract(Duration(days: p.phiDays)).isBefore(start))
        .toList();
    final fresh = allowed.where((p) => previous == null || p.group != previous!.group).toList();
    return [...fresh, ...allowed.where((p) => !fresh.contains(p))];
  }

  List<CropTask> _sprays(
    ProtectionBook book,
    Crop crop,
    List<CropAction> actions,
    DateTime today,
    WeatherOutlook? weather,
    DateTime harvestFrom,
  ) {
    final p = problem;
    if (p == null || !p.hasSprays) return const [];
    final choices = _choices(book, harvestFrom);
    product = choices.firstOrNull;
    final prod = product;
    if (prod == null) return const [];
    final steps = [
      for (var n = 1; n <= p.sprays; n++)
        StepSpec(
          'spray_${id}_$n',
          (n - 1) * p.everyDays,
          p.sprays == 1
              ? LText('Spray ${prod.name.en}', '${prod.name.ur} کا سپرے')
              : LText('Spray $n of ${p.sprays}: ${prod.name.en}', 'سپرے $n از ${p.sprays}: ${prod.name.ur}'),
          detail: prod.dose,
        ),
    ];
    final until = harvestFrom.subtract(Duration(days: prod.phiDays));
    return scheduleSteps(
      crop: crop,
      steps: steps,
      start: start,
      kind: TaskKind.spray,
      actions: actions,
      window: book.spray.dueWindowDays,
      today: today,
      weather: weather,
      weatherRules: sprayWeather(book.spray.rainMaxMm, book.spray.windMaxKmh),
      mergeLate: false,
      lastUseful: (_, _) => until,
      closedReasonAfterLastUseful: 'phi',
      courseId: id,
    );
  }

  /// The day after which seeing it again means it came back.
  DateTime activeUntil(
    ProtectionBook book,
    CropSpec spec,
    Crop crop,
    List<CropAction> actions,
    DateTime today,
    WeatherOutlook? weather,
    DateTime harvestFrom,
  ) {
    final sprays = _sprays(book, crop, actions, today, weather, harvestFrom);
    if (sprays.isEmpty) return start.add(Duration(days: problem?.recheckAfterDays ?? 3));
    final last = sprays.lastWhere((t) => t.closedReason == null, orElse: () => sprays.first);
    final lastDay = last.doneBy != null ? day(last.doneBy!.completedAt) : last.dueDate;
    return lastDay.add(const Duration(days: kCheckAfterSprayMinDays));
  }

  ProtectionCourse build(
    ProtectionBook book,
    CropSpec spec,
    Crop crop,
    List<CropAction> actions,
    List<ProblemEvent> events,
    DateTime today,
    WeatherOutlook? weather,
    DateTime harvestFrom,
  ) {
    final p = problem;
    final tasks = <CropTask>[];
    // Field work, all in one step, due the day it was found.
    if (p != null && p.care.isNotEmpty) {
      tasks.addAll(
        scheduleSteps(
          crop: crop,
          steps: [
            StepSpec(
              'care_$id',
              0,
              LText('${p.name.en}: work in the field', '${p.name.ur}: کھیت میں کام'),
              detail: LText(p.care.map((c) => '• ${c.en}').join('\n'), p.care.map((c) => '• ${c.ur}').join('\n')),
            ),
          ],
          start: start,
          kind: TaskKind.care,
          actions: actions,
          window: book.careWindowDays,
          today: today,
          weather: weather,
          mergeLate: false,
          lastUseful: (_, _) => harvestFrom,
          courseId: id,
        ),
      );
    }
    final sprays = _sprays(book, crop, actions, today, weather, harvestFrom);
    tasks.addAll(sprays);
    // The check: scan (or look at) the crop again after the last spray.
    // From the last spray (or the day it was found), recheck_after_days later.
    final until = activeUntil(book, spec, crop, actions, today, weather, harvestFrom);
    final checkStart = sprays.isEmpty ? start : until.subtract(const Duration(days: kCheckAfterSprayMinDays));
    final after = p?.recheckAfterDays ?? 0;
    final checkId = 'check_$id';
    // Any later scan or check counts as the check (after the last spray:
    // from kCheckAfterSprayMinDays on).
    final seen = events
        .where((e) => e.source != 'outcome')
        .where((e) => sprays.isEmpty ? day(e.at).isAfter(start) : !day(e.at).isBefore(until))
        .firstOrNull;
    tasks.addAll(
      scheduleSteps(
        crop: crop,
        steps: [
          StepSpec(
            checkId,
            after,
            p == null
                ? const LText('Scan the leaf again (the last result was not clear)', 'پتا دوبارہ اسکین کریں (پچھلا نتیجہ واضح نہیں تھا)')
                : LText('Check ${p.name.en} again: scan a leaf', '${p.name.ur} دوبارہ دیکھیں: پتا اسکین کریں'),
            detail: p == null
                ? const LText(
                    'Take a clear photo of one leaf in daylight. If it is still unclear, ask ZaraiDost or your agriculture officer.',
                    'دن کی روشنی میں ایک پتے کی صاف تصویر لیں۔ پھر بھی واضح نہ ہو تو زرعی دوست یا محکمہ زراعت کے افسر سے پوچھیں۔',
                  )
                : const LText(
                    'Healthy: the treatment ends. Still there: the next round uses a medicine from another group.',
                    'صحت مند: علاج مکمل۔ بیماری باقی: اگلی بار دوسرے گروپ کی دوا دی جائے گی۔',
                  ),
          ),
        ],
        start: checkStart,
        kind: TaskKind.check,
        actions: [
          ...actions,
          if (seen != null)
            CropAction(
              id: 'seen_${seen.at.millisecondsSinceEpoch}',
              cropId: crop.id,
              type: 'disease_check',
              stepId: checkId,
              completedAt: seen.at,
            ),
        ],
        window: 3,
        today: today,
        weather: weather,
        mergeLate: false,
        lastUseful: (_, _) => harvestFrom,
        courseId: id,
      ),
    );
    var status = this.status;
    if (status == 'active' && tasks.every((t) => t.state == TaskState.done || t.closedReason != null)) {
      status = 'finished';
    }
    final open = status == 'active';
    final shown = [
      for (final t in tasks)
        if (open || t.state == TaskState.done) t,
    ];
    final choices = p == null ? const <ProtectProduct>[] : _choices(book, harvestFrom);
    return ProtectionCourse(
      id: id,
      problem: p,
      start: start,
      source: source,
      round: round,
      product: product,
      others: [for (final c in choices) if (c != product) c],
      sprayUntil: product == null ? null : harvestFrom.subtract(Duration(days: product!.phiDays)),
      tooCloseToHarvest: p != null && p.hasSprays && product == null,
      tasks: shown,
      status: status,
      closedAt: closedAt,
    );
  }
}

// ─────────────────────────────── soil ───────────────────────────────────────

/// One fix from the soil report (Module 2 advice products).
class SoilFix {
  final String name;
  final double? bagsPerAcre, kgPerAcre;
  final String? timing;
  const SoilFix({required this.name, this.bagsPerAcre, this.kgPerAcre, this.timing});

  factory SoilFix.fromJson(Map<String, dynamic> j) => SoilFix(
    name: '${j['name'] ?? ''}',
    bagsPerAcre: (j['bags_per_acre'] as num?)?.toDouble(),
    kgPerAcre: (j['kg_per_acre'] as num?)?.toDouble(),
    timing: j['timing'] as String?,
  );

  Map<String, dynamic> toJson() => {
    'name': name,
    'bags_per_acre': bagsPerAcre,
    'kg_per_acre': kgPerAcre,
    'timing': timing,
  };
}

/// What is known about the soil of the crop's field.
class SoilStatus {
  final DateTime? lastTestAt;
  final String? analysisId;
  final String? overall; // Low | Medium | Optimal
  final List<SoilFix> fixes;
  const SoilStatus({this.lastTestAt, this.analysisId, this.overall, this.fixes = const []});

  factory SoilStatus.fromJson(Map<String, dynamic> j) => SoilStatus(
    lastTestAt: DateTime.tryParse('${j['last_test_at']}'),
    analysisId: j['analysis_id'] as String?,
    overall: j['overall'] as String?,
    fixes: [for (final f in (j['fixes'] as List? ?? const [])) SoilFix.fromJson(Map<String, dynamic>.from(f as Map))],
  );

  Map<String, dynamic> toJson() => {
    'last_test_at': lastTestAt?.toIso8601String(),
    'analysis_id': analysisId,
    'overall': overall,
    'fixes': [for (final f in fixes) f.toJson()],
  };
}

String _num(double v) => v == v.roundToDouble() ? v.toInt().toString() : v.toStringAsFixed(1);

/// Soil steps of [crop]: a soil test when the field has none from the last
/// `test_every_years` (before sowing for a planned crop), and each fix of
/// the latest report, given once the crop is in the field (with sowing, or
/// from the report / the day the crop was added). Logged as action type
/// `note` (test) or `fertilizer` (fixes) with the step id.
List<CropTask> soilTasks({
  required Crop crop,
  required CropSpec spec,
  required SoilRules rules,
  required SoilStatus soil,
  required List<CropAction> actions,
  required DateTime today,
}) {
  final day0 = day(crop.sowingDate);
  final harvestFrom = day0.add(Duration(days: spec.durationMin));
  final added = day(crop.createdAt);
  final out = <CropTask>[];
  final fresh =
      soil.lastTestAt != null && !soil.lastTestAt!.isBefore(day(today).subtract(Duration(days: 365 * rules.testEveryYears)));
  final testStart = [day0.subtract(Duration(days: rules.testBeforeSowingDays)), added].reduce((a, b) => a.isAfter(b) ? a : b);
  out.addAll(
    scheduleSteps(
      crop: crop,
      steps: const [
        StepSpec(
          'soil_test',
          0,
          LText('Get a soil test', 'مٹی کا ٹیسٹ کروائیں'),
          detail: LText(
            'Take a soil sample from 8–10 spots of the field (0–15 cm deep), mix it, and take about half a kilo to a soil lab. Then scan or type the report in Soil Analysis: the fertiliser doses follow it.',
            'کھیت کی 8 سے 10 جگہوں سے (0 سے 15 سینٹی میٹر گہرائی) مٹی لیں، ملا کر تقریباً آدھا کلو مٹی لیبارٹری لے جائیں۔ پھر رپورٹ مٹی کے تجزیے میں اسکین کریں یا لکھیں: کھاد کی مقدار اسی کے مطابق ہو گی۔',
          ),
        ),
      ],
      start: testStart,
      kind: TaskKind.soil,
      actions: [
        ...actions.where((a) => a.type == 'note' && a.stepId == 'soil_test' && !isReschedule(a)).map(
          (a) => CropAction(
            id: a.id,
            cropId: a.cropId,
            type: 'fertilizer',
            stepId: a.stepId,
            completedAt: a.completedAt,
          ),
        ),
        ...actions.where((a) => isReschedule(a)),
        if (fresh)
          CropAction(
            id: 'soil_${soil.analysisId ?? 'report'}',
            cropId: crop.id,
            type: 'fertilizer',
            stepId: 'soil_test',
            completedAt: soil.lastTestAt!,
          ),
      ],
      window: rules.dueWindowDays,
      today: today,
      mergeLate: false,
      lastUseful: (_, _) => harvestFrom,
    ),
  );
  if (soil.fixes.isNotEmpty) {
    final key = (soil.analysisId ?? 'report').replaceAll(RegExp(r'[^A-Za-z0-9]'), '');
    final short = key.length > 8 ? key.substring(0, 8) : key;
    final from = [day0, if (soil.lastTestAt != null) day(soil.lastTestAt!), added].reduce((a, b) => a.isAfter(b) ? a : b);
    out.addAll(
      scheduleSteps(
        crop: crop,
        steps: [
          for (var i = 0; i < soil.fixes.length; i++)
            () {
              final f = soil.fixes[i];
              final amount = f.bagsPerAcre != null
                  ? LText('${_num(f.bagsPerAcre!)} bags per acre', '${_num(f.bagsPerAcre!)} بوری فی ایکڑ')
                  : f.kgPerAcre != null
                  ? LText('${_num(f.kgPerAcre!)} kg per acre', '${_num(f.kgPerAcre!)} کلو فی ایکڑ')
                  : null;
              final timing = f.timing?.trim() ?? '';
              final parts = [amount, if (timing.isNotEmpty) LText(timing, timing)].whereType<LText>().toList();
              return StepSpec(
                'soil_fix_${i + 1}_$short',
                0,
                LText('Soil report: ${f.name}', 'مٹی کی رپورٹ: ${f.name}'),
                detail: parts.isEmpty
                    ? null
                    : LText(parts.map((p) => p.en).join(' · '), parts.map((p) => p.ur).join(' · ')),
              );
            }(),
        ],
        start: from,
        kind: TaskKind.soil,
        actions: actions,
        window: rules.dueWindowDays,
        today: today,
        mergeLate: false,
        lastUseful: (_, _) => harvestFrom.subtract(const Duration(days: 14)),
      ),
    );
  }
  return out;
}
