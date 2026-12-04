import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:intl/intl.dart' show DateFormat;

import '../../../core/l10n/app_strings.dart';
import '../../../shared/widgets/widgets.dart';
import '../engine/crop_engine.dart';
import '../models/crop_calendar.dart';
import '../models/crop_models.dart';
import 'crop_widgets.dart';

/// The crop's whole season as dated events: the best sowing time, the
/// sowing (or transplanting) day, each growth stage, every irrigation and
/// fertiliser step (with its live state and any new date), and the harvest
/// window. One model feeds the season chart, the month calendar and the
/// "what to do when" list, so all three always agree.

enum SeasonLane { sowing, stage, water, fertiliser, protection, harvest }

enum SeasonEventKind { sowWindow, sown, stage, irrigation, fertiliser, soil, spray, care, check, harvestWindow, harvested }

SeasonEventKind eventKindOf(CropTask t) => switch (t.kind) {
  TaskKind.irrigation => SeasonEventKind.irrigation,
  TaskKind.nutrient => SeasonEventKind.fertiliser,
  TaskKind.soil => SeasonEventKind.soil,
  TaskKind.spray => SeasonEventKind.spray,
  TaskKind.care => SeasonEventKind.care,
  TaskKind.check => SeasonEventKind.check,
};

class SeasonEvent {
  final SeasonEventKind kind;
  final DateTime from;

  /// Last day of a span (sowing window, stage, harvest window); null for a
  /// one-day event.
  final DateTime? to;
  final StageSpec? stage;
  final int stageIndex;
  final CropTask? task;
  const SeasonEvent(this.kind, this.from, {this.to, this.stage, this.stageIndex = 0, this.task});

  DateTime get end => to ?? from;
  bool get isSpan => to != null;

  SeasonLane get lane => switch (kind) {
    SeasonEventKind.sowWindow || SeasonEventKind.sown => SeasonLane.sowing,
    SeasonEventKind.stage => SeasonLane.stage,
    SeasonEventKind.irrigation => SeasonLane.water,
    SeasonEventKind.fertiliser || SeasonEventKind.soil => SeasonLane.fertiliser,
    SeasonEventKind.spray || SeasonEventKind.care || SeasonEventKind.check => SeasonLane.protection,
    SeasonEventKind.harvestWindow || SeasonEventKind.harvested => SeasonLane.harvest,
  };

  bool covers(DateTime d) {
    final x = day(d);
    return !x.isBefore(day(from)) && !x.isAfter(day(end));
  }

  /// Starts on [d] (a span counts on its first day only).
  bool startsOn(DateTime d) => day(from) == day(d);

  /// Something the farmer still has to do and is late with.
  bool get late => task != null && (task!.state == TaskState.overdue || task!.state == TaskState.missed);
}

class SeasonPlan {
  final CropDashboard dash;
  final CropSpec spec;
  final DateTime day0;

  /// The sowing window nearest the crop's day 0, for the farmer's province.
  final SowingCheck sowing;
  final String province;

  /// The chart's first and last day.
  final DateTime start, end;
  final List<SeasonEvent> events;

  const SeasonPlan._(this.dash, this.spec, this.day0, this.sowing, this.province, this.start, this.end, this.events);

  /// Null when the crop has no calendar.
  static SeasonPlan? of(CropDashboard dash, {String? province}) {
    final spec = dash.spec;
    if (spec == null) return null;
    final prov = province ?? 'Punjab';
    final c = dash.crop;
    final day0 = day(c.sowingDate);
    final sowing = checkSowingDate(spec, prov, day0);
    final harvestFrom = dash.harvest?.from ?? day0.add(Duration(days: spec.durationMin));
    final harvestTo = dash.harvest?.to ?? day0.add(Duration(days: spec.durationMax));
    final events =
        <SeasonEvent>[
          SeasonEvent(SeasonEventKind.sowWindow, sowing.dates.start, to: sowing.dates.end),
          SeasonEvent(SeasonEventKind.sown, day0),
          for (var i = 0; i < spec.stages.length; i++)
            SeasonEvent(
              SeasonEventKind.stage,
              day0.add(Duration(days: spec.stages[i].from)),
              to: day0.add(
                Duration(
                  days: i == spec.stages.length - 1
                      ? math.max(spec.stages[i].to, spec.stages[i].from)
                      : math.max(spec.stages[i].from, spec.stages[i + 1].from - 1),
                ),
              ),
              stage: spec.stages[i],
              stageIndex: i,
            ),
          for (final t in dash.irrigations) SeasonEvent(SeasonEventKind.irrigation, _dateOf(t), task: t),
          for (final t in dash.nutrients) SeasonEvent(SeasonEventKind.fertiliser, _dateOf(t), task: t),
          for (final t in dash.soil) SeasonEvent(SeasonEventKind.soil, _dateOf(t), task: t),
          for (final course in dash.courses)
            for (final t in course.tasks) SeasonEvent(eventKindOf(t), _dateOf(t), task: t),
          SeasonEvent(SeasonEventKind.harvestWindow, harvestFrom, to: harvestTo),
          if (c.actualHarvestDate != null) SeasonEvent(SeasonEventKind.harvested, day(c.actualHarvestDate!)),
        ]..sort((a, b) {
          final d = a.from.compareTo(b.from);
          return d != 0 ? d : a.kind.index.compareTo(b.kind.index);
        });
    final first = [sowing.dates.start, day0].reduce((a, b) => a.isBefore(b) ? a : b);
    final last = [harvestTo, for (final e in events) e.end].reduce((a, b) => a.isAfter(b) ? a : b);
    return SeasonPlan._(
      dash,
      spec,
      day0,
      sowing,
      prov,
      first.subtract(const Duration(days: 4)),
      last.add(const Duration(days: 6)),
      events,
    );
  }

