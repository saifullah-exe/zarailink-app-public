import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:intl/intl.dart' show DateFormat;

import '../../../core/l10n/app_strings.dart';
import '../../../shared/widgets/widgets.dart';
import '../engine/crop_engine.dart';
import '../models/crop_calendar.dart';
import '../models/crop_models.dart';
import '../models/crop_protection.dart';
import '../providers/crop_providers.dart';
import '../widgets/crop_widgets.dart';
import '../widgets/progress_check_in.dart';
import '../widgets/season_plan.dart';

/// The crop's whole season in three views:
/// - Calendar: a month calendar with every irrigation, fertiliser step,
///   stage, the best sowing time and the harvest window; tap a day.
/// - Plan: every event in date order with its state, new dates for missed
///   deadlines, rain holds, doses and what to watch for.
/// - Guide: everything the crop calendar knows about this crop.
class CropPlanScreen extends ConsumerWidget {
  final String cropId;
  final int initialTab;

  /// Open the Calendar on this day.
  final DateTime? focusDay;
  const CropPlanScreen({super.key, required this.cropId, this.initialTab = 0, this.focusDay});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final dash = ref.watch(cropDashboardProvider(cropId));
    final province = ref.watch(farmerAreaProvider).valueOrNull?.province;
    final rules = ref.watch(cropCalendarProvider).valueOrNull?.irrigation ?? const IrrigationRules();
    return DefaultTabController(
      length: 3,
      initialIndex: initialTab,
      child: ZScaffold(
        title: context.tr('m3_sp_title'),
        appBarBottom: TabBar(
          labelStyle: ZType.label,
          labelColor: ZaraiColors.nehar,
          unselectedLabelColor: ZaraiColors.matti,
          indicatorColor: ZaraiColors.nehar,
          tabs: [
            Tab(
              icon: Icon(ZIcons.calendar, size: 18.sp),
              text: context.tr('m3_sp_tab_calendar'),
            ),
            Tab(
              icon: Icon(ZIcons.list, size: 18.sp),
              text: context.tr('m3_sp_tab_plan'),
            ),
            Tab(
              icon: Icon(ZIcons.book, size: 18.sp),
              text: context.tr('m3_sp_tab_guide'),
            ),
          ],
        ),
        body: ZAsyncView<CropDashboard?>(
          value: dash,
          onRetry: () => ref.invalidate(cropDashboardProvider(cropId)),
          data: (d) {
            final plan = d == null ? null : SeasonPlan.of(d, province: province);
            if (d == null || plan == null) {
              return ZEmptyState(icon: ZIcons.crop, title: context.tr('m3_no_calendar'));
            }
            return TabBarView(
              children: [
                _CalendarTab(plan: plan, focusDay: focusDay),
                _PlanTab(plan: plan),
                ListView(
                  padding: EdgeInsets.fromLTRB(16.w, 12.h, 16.w, 32.h),
                  children: [CropGuideView(spec: plan.spec, province: plan.province, rules: rules)],
                ),
              ],
            );
          },
        ),
      ),
    );
  }
}

/// Logs a step from any view of the plan.
void _markDone(BuildContext context, WidgetRef ref, SeasonPlan plan, SeasonEvent e) =>
    markStepDone(context, ref, plan.dash, e.task!);

/// Gives a step a new date from any view of the plan.
VoidCallback? _mover(BuildContext context, WidgetRef ref, SeasonPlan plan, SeasonEvent e) =>
    e.task != null && plan.dash.crop.isActive ? () => moveStepDate(context, ref, plan.dash, e.task!) : null;

/// Details of one event in a sheet (tapped on the chart or calendar).
Future<void> showSeasonEventSheet(BuildContext context, WidgetRef ref, SeasonPlan plan, SeasonEvent e) =>
    showZSheet<void>(
      context,
      builder: (ctx) => SingleChildScrollView(
        padding: EdgeInsets.only(bottom: 16.h),
        child: SeasonEventRow(
          plan: plan,
          event: e,
          onDone: e.task != null && plan.dash.crop.isActive
              ? () {
                  Navigator.pop(ctx);
                  _markDone(context, ref, plan, e);
                }
              : null,
          onMove: e.task != null && plan.dash.crop.isActive
              ? () {
                  Navigator.pop(ctx);
                  moveStepDate(context, ref, plan.dash, e.task!);
                }
              : null,
        ),
      ),
    );

