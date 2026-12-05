import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../../core/constants/crops.dart';
import '../../../core/l10n/app_strings.dart';
import '../../../shared/widgets/widgets.dart';
import '../../../core/router/app_routes.dart';
import '../engine/crop_engine.dart';
import '../models/crop_calendar.dart';
import '../models/crop_models.dart';
import '../providers/crop_providers.dart';
import 'crop_widgets.dart';
import 'season_plan.dart' show taskColor, taskIcon;

/// Wraps a screen and, when it opens, asks the farmer about irrigation and
/// fertiliser steps whose date has passed without being logged: one sheet
/// per crop listing all of them ("What have you done?"), each with a tick
/// and the day it was done. Saving logs them, which moves the rest of the
/// schedule to match (scheduleFor). Each step is asked at most once a day,
/// and only one sheet shows per screen visit.
class ProgressCheckIn extends ConsumerStatefulWidget {
  final Widget child;

  /// Only this crop (its dashboard); null = every active crop.
  final String? cropId;
  const ProgressCheckIn({super.key, required this.child, this.cropId});

  @override
  ConsumerState<ProgressCheckIn> createState() => _ProgressCheckInState();
}

class _ProgressCheckInState extends ConsumerState<ProgressCheckIn> {
  bool _done = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final now = ref.read(activeDashboardsProvider).valueOrNull;
      if (now != null) _maybeAsk(now);
    });
  }

  Future<void> _maybeAsk(List<CropDashboard> dashes) async {
    if (_done || !mounted) return;
    _done = true;
    final now = DateTime.now();
    final today = dateOnly(now);
    final prefs = await SharedPreferences.getInstance();
    final pending = pendingCheckIns(
      dashes,
      now,
      cropId: widget.cropId,
    ).where((c) => c.once ? prefs.getString(c.key) == null : prefs.getString(c.key) != today);
    final first = pending.firstOrNull;
    if (first == null || !mounted) return;
    // Everything late on the most-late crop, in one sheet.
    final mine = pending.where((c) => c.dash.crop.id == first.dash.crop.id).toList();
    for (final c in mine) {
      await prefs.setString(c.key, today);
    }
    if (!mounted) return;
    await showCatchUpSheet(context, ref, mine);
  }

  @override
  Widget build(BuildContext context) {
    ref.listen<AsyncValue<List<CropDashboard>>>(activeDashboardsProvider, (_, next) {
      final v = next.valueOrNull;
      if (v != null) _maybeAsk(v);
    });
    return widget.child;
  }
}

/// Logs [t] as done on [on] (noon, so the day never slips across time zones).
Future<void> logStepDone(WidgetRef ref, CropDashboard dash, CropTask t, DateTime on) => ref
    .read(cropActionsProvider.notifier)
    .log(
      cropId: dash.crop.id,
      type: t.actionType,
      stepId: t.step.id,
      scheduledFor: t.plannedDue,
      at: DateTime(on.year, on.month, on.day, 12),
    );

/// "Mark done": asks which day (today by default) in a small sheet, logs it.
/// A check ("scan again") offers the scanner, or "looks healthy" /
/// "still there" when the farmer looked without scanning.
Future<void> markStepDone(BuildContext context, WidgetRef ref, CropDashboard dash, CropTask t) async {
  if (t.kind == TaskKind.check) return _checkSheet(context, ref, dash, t);
  final on = await showZSheet<DateTime>(
    context,
    builder: (ctx) => _WhenSheet(dash: dash, task: t),
  );
  if (on == null) return;
  try {
    await logStepDone(ref, dash, t, on);
    if (context.mounted) showZSnack(context, context.tr('m3_checkin_saved'), tone: ZTone.good);
  } catch (e) {
    if (context.mounted) showZErrorDialog(context, e);
  }
}

class _WhenSheet extends StatefulWidget {
  final CropDashboard dash;
  final CropTask task;
  const _WhenSheet({required this.dash, required this.task});

  @override
  State<_WhenSheet> createState() => _WhenSheetState();
}