  /// A done step sits on the day it was done.
  static DateTime _dateOf(CropTask t) => day(t.doneBy?.completedAt ?? t.dueDate);

  int get days => end.difference(start).inDays + 1;

  List<SeasonEvent> on(DateTime d) => events.where((e) => e.isSpan ? e.covers(d) : e.startsOn(d)).toList();

  /// The growth stage on [d], if inside the season.
  SeasonEvent? stageOn(DateTime d) => events.where((e) => e.kind == SeasonEventKind.stage && e.covers(d)).firstOrNull;
}

// ───────────────────────────── shared look ──────────────────────────────────

const stagePalette = [
  ZaraiColors.leaf,
  ZaraiColors.nehar,
  Color(0xFF0B7A75),
  ZaraiColors.wheat,
  ZaraiColors.sarson,
  ZaraiColors.harvest,
  ZaraiColors.soil,
  ZaraiColors.berry,
];

Color stageColor(int i) => stagePalette[i % stagePalette.length];

Color laneColor(SeasonLane l) => switch (l) {
  SeasonLane.sowing => ZaraiColors.nehar,
  SeasonLane.stage => ZaraiColors.leaf,
  SeasonLane.water => ZaraiColors.rain,
  SeasonLane.fertiliser => ZaraiColors.sarson,
  SeasonLane.protection => ZaraiColors.berry,
  SeasonLane.harvest => ZaraiColors.harvest,
};

IconData laneIcon(SeasonLane l) => switch (l) {
  SeasonLane.sowing => ZIcons.crop,
  SeasonLane.stage => ZIcons.chart,
  SeasonLane.water => ZIcons.rain,
  SeasonLane.fertiliser => ZIcons.lab,
  SeasonLane.protection => ZIcons.spray,
  SeasonLane.harvest => ZIcons.grain,
};

String laneLabel(BuildContext context, SeasonLane l) => context.tr('m3_sp_lane_${l.name}');

/// The colour of a step mark for its state.
Color taskColor(CropTask t) => switch (t.state) {
  TaskState.done => ZaraiColors.healthy,
  TaskState.overdue => ZaraiColors.blight,
  TaskState.missed => ZaraiColors.matti,
  TaskState.postponed => ZaraiColors.sky,
  _ => switch (t.kind) {
    TaskKind.irrigation => ZaraiColors.rain,
    TaskKind.nutrient || TaskKind.soil => ZaraiColors.sarson,
    TaskKind.spray || TaskKind.care || TaskKind.check => ZaraiColors.berry,
  },
};

/// Icon of a step's kind.
IconData taskIcon(CropTask t) => switch (t.kind) {
  TaskKind.irrigation => ZIcons.rain,
  TaskKind.nutrient => ZIcons.lab,
  TaskKind.soil => ZIcons.lab,
  TaskKind.spray => ZIcons.spray,
  TaskKind.care => ZIcons.treatment,
  TaskKind.check => ZIcons.camera,
};

Color eventColor(SeasonEvent e) => switch (e.kind) {
  SeasonEventKind.stage => stageColor(e.stageIndex),
  _ when e.task != null => taskColor(e.task!),
  SeasonEventKind.sown => ZaraiColors.neharDeep,
  SeasonEventKind.harvested => ZaraiColors.healthy,
  _ => laneColor(e.lane),
};

String eventTitle(BuildContext context, SeasonPlan plan, SeasonEvent e) {
  final lang = langOf(context);
  return switch (e.kind) {
    SeasonEventKind.sowWindow => context.tr('m3_sp_best_sow_${plan.spec.day0}'),
    SeasonEventKind.sown => context.tr('m3_sp_day0_${plan.spec.day0}'),
    SeasonEventKind.stage => e.stage!.name.of(lang),
    _ when e.task != null => e.task!.step.name.of(lang),
    SeasonEventKind.harvestWindow => context.tr('m3_harvest_window'),
    SeasonEventKind.harvested => context.tr('m3_sp_harvested'),
    _ => '',
  };
}