// ─────────────────────────────── calendar ───────────────────────────────────

class _CalendarTab extends ConsumerStatefulWidget {
  final SeasonPlan plan;
  final DateTime? focusDay;
  const _CalendarTab({required this.plan, this.focusDay});

  @override
  ConsumerState<_CalendarTab> createState() => _CalendarTabState();
}

class _CalendarTabState extends ConsumerState<_CalendarTab> {
  late DateTime _selected;
  late DateTime _month;

  DateTime get _first => DateTime(widget.plan.start.year, widget.plan.start.month);
  DateTime get _last => DateTime(widget.plan.end.year, widget.plan.end.month);

  @override
  void initState() {
    super.initState();
    final today = day(DateTime.now());
    final p = widget.plan;
    _selected = day(widget.focusDay ?? (today.isBefore(p.start) || today.isAfter(p.end) ? p.day0 : today));
    _month = DateTime(_selected.year, _selected.month);
  }

  void _go(int months) {
    final m = DateTime(_month.year, _month.month + months);
    if (m.isBefore(_first) || m.isAfter(_last)) return;
    setState(() => _month = m);
  }

  @override
  Widget build(BuildContext context) {
    final plan = widget.plan;
    final lang = langOf(context);
    final events = plan.on(_selected);
    final stage = plan.stageOn(_selected);
    final dayN = _selected.difference(plan.day0).inDays;
    final planned = plan.dash.stage?.planned ?? false;
    final shown = events
        .where((e) => e.kind != SeasonEventKind.stage || e.startsOn(_selected))
        .where((e) => e.kind != SeasonEventKind.sowWindow || planned)
        .toList();
    return ListView(
      padding: EdgeInsets.fromLTRB(12.w, 12.h, 12.w, 32.h),
      children: [
        ZPanel(
          padding: EdgeInsets.fromLTRB(8.w, 6.h, 8.w, 10.h),
          child: Column(
            children: [
              Row(
                children: [
                  IconButton(
                    tooltip: context.tr('m3_sp_prev_month'),
                    onPressed: _month.isAfter(_first) ? () => _go(-1) : null,
                    icon: Icon(
                      Directionality.of(context) == TextDirection.rtl ? Icons.chevron_right : Icons.chevron_left,
                    ),
                  ),
                  Expanded(
                    child: Text(_monthTitle(lang, _month), textAlign: TextAlign.center, style: ZType.h3),
                  ),
                  IconButton(
                    tooltip: context.tr('m3_sp_next_month'),
                    onPressed: _month.isBefore(_last) ? () => _go(1) : null,
                    icon: Icon(
                      Directionality.of(context) == TextDirection.rtl ? Icons.chevron_left : Icons.chevron_right,
                    ),
                  ),
                ],
              ),
              _MonthGrid(plan: plan, month: _month, selected: _selected, onTap: (d) => setState(() => _selected = d)),
            ],
          ),
        ),
        Gap(10.h),
        Padding(
          padding: EdgeInsets.symmetric(horizontal: 4.w),
          child: const SeasonLegend(),
        ),
        Gap(16.h),
        Text(_dayTitle(lang, _selected), style: ZType.h3),
        if (stage != null && dayN >= 0)
          Padding(
            padding: EdgeInsets.only(top: 2.h),
            child: Text(
              context.tr('m3_sp_day_stage', {'n': '$dayN', 'stage': stage.stage!.name.of(lang)}),
              style: ZType.label.copyWith(color: stageColor(stage.stageIndex)),
            ),
          ),
        Gap(8.h),
        ZPanel(
          padding: EdgeInsets.symmetric(vertical: 4.h),
          child: shown.isEmpty
              ? Padding(
                  padding: EdgeInsets.all(14.w),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(context.tr('m3_sp_nothing_today'), style: ZType.label),
                      if (stage != null) ...[Gap(4.h), Text(stage.stage!.tip.of(lang), style: ZType.bodySm)],
                    ],
                  ),
                )
              : Column(
                  children: [
                    for (var i = 0; i < shown.length; i++) ...[
                      if (i > 0) const Divider(height: 1),
                      SeasonEventRow(
                        plan: plan,
                        event: shown[i],
                        showDate: false,
                        onDone: shown[i].task != null && plan.dash.crop.isActive
                            ? () => _markDone(context, ref, plan, shown[i])
                            : null,
                        onMove: _mover(context, ref, plan, shown[i]),
                      ),
                    ],
                  ],
                ),
        ),
      ],
    );
  }

  static String _monthTitle(String lang, DateTime m) {
    try {
      return DateFormat.yMMMM(lang).format(m);
    } catch (_) {
      return '${m.month}/${m.year}';
    }
  }

  static String _dayTitle(String lang, DateTime d) {
    try {
      return DateFormat.MMMMEEEEd(lang).format(d);
    } catch (_) {
      return '${d.day}/${d.month}';
    }
  }
}