class _WhenSheetState extends State<_WhenSheet> {
  late DateTime _on = day(DateTime.now());

  @override
  Widget build(BuildContext context) {
    final lang = langOf(context);
    final t = widget.task;
    return Padding(
      padding: EdgeInsets.fromLTRB(16.w, 0, 16.w, 20.h),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _StepHeader(dash: widget.dash, task: t),
          Gap(16.h),
          Text(context.tr('m3_checkin_when'), style: ZType.label),
          Gap(8.h),
          _DayChoice(value: _on, first: _firstDay(widget.dash), onChanged: (d) => setState(() => _on = d)),
          Gap(18.h),
          ZButton(
            label: context.tr('m3_sp_save_done', {'date': fmtDate(context, _on)}),
            icon: ZIcons.check,
            onPressed: () => Navigator.pop(context, _on),
          ),
          if (t.step.detail != null) ...[
            Gap(10.h),
            Text(t.step.detail!.of(lang), style: ZType.caption, textAlign: TextAlign.center),
          ],
        ],
      ),
    );
  }
}

/// "today" → "Today" for a chip (Urdu has no case).
String capFirst(String s) => s.isEmpty ? s : s[0].toUpperCase() + s.substring(1);

DateTime _firstDay(CropDashboard d) {
  final now = day(DateTime.now());
  final s = day(d.crop.sowingDate);
  return s.isAfter(now) ? now : s;
}

/// Today · Yesterday · 2 days ago · another day (date picker).
class _DayChoice extends StatelessWidget {
  final DateTime value, first;
  final ValueChanged<DateTime> onChanged;
  const _DayChoice({required this.value, required this.first, required this.onChanged});

  @override
  Widget build(BuildContext context) {
    final today = day(DateTime.now());
    final quick = [
      for (var i = 0; i < 3; i++)
        if (!today.subtract(Duration(days: i)).isBefore(first)) today.subtract(Duration(days: i)),
    ];
    final other = !quick.contains(value);
    return Wrap(
      spacing: 8.w,
      runSpacing: 8.h,
      children: [
        for (final d in quick)
          ChoiceChip(
            selected: value == d,
            showCheckmark: false,
            label: Text(capFirst(relDays(context, d.difference(today).inDays))),
            onSelected: (_) => onChanged(d),
          ),
        ChoiceChip(
          selected: other,
          showCheckmark: false,
          avatar: Icon(ZIcons.calendar, size: 16.sp),
          label: Text(other ? fmtDate(context, value) : context.tr('m3_sp_other_day')),
          onSelected: (_) async {
            final picked = await showDatePicker(
              context: context,
              initialDate: value,
              firstDate: first,
              lastDate: today,
              helpText: context.tr('m3_checkin_when'),
            );
            if (picked != null) onChanged(day(picked));
          },
        ),
      ],
    );
  }
}

/// Crop glyph, step name and when it was due.
class _StepHeader extends StatelessWidget {
  final CropDashboard dash;
  final CropTask task;
  const _StepHeader({required this.dash, required this.task});