/// "12 Nov" or "12 Nov – 3 Dec".
String eventDates(BuildContext context, SeasonEvent e) => e.isSpan && day(e.from) != day(e.end)
    ? '${fmtDate(context, e.from)} – ${fmtDate(context, e.end)}'
    : fmtDate(context, e.from);

/// The state of a step as a short pill label and tone.
(String, ZTone)? taskPill(BuildContext context, CropTask t) => switch (t.state) {
  TaskState.done => (context.tr('m3_task_done'), ZTone.good),
  TaskState.overdue => (context.tr('m3_sp_new_date'), ZTone.bad),
  TaskState.missed when t.closedReason == 'before_tracking' => null,
  TaskState.missed when t.mergedInto != null => (context.tr('m3_sp_pill_with_next'), ZTone.warn),
  TaskState.missed => (context.tr('m3_task_missed'), ZTone.neutral),
  TaskState.postponed => (context.tr('m3_task_postponed'), ZTone.info),
  TaskState.due =>
    t.lateDays(DateTime.now()) > 0
        ? (context.tr('m3_task_late', {'n': '${t.lateDays(DateTime.now())}'}), ZTone.warn)
        : (context.tr('m3_sp_due_now'), ZTone.warn),
  TaskState.upcoming => null,
};

/// The warning under a step that missed its deadline, was held for rain,
/// or may be rained on, else null.
(String, ZTone)? taskWarning(BuildContext context, CropTask t) {
  final now = DateTime.now();
  switch (t.state) {
    case TaskState.overdue:
      return (
        context.tr('m3_sp_missed_deadline', {
          'deadline': fmtDate(context, t.deadline),
          'date': '${fmtDate(context, t.dueDate)} (${relDays(context, t.daysFrom(now))})',
        }),
        ZTone.bad,
      );
    case TaskState.missed when t.closedReason == 'before_tracking':
      return (context.tr('m3_sp_before_added', {'date': fmtDate(context, t.plannedDue)}), ZTone.neutral);
    case TaskState.missed when t.mergedInto != null:
      return (
        context.tr('m3_sp_merged', {
          'date': fmtDate(context, t.plannedDue),
          'step': t.mergedInto!.name.of(langOf(context)),
          'on': '${fmtDate(context, t.dueDate)} (${relDays(context, t.daysFrom(now))})',
        }),
        ZTone.warn,
      );
    case TaskState.missed when t.closedReason == 'phi':
      return (context.tr('m3_sp_phi_blocked', {'date': fmtDate(context, t.plannedDue)}), ZTone.bad);
    case TaskState.missed when t.closedReason == 'closed':
      return (context.tr('m3_sp_course_closed'), ZTone.neutral);
    case TaskState.missed:
      return (context.tr('m3_sp_too_late', {'date': fmtDate(context, t.plannedDue)}), ZTone.neutral);
    case TaskState.postponed:
      return (
        context.tr(switch (t.postponeReason) {
          'rain_last48' => 'm3_sp_rain_fell',
          'waterlogged' => 'm3_sp_waterlogged',
          'wind' => 'm3_sp_windy',
          _ => t.kind == TaskKind.irrigation ? 'm3_sp_rain_coming' : 'm3_sp_rain_washes',
        }, {
          'mm': '${(t.rainMm ?? 0).round()}',
          'date': '${fmtDate(context, t.dueDate)} (${relDays(context, t.daysFrom(now))})',
        }),
        ZTone.info,
      );
    case TaskState.due when t.lateDays(now) > 0:
      return (context.tr('m3_sp_do_by', {'date': fmtDate(context, t.deadline)}), ZTone.warn);
    case TaskState.due || TaskState.upcoming when t.movedReason != null:
      return (
        context.tr('m3_sp_moved_by_you', {
          'reason': context.tr('m3_mv_reason_${t.movedReason}'),
          'date': fmtDate(context, t.dueDate),
        }),
        ZTone.info,
      );
    case TaskState.due || TaskState.upcoming when t.rainExpectedMm != null:
      return (context.tr('m3_sp_rain_on_day', {'mm': '${t.rainExpectedMm!.round()}'}), ZTone.info);
    default:
      return null;
  }
}

// ─────────────────────────────── season chart ───────────────────────────────

/// A Gantt chart of the season: one lane each for sowing, growth stages,
/// irrigation, fertiliser and harvest, with a "today" line. Scrolls
/// sideways on a narrow phone (opens on today); tap a mark for details.
class SeasonChart extends StatefulWidget {
  final SeasonPlan plan;
  final ValueChanged<SeasonEvent>? onTapEvent;
  const SeasonChart({super.key, required this.plan, this.onTapEvent});

  @override
  State<SeasonChart> createState() => _SeasonChartState();
}

class _SeasonChartState extends State<SeasonChart> {
  final _scroll = ScrollController();
  bool _placed = false;