class _MonthGrid extends StatelessWidget {
  final SeasonPlan plan;
  final DateTime month, selected;
  final ValueChanged<DateTime> onTap;
  const _MonthGrid({required this.plan, required this.month, required this.selected, required this.onTap});

  @override
  Widget build(BuildContext context) {
    final lang = langOf(context);
    final first = DateTime(month.year, month.month);
    final lead = (first.weekday - DateTime.monday) % 7; // weeks start on Monday
    final daysIn = DateTime(month.year, month.month + 1, 0).day;
    final cells = (lead + daysIn + 6) ~/ 7 * 7;
    final today = day(DateTime.now());
    final best = plan.sowing.dates;
    // The sowing window matters only until the crop is sown.
    final showSow = plan.dash.stage?.planned ?? false;
    final harvest = plan.events.where((e) => e.kind == SeasonEventKind.harvestWindow).firstOrNull;
    return Column(
      children: [
        Row(
          children: [
            for (var i = 0; i < 7; i++)
              Expanded(
                child: Center(
                  child: FittedBox(
                    child: Text(
                      _weekday(lang, DateTime(2024, 1, 1 + i)),
                      style: ZType.caption.copyWith(fontWeight: FontWeight.w700),
                    ),
                  ),
                ),
              ),
          ],
        ),
        Gap(4.h),
        for (var w = 0; w < cells ~/ 7; w++)
          Row(
            children: [
              for (var i = 0; i < 7; i++)
                Expanded(
                  child: Builder(
                    builder: (context) {
                      final n = w * 7 + i - lead + 1;
                      if (n < 1 || n > daysIn) return SizedBox(height: 50.h);
                      final d = DateTime(month.year, month.month, n);
                      final inBest = showSow && !d.isBefore(best.start) && !d.isAfter(best.bestEnd);
                      final inSow = showSow && !d.isBefore(best.start) && !d.isAfter(best.end);
                      final inHarvest = harvest != null && harvest.covers(d);
                      final stage = plan.stageOn(d);
                      final marks = plan
                          .on(d)
                          .where((e) => !e.isSpan || (e.kind == SeasonEventKind.stage && e.startsOn(d)));
                      return _DayCell(
                        date: d,
                        selected: d == selected,
                        today: d == today,
                        fill: inHarvest
                            ? ZaraiColors.harvest.withValues(alpha: 0.16)
                            : inBest
                            ? ZaraiColors.nehar.withValues(alpha: 0.18)
                            : inSow
                            ? ZaraiColors.nehar.withValues(alpha: 0.07)
                            : null,
                        stageColor: stage == null ? null : stageColor(stage.stageIndex),
                        marks: [for (final e in marks) eventColor(e)],
                        late: marks.any((e) => e.task?.state == TaskState.overdue),
                        onTap: () => onTap(d),
                      );
                    },
                  ),
                ),
            ],
          ),
      ],
    );
  }

  static String _weekday(String lang, DateTime d) {
    try {
      return DateFormat.E(lang).format(d);
    } catch (_) {
      return '${d.weekday}';
    }
  }
}