  @override
  Widget build(BuildContext context) {
    final lang = langOf(context);
    final t = task;
    final crop = dash.spec?.name.of(lang) ?? context.trValue(dash.crop.cropType);
    final late = t.lateDays(DateTime.now());
    return Row(
      children: [
        ZIconDisc(
          icon: taskIcon(t),
          color: t.state == TaskState.upcoming || t.state == TaskState.due
              ? taskColor(t)
              : switch (t.kind) {
                  TaskKind.irrigation => ZaraiColors.rain,
                  TaskKind.nutrient || TaskKind.soil => ZaraiColors.sarson,
                  _ => ZaraiColors.berry,
                },
          size: 46,
        ),
        Gap(12.w),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(crop, style: ZType.caption),
              Text(t.step.name.of(lang), style: ZType.h3),
              Text(
                late > 0
                    ? context.tr('m3_sp_was_due', {'date': fmtDate(context, t.plannedDue), 'n': '$late'})
                    : fmtDate(context, t.dueDate),
                style: ZType.caption.copyWith(color: late > 0 ? ZTone.bad.ink : ZaraiColors.matti),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

/// The catch-up sheet: every late step of one crop with a tick and a date.
/// Ticked ones are logged; the rest keep their new dates (missed deadline).
Future<void> showCatchUpSheet(BuildContext context, WidgetRef ref, List<CheckIn> items) async {
  if (items.isEmpty) return;
  await showZSheet<void>(context, builder: (ctx) => _CatchUpSheet(items: items));
}

class _CatchUpSheet extends ConsumerStatefulWidget {
  final List<CheckIn> items;
  const _CatchUpSheet({required this.items});

  @override
  ConsumerState<_CatchUpSheet> createState() => _CatchUpSheetState();
}

class _CatchUpSheetState extends ConsumerState<_CatchUpSheet> {
  final _done = <String, DateTime>{};
  final _movedKeys = <String>{};
  bool _saving = false;

  Future<void> _save() async {
    setState(() => _saving = true);
    try {
      // In date order, so each step's shift is seen by the next.
      final picked = [
        for (final c in widget.items)
          if (_done[c.key] != null) c,
      ]..sort((a, b) => a.task.plannedDue.compareTo(b.task.plannedDue));
      for (final c in picked) {
        await logStepDone(ref, c.dash, c.task, _done[c.key]!);
      }
      if (!mounted) return;
      Navigator.pop(context);
      showZSnack(context, context.tr('m3_checkin_saved'), tone: ZTone.good);
    } catch (e) {
      if (mounted) {
        setState(() => _saving = false);
        showZErrorDialog(context, e);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final lang = langOf(context);
    final dash = widget.items.first.dash;
    final crop = dash.spec?.name.of(lang) ?? context.trValue(dash.crop.cropType);
    final n = _done.length;
    final first = _firstDay(dash);
    return ConstrainedBox(
      constraints: BoxConstraints(maxHeight: MediaQuery.sizeOf(context).height * 0.85),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: EdgeInsets.fromLTRB(16.w, 0, 16.w, 8.h),
            child: Row(
              children: [
                Container(
                  width: 48.w,
                  height: 48.w,
                  decoration: const BoxDecoration(color: ZaraiColors.neharSoft, shape: BoxShape.circle),
                  child: Center(child: cropInfo(dash.crop.cropType).glyph(26.sp)),
                ),
                Gap(12.w),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(context.tr('m3_sp_catchup_title', {'crop': crop}), style: ZType.h3),
                      Gap(2.h),
                      Text(context.tr('m3_sp_catchup_body'), style: ZType.bodySm),
                    ],
                  ),
                ),
              ],
            ),
          ),
          Flexible(
            child: ListView.separated(
              shrinkWrap: true,
              padding: EdgeInsets.symmetric(horizontal: 16.w, vertical: 4.h),
              itemCount: widget.items.length,
              separatorBuilder: (_, _) => Gap(10.h),
              itemBuilder: (context, i) {
                final c = widget.items[i];
                final t = c.task;
                final on = _done[c.key];
                return ZPanel(
                  color: on != null ? ZaraiColors.selectedTint : ZaraiColors.surface,
                  borderColor: on != null ? ZaraiColors.nehar : const Color(0xFFEDEFF3),
                  padding: EdgeInsets.all(12.w),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Expanded(
                            child: _StepHeader(dash: c.dash, task: t),
                          ),
                          Switch(
                            value: on != null,
                            onChanged: (v) => setState(() {
                              if (v) {
                                final due = day(t.plannedDue);
                                _done[c.key] = due.isBefore(first) ? first : due;
                              } else {
                                _done.remove(c.key);
                              }
                            }),
                          ),
                        ],
                      ),
                      if (on != null) ...[
                        Gap(10.h),
                        Text(context.tr('m3_checkin_when'), style: ZType.caption.copyWith(fontWeight: FontWeight.w700)),
                        Gap(6.h),
                        _PastDayChoice(
                          value: on,
                          due: day(t.plannedDue),
                          first: first,
                          onChanged: (d) => setState(() => _done[c.key] = d),
                        ),
                      ] else ...[
                        Gap(8.h),
                        Text(
                          t.state == TaskState.missed
                              ? context.tr('m3_sp_not_done_old2')
                              : t.missedDeadline
                              ? context.tr('m3_sp_not_done_new', {
                                  'date':
                                      '${fmtDate(context, t.dueDate)} (${relDays(context, t.daysFrom(DateTime.now()))})',
                                })
                              : context.tr('m3_sp_not_done_by', {'date': fmtDate(context, t.deadline)}),
                          style: ZType.caption.copyWith(color: ZTone.warn.ink, fontWeight: FontWeight.w600),
                        ),
                        Gap(4.h),
                        Align(
                          alignment: AlignmentDirectional.centerStart,
                          child: TextButton.icon(
                            style: TextButton.styleFrom(padding: EdgeInsets.zero, visualDensity: VisualDensity.compact),
                            icon: Icon(ZIcons.calendar, size: 16.sp),
                            label: Text(
                              context.tr(t.state == TaskState.missed ? 'm3_mv_not_done_new' : 'm3_mv_button'),
                            ),
                            onPressed: () async {
                              final moved = await moveStepDate(context, ref, c.dash, t, notDone: t.state == TaskState.missed);
                              if (moved && context.mounted) setState(() => _movedKeys.add(c.key));
                            },
                          ),
                        ),
                        if (_movedKeys.contains(c.key))
                          Text(
                            context.tr('m3_mv_saved_short'),
                            style: ZType.caption.copyWith(color: ZTone.good.ink, fontWeight: FontWeight.w700),
                          ),
                      ],
                    ],
                  ),
                );
              },
            ),
          ),
          Padding(
            padding: EdgeInsets.fromLTRB(16.w, 12.h, 16.w, 16.h),
            child: Row(
              children: [
                Expanded(
                  child: ZButton.secondary(
                    label: context.tr('m3_checkin_not_yet'),
                    onPressed: () => Navigator.pop(context),
                  ),
                ),
                Gap(10.w),
                Expanded(
                  child: ZButton(
                    label: n == 0 ? context.tr('m3_save') : context.tr('m3_sp_save_n', {'n': '$n'}),
                    icon: ZIcons.check,
                    loading: _saving,
                    onPressed: n == 0 ? null : _save,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// On its due date · today · another day.
class _PastDayChoice extends StatelessWidget {
  final DateTime value, due, first;
  final ValueChanged<DateTime> onChanged;
  const _PastDayChoice({required this.value, required this.due, required this.first, required this.onChanged});

  @override
  Widget build(BuildContext context) {
    final today = day(DateTime.now());
    final onDue = due.isBefore(first) ? first : due;
    final other = value != onDue && value != today;
    return Wrap(
      spacing: 8.w,
      runSpacing: 6.h,
      children: [
        ChoiceChip(
          selected: value == onDue,
          showCheckmark: false,
          label: Text(context.tr('m3_sp_on_due', {'date': fmtDate(context, onDue)})),
          onSelected: (_) => onChanged(onDue),
        ),
        if (onDue != today)
          ChoiceChip(
            selected: value == today,
            showCheckmark: false,
            label: Text(capFirst(context.tr('m3_today'))),
            onSelected: (_) => onChanged(today),
          ),
        ChoiceChip(
          selected: other,
          showCheckmark: false,
          avatar: Icon(ZIcons.calendar, size: 16.sp),
          label: Text(other ? fmtDate(context, value) : context.tr('m3_sp_other_day')),
          onSelected: (_) async {
            final picked = await showDatePicker(
              context: context,
              initialDate: value,
              firstDate: first,
              lastDate: today,
              helpText: context.tr('m3_checkin_when'),
            );
            if (picked != null) onChanged(day(picked));
          },
        ),
      ],
    );
  }
}

/// Kept for callers that ask about one step: the same sheet with one item.
Future<void> askCheckIn(BuildContext context, WidgetRef ref, CheckIn c) => showCatchUpSheet(context, ref, [c]);

// ─────────────────────────────── check ("scan again") ───────────────────────

Future<void> _checkSheet(BuildContext context, WidgetRef ref, CropDashboard dash, CropTask t) async {
  final course = dash.courses.where((c) => c.id == t.courseId).firstOrNull;
  final problem = course?.problem;
  final lang = langOf(context);
  final choice = await showZSheet<String>(
    context,
    builder: (ctx) => SingleChildScrollView(
      padding: EdgeInsets.fromLTRB(16.w, 0, 16.w, 20.h),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _StepHeader(dash: dash, task: t),
          Gap(12.h),
          if (t.step.detail != null) Text(t.step.detail!.of(lang), style: ZType.bodySm),
          Gap(16.h),
          ZButton(label: ctx.tr('m3_pp_scan_now'), icon: ZIcons.camera, onPressed: () => Navigator.pop(ctx, 'scan')),
          if (problem != null) ...[
            Gap(10.h),
            ZButton.secondary(
              label: ctx.tr('m3_pp_looks_healthy'),
              icon: ZIcons.ok,
              onPressed: () => Navigator.pop(ctx, 'healthy'),
            ),
            Gap(10.h),
            ZButton.secondary(
              label: ctx.tr('m3_pp_still_there', {'problem': problem.name.of(lang)}),
              icon: ZIcons.warning,
              onPressed: () => Navigator.pop(ctx, 'still'),
            ),
          ],
        ],
      ),
    ),
  );
  if (choice == null || !context.mounted) return;
  if (choice == 'scan') {
    ZaraiRoutes.toDiseaseScan(context, ref);
    return;
  }
  try {
    await ref
        .read(cropActionsProvider.notifier)
        .log(
          cropId: dash.crop.id,
          type: 'disease_check',
          stepId: t.step.id,
          outcome: choice == 'healthy' ? 'healthy' : null,
          disease: choice == 'still' ? problem?.key : null,
        );
    if (context.mounted) {
      showZSnack(context, context.tr(choice == 'healthy' ? 'm3_pp_closed_healthy' : 'm3_pp_next_round'), tone: ZTone.good);
    }
  } catch (e) {
    if (context.mounted) showZErrorDialog(context, e);
  }
}

// ─────────────────────────────── move a date ────────────────────────────────

/// "Move date": the farmer can't do a step on its date (rain, flood, no
/// canal water, nothing in the market, away…). Picks a reason and a new date
/// up to `reschedule.max_days_ahead`; the later steps move with it. Logged as
/// a `note` action with the step id, `scheduled_for` = the new date and
/// `notes` = `reschedule:<reason>`. Returns true when saved.
Future<bool> moveStepDate(
  BuildContext context,
  WidgetRef ref,
  CropDashboard dash,
  CropTask t, {
  bool notDone = false,
}) async {
  final rules = ref.read(cropCalendarProvider).valueOrNull?.reschedule ?? const RescheduleRules();
  final course = dash.courses.where((c) => c.id == t.courseId).firstOrNull;
  final r = await showZSheet<(String, DateTime)>(
    context,
    builder: (ctx) => _MoveSheet(
      dash: dash,
      task: t,
      rules: rules,
      notDone: notDone,
      sprayUntil: t.kind == TaskKind.spray ? course?.sprayUntil : null,
    ),
  );
  if (r == null) return false;
  try {
    await ref
        .read(cropActionsProvider.notifier)
        .log(
          cropId: dash.crop.id,
          type: 'note',
          stepId: t.step.id,
          scheduledFor: r.$2,
          notes: '$kRescheduleNote${r.$1}',
        );
    if (context.mounted) {
      showZSnack(context, context.tr('m3_mv_saved', {'date': fmtDate(context, r.$2)}), tone: ZTone.good);
    }
    return true;
  } catch (e) {
    if (context.mounted) showZErrorDialog(context, e);
    return false;
  }
}

class _MoveSheet extends StatefulWidget {
  final CropDashboard dash;
  final CropTask task;
  final RescheduleRules rules;
  final bool notDone;
  final DateTime? sprayUntil;
  const _MoveSheet({
    required this.dash,
    required this.task,
    required this.rules,
    required this.notDone,
    this.sprayUntil,
  });

  @override
  State<_MoveSheet> createState() => _MoveSheetState();
}

class _MoveSheetState extends State<_MoveSheet> {
  late String _reason = widget.notDone ? 'not_done' : widget.rules.reasons.first;
  late DateTime _on = _defaultDay();

  DateTime _defaultDay() {
    final today = day(DateTime.now());
    if (widget.notDone) return today;
    final due = day(widget.task.dueDate);
    return due.isAfter(today) ? due.add(const Duration(days: 1)) : today.add(const Duration(days: 1));
  }

  @override
  Widget build(BuildContext context) {
    final today = day(DateTime.now());
    final last = today.add(Duration(days: widget.rules.maxDaysAhead));
    final quick = [for (final n in [0, 1, 2, 3, 7]) today.add(Duration(days: n))];
    final other = !quick.contains(_on);
    final tooLate = widget.sprayUntil != null && _on.isAfter(widget.sprayUntil!);
    final reasons = widget.notDone ? const ['not_done'] : widget.rules.reasons;
    return SingleChildScrollView(
      padding: EdgeInsets.fromLTRB(16.w, 0, 16.w, 20.h),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _StepHeader(dash: widget.dash, task: widget.task),
          Gap(14.h),
          if (!widget.notDone) ...[
            Text(context.tr('m3_mv_why'), style: ZType.label),
            Gap(8.h),
            Wrap(
              spacing: 8.w,
              runSpacing: 8.h,
              children: [
                for (final r in reasons)
                  ChoiceChip(
                    selected: _reason == r,
                    showCheckmark: false,
                    label: Text(context.tr('m3_mv_reason_$r')),
                    onSelected: (_) => setState(() => _reason = r),
                  ),
              ],
            ),
            Gap(14.h),
          ],
          Text(context.tr('m3_mv_new_date'), style: ZType.label),
          Gap(8.h),
          Wrap(
            spacing: 8.w,
            runSpacing: 8.h,
            children: [
              for (final d in quick)
                ChoiceChip(
                  selected: _on == d,
                  showCheckmark: false,
                  label: Text(capFirst(relDays(context, d.difference(today).inDays))),
                  onSelected: (_) => setState(() => _on = d),
                ),
              ChoiceChip(
                selected: other,
                showCheckmark: false,
                avatar: Icon(ZIcons.calendar, size: 16.sp),
                label: Text(other ? fmtDate(context, _on) : context.tr('m3_sp_other_day')),
                onSelected: (_) async {
                  final picked = await showDatePicker(
                    context: context,
                    initialDate: _on.isAfter(last) ? last : _on,
                    firstDate: today,
                    lastDate: last,
                    helpText: context.tr('m3_mv_new_date'),
                  );
                  if (picked != null) setState(() => _on = day(picked));
                },
              ),
            ],
          ),
          Gap(10.h),
          Text(
            context.tr('m3_mv_hint', {'n': '${widget.rules.maxDaysAhead}'}),
            style: ZType.caption,
          ),
          if (tooLate) ...[
            Gap(8.h),
            ZBanner(
              tone: ZTone.bad,
              icon: ZIcons.warning,
              message: context.tr('m3_mv_phi', {'date': fmtDate(context, widget.sprayUntil!)}),
            ),
          ],
          Gap(16.h),
          ZButton(
            label: context.tr('m3_mv_save', {'date': fmtDate(context, _on)}),
            icon: ZIcons.calendar,
            onPressed: () => Navigator.pop(context, (_reason, _on)),
          ),
        ],
      ),
    );
  }
}