  static const _lanes = SeasonLane.values;

  @override
  void dispose() {
    _scroll.dispose();
    super.dispose();
  }

  double get _axisH => 22.h;
  double get _laneH => 34.h;
  double get _footH => 20.h;

  @override
  Widget build(BuildContext context) {
    final plan = widget.plan;
    final rtl = Directionality.of(context) == TextDirection.rtl;
    final lang = langOf(context);
    return LayoutBuilder(
      builder: (context, box) {
        final labelW = 74.w;
        final avail = box.maxWidth - labelW;
        // The whole season fits the width when it can (1.15 px a day at least;
        // a year-long crop like sugarcane scrolls).
        final ppd = math.max(avail / plan.days, 1.15);
        final width = ppd * plan.days;
        final height = _axisH + _laneH * _lanes.length + _footH;
        if (!_placed) {
          _placed = true;
          WidgetsBinding.instance.addPostFrameCallback((_) {
            if (!_scroll.hasClients) return;
            final today = day(DateTime.now()).difference(plan.start).inDays * ppd;
            final target = (today - avail / 3).clamp(0.0, _scroll.position.maxScrollExtent);
            _scroll.jumpTo(target);
          });
        }
        return Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            SizedBox(
              width: labelW,
              child: Column(
                children: [
                  SizedBox(height: _axisH),
                  for (final l in _lanes)
                    SizedBox(
                      height: _laneH,
                      child: Row(
                        children: [
                          Icon(laneIcon(l), size: 15.sp, color: laneColor(l)),
                          Gap(4.w),
                          Expanded(
                            child: Text(
                              laneLabel(context, l),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: ZType.caption.copyWith(fontWeight: FontWeight.w600, color: ZaraiColors.ink),
                            ),
                          ),
                        ],
                      ),
                    ),
                ],
              ),
            ),
            Expanded(
              child: SingleChildScrollView(
                controller: _scroll,
                scrollDirection: Axis.horizontal,
                child: GestureDetector(
                  behavior: HitTestBehavior.opaque,
                  onTapUp: widget.onTapEvent == null
                      ? null
                      : (d) {
                          final e = _hit(d.localPosition, width, ppd, rtl);
                          if (e != null) widget.onTapEvent!(e);
                        },
                  child: Semantics(
                    label: context.tr('m3_sp_chart'),
                    child: CustomPaint(
                      size: Size(width, height),
                      painter: _ChartPainter(
                        plan: plan,
                        ppd: ppd,
                        rtl: rtl,
                        lang: lang,
                        today: day(DateTime.now()),
                        axisH: _axisH,
                        laneH: _laneH,
                        todayLabel: context.tr('m3_sp_today'),
                        stageNames: [for (final s in plan.spec.stages) s.name.of(lang)],
                        harvestLabel: laneLabel(context, SeasonLane.harvest),
                        fontSize: 10.5.sp,
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ],
        );
      },
    );
  }

  SeasonEvent? _hit(Offset p, double width, double ppd, bool rtl) {
    final lane = ((p.dy - _axisH) / _laneH).floor();
    if (lane < 0 || lane >= _lanes.length) return null;
    final v = rtl ? width - p.dx : p.dx;
    final at = widget.plan.start.add(Duration(days: (v / ppd).floor()));
    final inLane = widget.plan.events.where((e) => e.lane == _lanes[lane]).toList();
    SeasonEvent? best;
    var bestPx = 16.0;
    for (final e in inLane.where((e) => !e.isSpan)) {
      final px = (day(e.from).difference(day(at)).inDays * ppd).abs();
      if (px <= bestPx) {
        bestPx = px;
        best = e;
      }
    }
    return best ?? inLane.where((e) => e.isSpan && e.covers(at)).lastOrNull;
  }
}

class _ChartPainter extends CustomPainter {
  final SeasonPlan plan;
  final double ppd, axisH, laneH, fontSize;
  final bool rtl;
  final String lang, todayLabel, harvestLabel;
  final DateTime today;
  final List<String> stageNames;

  _ChartPainter({
    required this.plan,
    required this.ppd,
    required this.rtl,
    required this.lang,
    required this.today,
    required this.axisH,
    required this.laneH,
    required this.todayLabel,
    required this.stageNames,
    required this.harvestLabel,
    required this.fontSize,
  });

  late double _w;

  /// The app's text font, Nastaliq for Urdu (a canvas does not inherit it).
  TextStyle _style(Color color, FontWeight w) => TextStyle(
    fontFamily: ZaraiFonts.text,
    fontFamilyFallback: ZaraiFonts.textFallback,
    fontSize: fontSize,
    color: color,
    fontWeight: w,
    height: 1.1,
  );

  /// Centre of [d]'s day column.
  double _x(DateTime d) {
    final v = day(d).difference(plan.start).inDays * ppd + ppd / 2;
    return rtl ? _w - v : v;
  }

  /// Left / right edge of a span of days.
  (double, double) _span(DateTime a, DateTime b) {
    final x1 = _x(a) - (rtl ? -ppd / 2 : ppd / 2);
    final x2 = _x(b) + (rtl ? -ppd / 2 : ppd / 2);
    return (math.min(x1, x2), math.max(x1, x2));
  }

  double _laneMid(SeasonLane l) => axisH + laneH * l.index + laneH / 2;

  void _text(
    Canvas c,
    String s,
    Offset at, {
    Color color = ZaraiColors.matti,
    FontWeight w = FontWeight.w500,
    double? max,
    bool center = false,
  }) {
    final tp = TextPainter(
      text: TextSpan(text: s, style: _style(color, w)),
      textDirection: rtl ? TextDirection.rtl : TextDirection.ltr,
      maxLines: 1,
      ellipsis: '…',
    )..layout(maxWidth: max ?? double.infinity);
    tp.paint(c, center ? at - Offset(tp.width / 2, tp.height / 2) : at);
  }

  double _textW(String s, FontWeight w) => (TextPainter(
    text: TextSpan(text: s, style: _style(ZaraiColors.ink, w)),
    textDirection: TextDirection.ltr,
    maxLines: 1,
  )..layout()).width;

  @override
  void paint(Canvas canvas, Size size) {
    _w = size.width;
    final lanesBottom = axisH + laneH * SeasonLane.values.length;

    // Lane backgrounds.
    for (final l in SeasonLane.values) {
      if (l.index.isOdd) {
        canvas.drawRect(
          Rect.fromLTWH(0, axisH + laneH * l.index, size.width, laneH),
          Paint()..color = ZaraiColors.chunaDeep.withValues(alpha: 0.6),
        );
      }
    }

    // Months: a faint line and the month name at each 1st.
    final grid = Paint()
      ..color = ZaraiColors.rule
      ..strokeWidth = 1;
    final fmt = _monthFmt();
    var m = DateTime(plan.start.year, plan.start.month + 1, 1);
    if (DateTime(plan.start.year, plan.start.month + 1, 1).difference(plan.start).inDays > 12) {
      _text(canvas, fmt(plan.start), Offset(rtl ? _x(plan.start) - 40 : _x(plan.start), 4), max: 60);
    }
    while (!m.isAfter(plan.end)) {
      final x = _x(m) - (rtl ? -ppd / 2 : ppd / 2);
      canvas.drawLine(Offset(x, axisH - 4), Offset(x, lanesBottom), grid);
      // Kept inside the chart when a month starts near its edge.
      final lx = rtl ? math.max(x - 44, 0.0) : math.min(x + 3, _w - 42);
      _text(canvas, fmt(m), Offset(lx, 4), max: 42, w: FontWeight.w600);
      m = DateTime(m.year, m.month + 1, 1);
    }

    for (final e in plan.events) {
      switch (e.kind) {
        case SeasonEventKind.sowWindow:
          final y = _laneMid(SeasonLane.sowing);
          final (a, b) = _span(e.from, e.end);
          _bar(canvas, a, b, y, 12, ZaraiColors.nehar.withValues(alpha: 0.18));
          final (c, d) = _span(e.from, plan.sowing.dates.bestEnd);
          _bar(canvas, c, d, y, 12, ZaraiColors.nehar.withValues(alpha: 0.55));
        case SeasonEventKind.sown:
          _diamond(canvas, Offset(_x(e.from), _laneMid(SeasonLane.sowing)), 7, ZaraiColors.neharDeep);
        case SeasonEventKind.stage:
          final y = _laneMid(SeasonLane.stage);
          final (a, b) = _span(e.from, e.end);
          final now = e.covers(today);
          final color = stageColor(e.stageIndex);
          _bar(canvas, a + 0.5, b - 0.5, y, 20, color.withValues(alpha: now ? 1 : 0.72));
          final name = stageNames[e.stageIndex];
          final room = b - a - 6;
          if (room > _textW(name.length > 3 ? name.substring(0, 3) : name, FontWeight.w700) + 4) {
            _text(
              canvas,
              name,
              Offset((a + b) / 2, y),
              color: Colors.white,
              w: FontWeight.w700,
              max: room,
              center: true,
            );
          }
        case SeasonEventKind.irrigation:
        case SeasonEventKind.fertiliser:
        case SeasonEventKind.soil:
        case SeasonEventKind.spray:
        case SeasonEventKind.care:
        case SeasonEventKind.check:
          final t = e.task!;
          final lane = e.lane;
          final y = _laneMid(lane);
          final x = _x(e.from);
          if (t.rescheduled && t.state != TaskState.done) {
            // Where it was, and an arrow to the new date.
            final px = _x(t.plannedDue);
            final ghost = Paint()
              ..color = ZaraiColors.matti.withValues(alpha: 0.6)
              ..style = PaintingStyle.stroke
              ..strokeWidth = 1.4;
            canvas.drawCircle(Offset(px, y), 4.5, ghost);
            canvas.drawLine(Offset(px, y), Offset(x, y), ghost);
          }
          final color = taskColor(t);
          final r = t.step.critical ? 7.5 : 6.0;
          final filled = t.state != TaskState.upcoming;
          final p = Paint()..color = filled ? color : Colors.white;
          final stroke = Paint()
            ..color = color
            ..style = PaintingStyle.stroke
            ..strokeWidth = 2;
          if (lane == SeasonLane.water) {
            canvas.drawCircle(Offset(x, y), r, p);
            canvas.drawCircle(Offset(x, y), r, stroke);
          } else if (lane == SeasonLane.protection) {
            final d = r + 1;
            final path = Path()
              ..moveTo(x, y - d)
              ..lineTo(x + d, y)
              ..lineTo(x, y + d)
              ..lineTo(x - d, y)
              ..close();
            canvas.drawPath(path, p);
            canvas.drawPath(path, stroke);
          } else {
            final rect = RRect.fromRectAndRadius(
              Rect.fromCircle(center: Offset(x, y), radius: r - 0.5),
              const Radius.circular(3),
            );
            canvas.drawRRect(rect, p);
            canvas.drawRRect(rect, stroke);
          }
          if (t.state == TaskState.done) _check(canvas, Offset(x, y), r * 0.55);
          if (t.state == TaskState.overdue)
            _text(canvas, '!', Offset(x, y), color: Colors.white, w: FontWeight.w800, center: true);
        case SeasonEventKind.harvestWindow:
          final y = _laneMid(SeasonLane.harvest);
          final (a, b) = _span(e.from, e.end);
          _bar(canvas, a, b, y, 20, ZaraiColors.harvest.withValues(alpha: e.covers(today) ? 0.95 : 0.7));
          if (b - a > _textW(harvestLabel, FontWeight.w700) + 8) {
            _text(canvas, harvestLabel, Offset((a + b) / 2, y), color: Colors.white, w: FontWeight.w700, center: true);
          }
        case SeasonEventKind.harvested:
          _diamond(canvas, Offset(_x(e.from), _laneMid(SeasonLane.harvest)), 7, ZaraiColors.healthy);
      }
    }

    // Today.
    if (!today.isBefore(plan.start) && !today.isAfter(plan.end)) {
      final x = _x(today);
      final line = Paint()
        ..color = ZaraiColors.blight
        ..strokeWidth = 1.6;
      canvas.drawLine(Offset(x, axisH - 2), Offset(x, lanesBottom + 2), line);
      final tw = _textW(todayLabel, FontWeight.w700) + 10;
      final pill = RRect.fromRectAndRadius(
        Rect.fromCenter(center: Offset(x, lanesBottom + 10), width: tw, height: fontSize + 6),
        const Radius.circular(8),
      );
      canvas.drawRRect(pill, Paint()..color = ZaraiColors.blight);
      _text(canvas, todayLabel, pill.center, color: Colors.white, w: FontWeight.w700, center: true);
    }
  }

  String Function(DateTime) _monthFmt() {
    try {
      final f = DateFormat.MMM(lang);
      return f.format;
    } catch (_) {
      return (d) => '${d.month}';
    }
  }

  void _bar(Canvas c, double a, double b, double y, double h, Color color) => c.drawRRect(
    RRect.fromRectAndRadius(Rect.fromLTRB(a, y - h / 2, math.max(b, a + 2), y + h / 2), Radius.circular(h / 2.6)),
    Paint()..color = color,
  );

  void _diamond(Canvas c, Offset o, double r, Color color) {
    final path = Path()
      ..moveTo(o.dx, o.dy - r)
      ..lineTo(o.dx + r, o.dy)
      ..lineTo(o.dx, o.dy + r)
      ..lineTo(o.dx - r, o.dy)
      ..close();
    c.drawPath(path, Paint()..color = color);
    c.drawPath(
      path,
      Paint()
        ..color = Colors.white
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.5,
    );
  }

  void _check(Canvas c, Offset o, double r) {
    final path = Path()
      ..moveTo(o.dx - r, o.dy)
      ..lineTo(o.dx - r * 0.25, o.dy + r * 0.7)
      ..lineTo(o.dx + r, o.dy - r * 0.6);
    c.drawPath(
      path,
      Paint()
        ..color = Colors.white
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.8
        ..strokeCap = StrokeCap.round,
    );
  }

  @override
  bool shouldRepaint(_ChartPainter old) => old.plan != plan || old.ppd != ppd || old.rtl != rtl || old.today != today;
}

/// What the colours and marks of the chart and calendar mean.
class SeasonLegend extends StatelessWidget {
  const SeasonLegend({super.key});

  @override
  Widget build(BuildContext context) {
    Widget item(Widget mark, String key) => Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        mark,
        Gap(5.w),
        Text(context.tr(key), style: ZType.caption),
      ],
    );
    Widget dot(Color c, {bool ring = false, bool square = false}) => Container(
      width: 11.w,
      height: 11.w,
      decoration: BoxDecoration(
        color: ring ? Colors.white : c,
        shape: square ? BoxShape.rectangle : BoxShape.circle,
        borderRadius: square ? BorderRadius.circular(2.5) : null,
        border: Border.all(color: c, width: 2),
      ),
    );
    Widget band(Color c) => Container(
      width: 18.w,
      height: 9.w,
      decoration: BoxDecoration(color: c, borderRadius: BorderRadius.circular(4)),
    );
    return Wrap(
      spacing: 12.w,
      runSpacing: 6.h,
      children: [
        item(band(ZaraiColors.nehar.withValues(alpha: 0.55)), 'm3_sp_leg_best_sow'),
        item(dot(ZaraiColors.rain), 'm3_sp_leg_water'),
        item(dot(ZaraiColors.sarson, square: true), 'm3_sp_leg_fert'),
        item(
          Transform.rotate(
            angle: math.pi / 4,
            child: Container(width: 9.w, height: 9.w, color: ZaraiColors.berry),
          ),
          'm3_sp_leg_spray',
        ),
        item(dot(ZaraiColors.rain, ring: true), 'm3_sp_leg_coming'),
        item(dot(ZaraiColors.healthy), 'm3_sp_leg_done'),
        item(dot(ZaraiColors.blight), 'm3_sp_leg_new_date'),
        item(dot(ZaraiColors.matti), 'm3_sp_leg_missed'),
        item(band(ZaraiColors.harvest.withValues(alpha: 0.7)), 'm3_sp_leg_harvest'),
        item(Container(width: 2, height: 12.h, color: ZaraiColors.blight), 'm3_sp_today'),
      ],
    );
  }
}

// ─────────────────────────────── event rows ─────────────────────────────────

/// One event of the season, as a dated row: what, when, its state, any
/// warning (missed deadline + new date, rain), the dose or stage advice.
class SeasonEventRow extends StatelessWidget {
  final SeasonPlan plan;
  final SeasonEvent event;
  final VoidCallback? onDone;

  /// "Move date": the farmer picks a new date for a step not done yet.
  final VoidCallback? onMove;
  final bool showDate;
  const SeasonEventRow({
    super.key,
    required this.plan,
    required this.event,
    this.onDone,
    this.onMove,
    this.showDate = true,
  });

  @override
  Widget build(BuildContext context) {
    final lang = langOf(context);
    final e = event;
    final t = e.task;
    final color = eventColor(e);
    final now = DateTime.now();
    final planned = plan.dash.stage?.planned ?? false;
    final current = e.isSpan && e.covers(now) && (e.kind != SeasonEventKind.sowWindow || planned);
    final pill = t == null ? (current ? (context.tr('m3_sp_now'), ZTone.good) : null) : taskPill(context, t);
    final warn = t == null ? null : taskWarning(context, t);
    final detail = switch (e.kind) {
      SeasonEventKind.sowWindow => context.tr('m3_sp_sow_range', {
        'from': fmtDate(context, plan.sowing.dates.start),
        'best': fmtDate(context, plan.sowing.dates.bestEnd),
        'to': fmtDate(context, plan.sowing.dates.end),
      }),
      SeasonEventKind.sown => sowFitText(context, plan),
      SeasonEventKind.stage => e.stage!.tip.of(lang),
      SeasonEventKind.harvestWindow => _harvestTip(plan, lang),
      SeasonEventKind.harvested => null,
      _ => t == null || t.state == TaskState.done ? null : t.step.detail?.of(lang),
    };
    final watch = e.kind == SeasonEventKind.stage
        ? (plan.spec.watch[e.stage!.code] ?? const <LText>[])
        : const <LText>[];
    final date = t?.state == TaskState.done ? day(t!.doneBy!.completedAt) : e.from;
    return Padding(
      padding: EdgeInsets.symmetric(vertical: 10.h, horizontal: 12.w),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (showDate) ...[
            SizedBox(
              width: 44.w,
              child: Column(
                children: [
                  Text('${date.day}', style: ZType.h3.copyWith(color: e.late ? ZaraiColors.blight : ZaraiColors.ink)),
                  Text(_month(context, date), style: ZType.caption.copyWith(fontSize: 11.sp)),
                ],
              ),
            ),
            Gap(8.w),
          ],
          Container(
            width: 34.w,
            height: 34.w,
            decoration: BoxDecoration(color: color.withValues(alpha: 0.14), shape: BoxShape.circle),
            child: Icon(
              t?.state == TaskState.done
                  ? ZIcons.ok
                  : (t?.state == TaskState.overdue ? ZIcons.warning : (t == null ? laneIcon(e.lane) : taskIcon(t))),
              size: 18.sp,
              color: color,
            ),
          ),
          Gap(10.w),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(child: Text(eventTitle(context, plan, e), style: ZType.label)),
                    if (t != null && t.step.critical && t.state != TaskState.done) ...[
                      Gap(4.w),
                      ZStatusPill(label: context.tr('m3_critical'), tone: ZTone.warn),
                    ],
                    if (pill != null) ...[Gap(4.w), ZStatusPill(label: pill.$1, tone: pill.$2)],
                  ],
                ),
                Text(
                  [
                    eventDates(context, e),
                    if (e.isSpan) context.tr('m3_sp_n_days', {'n': '${e.end.difference(e.from).inDays + 1}'}),
                    if (t != null && t.state != TaskState.done && t.state != TaskState.missed)
                      relDays(context, t.daysFrom(now)),
                  ].join(' · '),
                  style: ZType.caption,
                ),
                if (warn != null) ...[
                  Gap(6.h),
                  Container(
                    width: double.infinity,
                    padding: EdgeInsets.symmetric(horizontal: 10.w, vertical: 7.h),
                    decoration: BoxDecoration(color: warn.$2.fill, borderRadius: BorderRadius.circular(10)),
                    child: Text(
                      warn.$1,
                      style: ZType.bodySm.copyWith(color: warn.$2.ink, fontWeight: FontWeight.w600),
                    ),
                  ),
                ],
                if (detail != null && detail.isNotEmpty) ...[Gap(4.h), Text(detail, style: ZType.bodySm)],
                if (watch.isNotEmpty) ...[
                  Gap(6.h),
                  Wrap(
                    spacing: 6.w,
                    runSpacing: 4.h,
                    children: [
                      for (final w in watch) ZStatusPill(label: w.of(lang), tone: ZTone.warn, icon: ZIcons.bug),
                    ],
                  ),
                ],
                if (t != null &&
                    ((onDone != null && (t.isOpen || t.state == TaskState.missed)) ||
                        (onMove != null && (t.isOpen || t.state == TaskState.upcoming)))) ...[
                  Gap(6.h),
                  Wrap(
                    spacing: 8.w,
                    runSpacing: 6.h,
                    children: [
                      if (onDone != null && (t.isOpen || t.state == TaskState.missed))
                        ZButton.tonal(
                          label: context.tr(t.kind == TaskKind.check ? 'm3_pp_check_now' : 'm3_mark_done'),
                          icon: t.kind == TaskKind.check ? ZIcons.camera : ZIcons.check,
                          expand: false,
                          height: 38,
                          onPressed: onDone,
                        ),
                      if (onMove != null && (t.isOpen || t.state == TaskState.upcoming))
                        ZButton.secondary(
                          label: context.tr('m3_mv_button'),
                          icon: ZIcons.calendar,
                          expand: false,
                          height: 38,
                          onPressed: onMove,
                        ),
                    ],
                  ),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }

  static String _month(BuildContext context, DateTime d) {
    try {
      return DateFormat.MMM(langOf(context)).format(d);
    } catch (_) {
      return '${d.month}';
    }
  }

  static String? _harvestTip(SeasonPlan plan, String lang) =>
      plan.spec.stages.where((s) => s.code == 'harvest').firstOrNull?.tip.of(lang);
}

/// How the crop's day 0 fits the best sowing time, in words.
String sowFitText(BuildContext context, SeasonPlan plan) {
  final d = plan.sowing.dates;
  final st = plan.dash.stage;
  final range = {'from': fmtDate(context, d.start), 'best': fmtDate(context, d.bestEnd), 'to': fmtDate(context, d.end)};
  final kind = plan.spec.day0;
  if (st != null && st.planned) {
    return context.tr(switch (plan.sowing.fit) {
      SowingFit.best => 'm3_fit_best',
      SowingFit.late => 'm3_fit_late',
      SowingFit.early => 'm3_fit_early',
      SowingFit.tooLate => 'm3_fit_too_late',
    }, range);
  }
  final days = switch (plan.sowing.fit) {
    SowingFit.early => d.start.difference(plan.day0).inDays,
    SowingFit.late || SowingFit.tooLate => plan.day0.difference(d.bestEnd).inDays,
    SowingFit.best => 0,
  };
  final text = context.tr('m3_sp_fit_${plan.sowing.fit.name}', {
    ...range,
    'n': '$days',
    'what': context.tr('m3_sp_day0_$kind'),
  });
  final late = plan.sowing.fit == SowingFit.late || plan.sowing.fit == SowingFit.tooLate;
  final note = late ? plan.spec.lateNote?.of(langOf(context)) : null;
  return note == null ? text : '$text $note';
}

ZTone sowFitTone(SowingFit f) => switch (f) {
  SowingFit.best => ZTone.good,
  SowingFit.late || SowingFit.early => ZTone.warn,
  SowingFit.tooLate => ZTone.bad,
};