class _DayCell extends StatelessWidget {
  final DateTime date;
  final bool selected, today, late;
  final Color? fill, stageColor;
  final List<Color> marks;
  final VoidCallback onTap;
  const _DayCell({
    required this.date,
    required this.selected,
    required this.today,
    required this.late,
    required this.fill,
    required this.stageColor,
    required this.marks,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      selected: selected,
      label: fmtDate(context, date, year: true),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(10),
        child: Container(
          height: 50.h,
          margin: EdgeInsets.all(1.5.w),
          decoration: BoxDecoration(
            color: selected ? ZaraiColors.nehar : fill,
            borderRadius: BorderRadius.circular(10),
            border: today && !selected ? Border.all(color: ZaraiColors.blight, width: 1.6) : null,
          ),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Text(
                '${date.day}',
                style: ZType.label.copyWith(
                  color: selected ? Colors.white : (late ? ZaraiColors.blight : ZaraiColors.ink),
                  fontWeight: today || selected ? FontWeight.w800 : FontWeight.w600,
                ),
              ),
              Gap(3.h),
              SizedBox(
                height: 7.w,
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    for (final c in marks.take(4))
                      Container(
                        width: 6.w,
                        height: 6.w,
                        margin: EdgeInsets.symmetric(horizontal: 1.w),
                        decoration: BoxDecoration(color: selected ? Colors.white : c, shape: BoxShape.circle),
                      ),
                  ],
                ),
              ),
              Gap(3.h),
              Container(
                height: 3,
                margin: EdgeInsets.symmetric(horizontal: 6.w),
                decoration: BoxDecoration(
                  color: stageColor?.withValues(alpha: selected ? 0.9 : 0.75) ?? Colors.transparent,
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

// ─────────────────────────────── plan list ──────────────────────────────────

enum _Filter { all, water, fertiliser, protection, stages }

class _PlanTab extends ConsumerStatefulWidget {
  final SeasonPlan plan;
  const _PlanTab({required this.plan});

  @override
  ConsumerState<_PlanTab> createState() => _PlanTabState();
}

class _PlanTabState extends ConsumerState<_PlanTab> {
  var _filter = _Filter.all;
  final _todayKey = GlobalKey();
  bool _jumped = false;

  bool _keep(SeasonEvent e) => switch (_filter) {
    _Filter.all => true,
    _Filter.water => e.kind == SeasonEventKind.irrigation,
    _Filter.fertiliser => e.kind == SeasonEventKind.fertiliser || e.kind == SeasonEventKind.soil,
    _Filter.protection => e.lane == SeasonLane.protection,
    _Filter.stages => e.lane == SeasonLane.stage || e.lane == SeasonLane.sowing || e.lane == SeasonLane.harvest,
  };

  @override
  Widget build(BuildContext context) {
    final plan = widget.plan;
    final today = day(DateTime.now());
    final list = plan.events.where(_keep).toList();
    // Open steps that missed their deadline first, then everything by date.
    final urgent = list
        .where((e) => e.task?.state == TaskState.overdue || e.task?.state == TaskState.postponed)
        .toList();
    // The "today" line sits before the first thing that starts today or later.
    final todayAt = list.indexWhere((e) => !day(e.from).isBefore(today));
    if (!_jumped) {
      _jumped = true;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        final c = _todayKey.currentContext;
        if (c != null) Scrollable.ensureVisible(c, alignment: 0.05);
      });
    }
    final rows = <Widget>[];
    for (var i = 0; i < list.length; i++) {
      if (i == todayAt) rows.add(_TodayMark(key: _todayKey));
      final e = list[i];
      rows.add(
        ZPanel(
          padding: EdgeInsets.zero,
          child: SeasonEventRow(
            plan: plan,
            event: e,
            onDone: e.task != null && plan.dash.crop.isActive ? () => _markDone(context, ref, plan, e) : null,
            onMove: _mover(context, ref, plan, e),
          ),
        ),
      );
      rows.add(Gap(8.h));
    }
    if (todayAt < 0) rows.add(_TodayMark(key: _todayKey));
    // Built in full (a season is a few dozen rows) so "today" can be scrolled to.
    return SingleChildScrollView(
      padding: EdgeInsets.fromLTRB(12.w, 12.h, 12.w, 32.h),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          ZChoiceChips<_Filter>(
            options: _Filter.values,
            selected: _filter,
            labelOf: (f) => context.tr('m3_sp_filter_${f.name}'),
            onSelected: (f) => setState(() => _filter = f),
          ),
          Gap(12.h),
          if (urgent.isNotEmpty) ...[
            ZBanner(
              tone: ZTone.bad,
              icon: ZIcons.warning,
              message: context.tr('m3_sp_urgent', {'n': '${urgent.length}'}),
            ),
            Gap(12.h),
          ],
          ...rows,
        ],
      ),
    );
  }
}

class _TodayMark extends StatelessWidget {
  const _TodayMark({super.key});

  @override
  Widget build(BuildContext context) => Padding(
    padding: EdgeInsets.symmetric(vertical: 8.h),
    child: Row(
      children: [
        Container(
          padding: EdgeInsets.symmetric(horizontal: 10.w, vertical: 3.h),
          decoration: BoxDecoration(color: ZaraiColors.blight, borderRadius: BorderRadius.circular(10)),
          child: Text(
            '${context.tr('m3_sp_today')} · ${fmtDate(context, DateTime.now())}',
            style: ZType.caption.copyWith(color: Colors.white, fontWeight: FontWeight.w700),
          ),
        ),
        Gap(8.w),
        const Expanded(child: Divider(color: ZaraiColors.blight, thickness: 1.2)),
      ],
    ),
  );
}

// ─────────────────────────────── crop guide ─────────────────────────────────

/// Everything the crop calendar holds for one crop: season, duration,
/// sowing time per province, each growth stage with its advice and what to
/// watch for, the irrigation and fertiliser plan with doses, harvest advice
/// and the sources. Day numbers count from the crop's day 0.
class CropGuideView extends ConsumerWidget {
  final CropSpec spec;
  final String? province;
  final IrrigationRules rules;
  const CropGuideView({super.key, required this.spec, this.province, this.rules = const IrrigationRules()});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final lang = langOf(context);
    final book = ref.watch(protectionBookProvider).valueOrNull;
    final fert = ref.watch(cropCalendarProvider).valueOrNull?.fertilizer ?? const FertilizerRules();
    final problems = book?.problemsOf(spec.key) ?? const <ProtectProblem>[];
    final harvest = spec.stages.where((s) => s.code == 'harvest').firstOrNull;
    String md(MonthDay m) => fmtDate(context, DateTime(2024, m.month, m.day));
    Widget section(String title, IconData icon, Color color, List<Widget> children) => Padding(
      padding: EdgeInsets.only(bottom: 14.h),
      child: ZPanel(
        padding: EdgeInsets.all(14.w),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                ZIconDisc(icon: icon, color: color, size: 36),
                Gap(10.w),
                Expanded(child: Text(title, style: ZType.h3)),
              ],
            ),
            Gap(10.h),
            ...children,
          ],
        ),
      ),
    );
    Widget dayRow(String days, String title, {String? body, Widget? trailing, List<Widget> extra = const []}) =>
        Padding(
          padding: EdgeInsets.only(bottom: 10.h),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                constraints: BoxConstraints(minWidth: 62.w),
                padding: EdgeInsets.symmetric(horizontal: 6.w, vertical: 3.h),
                decoration: BoxDecoration(color: ZaraiColors.chunaDeep, borderRadius: BorderRadius.circular(8)),
                child: Text(
                  days,
                  textAlign: TextAlign.center,
                  style: ZType.caption.copyWith(fontWeight: FontWeight.w700),
                ),
              ),
              Gap(10.w),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Expanded(child: Text(title, style: ZType.label)),
                        ?trailing,
                      ],
                    ),
                    if (body != null && body.isNotEmpty) Text(body, style: ZType.bodySm),
                    ...extra,
                  ],
                ),
              ),
            ],
          ),
        );
    // "Sowing date" in the middle of an English sentence reads "sowing date".
    final label = day0Label(context, spec);
    final day0 = lang == 'en' ? label.toLowerCase() : label;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        section(spec.name.of(lang), ZIcons.crop, ZaraiColors.nehar, [
          ZInfoRow(
            icon: ZIcons.calendar,
            label: context.tr('m3_sp_g_season'),
            value: context.tr('m3_season_${spec.season}'),
          ),
          ZInfoRow(
            icon: ZIcons.clock,
            label: context.tr('m3_sp_g_duration'),
            value: context.tr('m3_sp_n_to_m_days', {'a': '${spec.durationMin}', 'b': '${spec.durationMax}'}),
          ),
          ZInfoRow(icon: ZIcons.crop, label: context.tr('m3_sp_g_day0'), value: label),
          ZInfoRow(
            icon: ZIcons.temperature,
            label: context.tr('m3_sp_g_germ'),
            value: '${spec.germMinC.round()}–${spec.germMaxC.round()} °C',
            valueDirection: TextDirection.ltr,
          ),
          ZInfoRow(
            icon: ZIcons.rain,
            label: context.tr('m3_sp_g_counts'),
            value: context.tr('m3_sp_g_counts_v', {'w': '${spec.irrigations.length}', 'f': '${spec.nutrients.length}'}),
          ),
          Gap(6.h),
          Text(context.tr('m3_sp_g_day_note', {'day0': day0}), style: ZType.caption),
        ]),
        section(context.tr('m3_sp_g_sowing'), ZIcons.calendar, ZaraiColors.leaf, [
          for (final e in spec.sowing.entries)
            Padding(
              padding: EdgeInsets.only(bottom: 10.h),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Text(context.trValue(e.key), style: ZType.label),
                      if (e.key == province) ...[
                        Gap(6.w),
                        ZStatusPill(label: context.tr('m3_sp_your_province'), tone: ZTone.good),
                      ],
                    ],
                  ),
                  for (final w in e.value)
                    Text(
                      '${context.tr('m3_season_${w.season}')}: ${context.tr('m3_sp_sow_range', {'from': md(w.start), 'best': md(w.bestEnd), 'to': md(w.end)})}',
                      style: ZType.bodySm,
                    ),
                ],
              ),
            ),
          if (spec.lateNote != null) ZBanner(tone: ZTone.warn, icon: ZIcons.clock, message: spec.lateNote!.of(lang)),
        ]),
        section(context.tr('m3_timeline'), ZIcons.chart, ZaraiColors.leaf, [
          for (var i = 0; i < spec.stages.length; i++)
            dayRow(
              context.tr('m3_sp_day_range', {'a': '${spec.stages[i].from}', 'b': '${spec.stages[i].to}'}),
              spec.stages[i].name.of(lang),
              body: spec.stages[i].tip.of(lang),
              trailing: Container(
                width: 10.w,
                height: 10.w,
                decoration: BoxDecoration(color: stageColor(i), shape: BoxShape.circle),
              ),
              extra: [
                if ((spec.watch[spec.stages[i].code] ?? const []).isNotEmpty)
                  Padding(
                    padding: EdgeInsets.only(top: 4.h),
                    child: Wrap(
                      spacing: 6.w,
                      runSpacing: 4.h,
                      children: [
                        for (final w in spec.watch[spec.stages[i].code]!)
                          ZStatusPill(label: w.of(lang), tone: ZTone.warn, icon: ZIcons.bug),
                      ],
                    ),
                  ),
              ],
            ),
        ]),
        section(context.tr('m3_sp_g_water'), ZIcons.rain, ZaraiColors.rain, [
          for (final s in spec.irrigations)
            dayRow(
              context.tr('m3_sp_day_n', {'n': '${s.day}'}),
              s.name.of(lang),
              body: s.detail?.of(lang),
              trailing: s.critical ? ZStatusPill(label: context.tr('m3_critical'), tone: ZTone.warn) : null,
            ),
          ZBanner(
            tone: ZTone.info,
            icon: ZIcons.cloudRain,
            message: context.tr('m3_sp_g_rain_rule', {
              'a': rules.skipIfRainNext24Mm.round().toString(),
              'b': rules.skipIfRainLast48Mm.round().toString(),
            }),
          ),
          Gap(8.h),
          Text(
            context.tr('m3_sp_g_deadline_rule', {'w': '${rules.dueWindowDays}', 'm': '${rules.missedAfterDays}'}),
            style: ZType.caption,
          ),
        ]),
        section(context.tr('m3_sp_g_fert'), ZIcons.lab, ZaraiColors.sarson, [
          for (final s in spec.nutrients)
            dayRow(context.tr('m3_sp_day_n', {'n': '${s.day}'}), s.name.of(lang), body: s.detail?.of(lang)),
          ZBanner(
            tone: ZTone.info,
            icon: ZIcons.cloudRain,
            message: context.tr('m3_sp_g_fert_rain_rule', {
              'a': fert.skipIfRainNext24Mm.round().toString(),
              'b': fert.skipIfRainLast48Mm.round().toString(),
            }),
          ),
          Gap(8.h),
          ZBanner(tone: ZTone.info, icon: ZIcons.soil, message: context.tr('m3_sp_g_soil_note')),
        ]),
        if (problems.isNotEmpty)
          section(context.tr('m3_pp_g_title'), ZIcons.spray, ZaraiColors.berry, [
            Text(context.tr('m3_pp_g_intro'), style: ZType.bodySm),
            Gap(8.h),
            for (final p in problems) ProblemGuideTile(problem: p, book: book!),
          ]),
        if (book != null && book.safety.isNotEmpty)
          section(context.tr('m3_pp_safety_title'), ZIcons.warning, ZaraiColors.blight, [
            for (final s in book.safety)
              Padding(
                padding: EdgeInsets.only(bottom: 6.h),
                child: Text('• ${s.of(lang)}', style: ZType.bodySm),
              ),
          ]),
        section(context.tr('m3_soil_g_title'), ZIcons.soil, ZaraiColors.soil, [
          Text(
            context.tr('m3_soil_g_body', {
              'y': '${book?.soil.testEveryYears ?? 3}',
              'd': '${book?.soil.testBeforeSowingDays ?? 21}',
            }),
            style: ZType.bodySm,
          ),
        ]),
        if (harvest != null)
          section(context.tr('m3_sp_g_harvest'), ZIcons.grain, ZaraiColors.harvest, [
            Text(
              context.tr('m3_sp_g_harvest_when', {
                'a': '${spec.durationMin}',
                'b': '${spec.durationMax}',
                'day0': day0,
              }),
              style: ZType.label,
            ),
            Gap(4.h),
            Text(harvest.tip.of(lang), style: ZType.bodySm),
          ]),
        Text(context.tr('m3_sp_g_source'), style: ZType.caption),
      ],
    );
  }
}

/// One disease / pest in the guide: what it is, field work, medicines with
/// dose, group and waiting time, how many sprays how far apart, and what to
/// do next season. Collapsed until tapped.
class ProblemGuideTile extends StatelessWidget {
  final ProtectProblem problem;
  final ProtectionBook book;
  final bool initiallyExpanded;
  const ProblemGuideTile({super.key, required this.problem, required this.book, this.initiallyExpanded = false});

  @override
  Widget build(BuildContext context) {
    final lang = langOf(context);
    final p = problem;
    final products = book.productsOf(p);
    final plan = !p.hasSprays
        ? context.tr('m3_pp_no_spray')
        : p.sprays == 1
        ? context.tr('m3_pp_one_spray', {'n': '${p.recheckAfterDays}'})
        : context.tr('m3_pp_n_sprays', {'n': '${p.sprays}', 'd': '${p.everyDays}', 'c': '${p.recheckAfterDays}'});
    return Theme(
      data: Theme.of(context).copyWith(dividerColor: Colors.transparent),
      child: ExpansionTile(
        initiallyExpanded: initiallyExpanded,
        tilePadding: EdgeInsets.zero,
        childrenPadding: EdgeInsets.only(bottom: 10.h),
        expandedCrossAxisAlignment: CrossAxisAlignment.start,
        title: Text(p.name.of(lang), style: ZType.label),
        subtitle: Text(context.tr('m3_pp_kind_${p.kind}'), style: ZType.caption),
        children: [
          ProtectionPlanBody(problem: p, products: products, plan: plan),
        ],
      ),
    );
  }
}

/// The body shared by the guide and the dashboard's treatment card.
class ProtectionPlanBody extends StatelessWidget {
  final ProtectProblem problem;
  final List<ProtectProduct> products;
  final String? plan;

  /// The medicine chosen for this course (shown first and marked).
  final ProtectProduct? chosen;
  final bool showPrevent;
  const ProtectionPlanBody({
    super.key,
    required this.problem,
    required this.products,
    this.plan,
    this.chosen,
    this.showPrevent = true,
  });

  @override
  Widget build(BuildContext context) {
    final lang = langOf(context);
    final p = problem;
    Widget bullets(List<LText> l) => Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        for (final c in l)
          Padding(
            padding: EdgeInsets.only(bottom: 4.h),
            child: Text('• ${c.of(lang)}', style: ZType.bodySm),
          ),
      ],
    );
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (plan != null) ...[
          Text(plan!, style: ZType.bodySm.copyWith(fontWeight: FontWeight.w700)),
          Gap(8.h),
        ],
        if (p.care.isNotEmpty) ...[
          Text(context.tr('m3_pp_do_now'), style: ZType.caption.copyWith(fontWeight: FontWeight.w700)),
          Gap(4.h),
          bullets(p.care),
          Gap(6.h),
        ],
        if (products.isNotEmpty) ...[
          Text(
            context.tr(chosen == null ? 'm3_pp_medicines' : 'm3_pp_other_medicines'),
            style: ZType.caption.copyWith(fontWeight: FontWeight.w700),
          ),
          Gap(6.h),
          for (final m in products.where((m) => m != chosen))
            Padding(
              padding: EdgeInsets.only(bottom: 8.h),
              child: MedicineCard(product: m),
            ),
        ],
        if (showPrevent && p.prevent.isNotEmpty) ...[
          Text(context.tr('m3_pp_next_season'), style: ZType.caption.copyWith(fontWeight: FontWeight.w700)),
          Gap(4.h),
          bullets(p.prevent),
        ],
      ],
    );
  }
}

/// A medicine: name, dose per acre, resistance group, waiting time.
class MedicineCard extends StatelessWidget {
  final ProtectProduct product;
  final bool chosen;

  /// Last day it may be sprayed on this crop.
  final DateTime? sprayUntil;
  const MedicineCard({super.key, required this.product, this.chosen = false, this.sprayUntil});

  @override
  Widget build(BuildContext context) {
    final lang = langOf(context);
    final m = product;
    return Container(
      width: double.infinity,
      padding: EdgeInsets.all(10.w),
      decoration: BoxDecoration(
        color: chosen ? ZaraiColors.selectedTint : ZaraiColors.chuna,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: chosen ? ZaraiColors.nehar : const Color(0xFFEDEFF3)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(m.type == 'nutrient' ? ZIcons.lab : ZIcons.spray, size: 16.sp, color: ZaraiColors.berry),
              Gap(6.w),
              Expanded(child: Text(m.name.of(lang), style: ZType.label)),
            ],
          ),
          Gap(4.h),
          Text(m.dose.of(lang), style: ZType.bodySm),
          Gap(4.h),
          Wrap(
            spacing: 6.w,
            runSpacing: 4.h,
            children: [
              if (m.group != 'Nutrient') ZStatusPill(label: context.tr('m3_pp_group', {'g': m.group}), tone: ZTone.neutral),
              if (m.phiDays > 0)
                ZStatusPill(label: context.tr('m3_pp_phi', {'n': '${m.phiDays}'}), tone: ZTone.warn),
              if (sprayUntil != null)
                ZStatusPill(label: context.tr('m3_pp_spray_until', {'date': fmtDate(context, sprayUntil!)}), tone: ZTone.info),
            ],
          ),
        ],
      ),
    );
  }
}
