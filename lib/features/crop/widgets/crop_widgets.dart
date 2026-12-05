import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:intl/intl.dart' show DateFormat;

import '../../../core/constants/crops.dart';
import '../../../core/l10n/app_strings.dart';
import '../../../shared/widgets/widgets.dart';
import '../engine/crop_engine.dart';
import '../models/crop_calendar.dart';
import '../models/crop_models.dart';
import 'season_plan.dart';

String langOf(BuildContext context) => Localizations.localeOf(context).languageCode == 'ur' ? 'ur' : 'en';

String fmtDate(BuildContext context, DateTime d, {bool year = false}) {
  final lang = langOf(context);
  try {
    return (year ? DateFormat.yMMMd(lang) : DateFormat.MMMd(lang)).format(d);
  } catch (_) {
    return year ? '${d.day}/${d.month}/${d.year}' : '${d.day}/${d.month}';
  }
}

/// "today", "in 3 days", "2 days late".
String relDays(BuildContext context, int days) {
  if (days == 0) return context.tr('m3_today');
  if (days == 1) return context.tr('m3_tomorrow');
  if (days == -1) return context.tr('m3_yesterday');
  return days > 0 ? context.tr('m3_in_days', {'n': '$days'}) : context.tr('m3_days_ago', {'n': '${-days}'});
}

Color severityColor(AlertSeverity s) => switch (s) {
  AlertSeverity.red => ZaraiColors.blight,
  AlertSeverity.amber => ZaraiColors.sarson,
  AlertSeverity.green => ZaraiColors.healthy,
};

Color severityFill(AlertSeverity s) => switch (s) {
  AlertSeverity.red => ZaraiColors.blightSoft,
  AlertSeverity.amber => const Color(0xFFFEF0C7),
  AlertSeverity.green => ZaraiColors.selectedTint,
};

IconData alertIcon(String type) => switch (type) {
  'rain' => ZIcons.cloudRain,
  'frost' => ZIcons.temperature,
  'heat' => ZIcons.sun,
  'wind' => ZIcons.wind,
  'dry' => ZIcons.rain,
  'pest' => ZIcons.bug,
  'stage' => ZIcons.crop,
  'stale' => ZIcons.history,
  _ => ZIcons.warning,
};

/// FR3.5 alert: colour-coded, with what to do and a Dismiss button.
class AlertCard extends StatelessWidget {
  final CropAlert alert;
  final VoidCallback? onDismiss;
  final VoidCallback? onAction;
  final String? actionLabel;
  const AlertCard({super.key, required this.alert, this.onDismiss, this.onAction, this.actionLabel});

  @override
  Widget build(BuildContext context) {
    final lang = langOf(context);
    final c = severityColor(alert.severity);
    final level = context.tr('m3_sev_${alert.severity.name}');
    final action = alert.actionOf(lang);
    return Semantics(
      container: true,
      label: '$level. ${alert.titleOf(lang)}',
      child: Container(
        margin: EdgeInsets.only(bottom: 10.h),
        decoration: BoxDecoration(
          color: severityFill(alert.severity),
          borderRadius: BorderRadius.circular(ZaraiRadius.card),
          border: BorderDirectional(start: BorderSide(color: c, width: 5)),
        ),
        padding: EdgeInsetsDirectional.fromSTEB(14.w, 12.h, 6.w, 8.h),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Icon(alertIcon(alert.type), color: c, size: 22.sp),
                Gap(10.w),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        level.toUpperCase(),
                        style: ZType.caption.copyWith(color: c, fontWeight: FontWeight.w700, letterSpacing: 0.4),
                      ),
                      Text(alert.titleOf(lang), style: ZType.label),
                    ],
                  ),
                ),
                if (onDismiss != null)
                  IconButton(
                    tooltip: context.tr('m3_dismiss'),
                    onPressed: onDismiss,
                    icon: Icon(ZIcons.close, size: 20.sp, color: ZaraiColors.matti),
                  ),
              ],
            ),
            Gap(4.h),
            Padding(
              padding: EdgeInsetsDirectional.only(end: 10.w),
              child: Text(alert.messageOf(lang), style: ZType.bodySm),
            ),
            if (action != null && action.isNotEmpty) ...[
              Gap(6.h),
              Padding(
                padding: EdgeInsetsDirectional.only(end: 10.w),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Icon(ZIcons.check, size: 16.sp, color: ZaraiColors.ink),
                    Gap(6.w),
                    Expanded(
                      child: Text(action, style: ZType.bodySm.copyWith(fontWeight: FontWeight.w600)),
                    ),
                  ],
                ),
              ),
            ],
            if (onAction != null && actionLabel != null)
              Align(
                alignment: AlignmentDirectional.centerEnd,
                child: TextButton(onPressed: onAction, child: Text(actionLabel!)),
              ),
          ],
        ),
      ),
    );
  }
}

class HealthPill extends StatelessWidget {
  final String health;
  const HealthPill({super.key, required this.health});

  @override
  Widget build(BuildContext context) {
    final tone = switch (health) {
      'critical' => ZTone.bad,
      'attention' => ZTone.warn,
      _ => ZTone.good,
    };
    final icon = switch (health) {
      'critical' => ZIcons.error,
      'attention' => ZIcons.warning,
      _ => ZIcons.ok,
    };
    return ZStatusPill(label: context.tr('m3_health_$health'), tone: tone, icon: icon);
  }
}

/// Horizontal timeline of the crop's stages with their start dates; the
/// current stage is filled.
class StageTimeline extends StatelessWidget {
  final CropSpec spec;
  final DateTime day0;
  final StageStatus status;
  const StageTimeline({super.key, required this.spec, required this.day0, required this.status});

  @override
  Widget build(BuildContext context) {
    final lang = langOf(context);
    return SizedBox(
      height: 96.h,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        padding: EdgeInsets.symmetric(horizontal: 4.w),
        itemCount: spec.stages.length,
        separatorBuilder: (_, i) => Center(
          child: Container(width: 18.w, height: 3, color: i < status.stageIndex ? ZaraiColors.nehar : ZaraiColors.rule),
        ),
        itemBuilder: (context, i) {
          final s = spec.stages[i];
          final done = i < status.stageIndex;
          final now = i == status.stageIndex;
          final color = now ? ZaraiColors.nehar : (done ? ZaraiColors.neharDeep : ZaraiColors.matti);
          final start = day(day0).add(Duration(days: s.from));
          return Semantics(
            label: '${s.name.of(lang)}, ${fmtDate(context, start)}${now ? ', ${context.tr('m3_now')}' : ''}',
            child: SizedBox(
              width: 92.w,
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Container(
                    width: 28.w,
                    height: 28.w,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: now ? ZaraiColors.nehar : (done ? ZaraiColors.neharSoft : ZaraiColors.surface),
                      border: Border.all(color: now || done ? ZaraiColors.nehar : ZaraiColors.rule, width: 2),
                    ),
                    child: done
                        ? Icon(ZIcons.check, size: 16.sp, color: ZaraiColors.nehar)
                        : (now ? Icon(ZIcons.crop, size: 15.sp, color: Colors.white) : null),
                  ),
                  Gap(4.h),
                  Text(
                    s.name.of(lang),
                    maxLines: 2,
                    textAlign: TextAlign.center,
                    overflow: TextOverflow.ellipsis,
                    style: ZType.caption.copyWith(color: color, fontWeight: now ? FontWeight.w700 : FontWeight.w500),
                  ),
                  Text(fmtDate(context, start), style: ZType.caption.copyWith(fontSize: 11.sp)),
                ],
              ),
            ),
          );
        },
      ),
    );
  }
}

/// One irrigation or fertiliser step with its state and a Done button.
class TaskRow extends StatelessWidget {
  final CropTask task;
  final VoidCallback? onDone;
  final VoidCallback? onUndo;

  /// "Move date" (can't do it on its date).
  final VoidCallback? onMove;
  const TaskRow({super.key, required this.task, this.onDone, this.onUndo, this.onMove});

  @override
  Widget build(BuildContext context) {
    final lang = langOf(context);
    final today = DateTime.now();
    final (Color color, String label) = switch (task.state) {
      TaskState.done => (
        ZaraiColors.healthy,
        '${context.tr('m3_task_done')} · ${fmtDate(context, task.doneBy?.completedAt ?? task.dueDate)}',
      ),
      TaskState.due => (
        ZaraiColors.nehar,
        '${fmtDate(context, task.dueDate)} · ${context.tr('m3_task_due', {'when': relDays(context, task.daysFrom(today))})}',
      ),
      TaskState.overdue => (
        ZaraiColors.blight,
        '${context.tr('m3_sp_new_date')}: ${fmtDate(context, task.dueDate)} · ${relDays(context, task.daysFrom(today))}',
      ),
      TaskState.postponed => (
        ZaraiColors.rain,
        '${context.tr('m3_task_postponed')} · ${fmtDate(context, task.dueDate)}',
      ),
      TaskState.upcoming => (
        ZaraiColors.matti,
        '${fmtDate(context, task.dueDate)} · ${relDays(context, task.daysFrom(today))}',
      ),
      TaskState.missed => (ZaraiColors.matti, context.tr('m3_task_missed')),
    };
    return Padding(
      padding: EdgeInsets.symmetric(horizontal: 14.w, vertical: 10.h),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(
            task.state == TaskState.done ? ZIcons.ok : taskIcon(task),
            color: color,
            size: 22.sp,
          ),
          Gap(12.w),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Wrap(
                  spacing: 6.w,
                  runSpacing: 2.h,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    Text(task.step.name.of(lang), style: ZType.label),
                    if (task.step.critical && task.state != TaskState.done)
                      ZStatusPill(label: context.tr('m3_critical'), tone: ZTone.warn),
                  ],
                ),
                Text(
                  label,
                  style: ZType.caption.copyWith(color: color, fontWeight: FontWeight.w600),
                ),
                if (task.shiftDays != 0 && task.state != TaskState.done)
                  Text(
                    context.tr(task.shiftDays > 0 ? 'm3_moved_later' : 'm3_moved_earlier', {'n': '${task.shiftDays.abs()}'}),
                    style: ZType.caption,
                  ),
                if (task.step.detail != null && task.state != TaskState.done)
                  Padding(
                    padding: EdgeInsets.only(top: 2.h),
                    child: Text(task.step.detail!.of(lang), style: ZType.bodySm),
                  ),
                if (taskWarning(context, task) case (final text, final tone))
                  Container(
                    width: double.infinity,
                    margin: EdgeInsets.only(top: 6.h),
                    padding: EdgeInsets.symmetric(horizontal: 10.w, vertical: 7.h),
                    decoration: BoxDecoration(color: tone.fill, borderRadius: BorderRadius.circular(10)),
                    child: Text(text, style: ZType.bodySm.copyWith(color: tone.ink, fontWeight: FontWeight.w600)),
                  ),
                if (onMove != null && (task.isOpen || task.state == TaskState.upcoming))
                  Align(
                    alignment: AlignmentDirectional.centerStart,
                    child: TextButton.icon(
                      style: TextButton.styleFrom(padding: EdgeInsets.zero, visualDensity: VisualDensity.compact),
                      icon: Icon(ZIcons.calendar, size: 15.sp),
                      label: Text(context.tr('m3_mv_button')),
                      onPressed: onMove,
                    ),
                  ),
              ],
            ),
          ),
          if (onDone != null && task.state != TaskState.done && task.state != TaskState.upcoming)
            TextButton(
              onPressed: onDone,
              child: Text(context.tr(task.kind == TaskKind.check ? 'm3_pp_check_now' : 'm3_mark_done')),
            )
          else if (onUndo != null && task.state == TaskState.done)
            TextButton(onPressed: onUndo, child: Text(context.tr('m3_undo'))),
        ],
      ),
    );
  }
}

/// Thin progress bar through the season.
class SeasonBar extends StatelessWidget {
  final double value;
  final Color color;
  final Color track;
  const SeasonBar({super.key, required this.value, this.color = ZaraiColors.nehar, this.track = ZaraiColors.rule});

  @override
  Widget build(BuildContext context) => ClipRRect(
    borderRadius: BorderRadius.circular(4),
    child: LinearProgressIndicator(value: value, minHeight: 6, color: color, backgroundColor: track),
  );
}

/// A crop in the hub list.
class CropCard extends StatelessWidget {
  final CropDashboard dash;
  final VoidCallback onTap;
  const CropCard({super.key, required this.dash, required this.onTap});

  @override
  Widget build(BuildContext context) {
    final lang = langOf(context);
    final c = dash.crop;
    final info = cropInfo(c.cropType);
    final st = dash.stage;
    final next = dash.nextIrrigation;
    final top = dash.alerts.where((a) => a.severity != AlertSeverity.green).firstOrNull;
    final sub = [if (c.variety != null) c.variety!, if (c.plotName != null) c.plotName!].join(' · ');
    return ZPanel(
      onTap: onTap,
      padding: EdgeInsets.all(14.w),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              ZIconDisc(icon: info.icon, color: info.color, size: 46),
              Gap(12.w),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(context.trValue(c.cropType), style: ZType.h3),
                    if (sub.isNotEmpty) Text(sub, style: ZType.caption, maxLines: 1, overflow: TextOverflow.ellipsis),
                  ],
                ),
              ),
              HealthPill(health: dash.health),
            ],
          ),
          if (st != null) ...[
            Gap(10.h),
            Text(
              st.planned
                  ? context.tr('m3_planned_on', {'date': fmtDate(context, c.sowingDate)})
                  : context.tr('m3_day_stage', {'n': '${st.day}', 'stage': st.stage!.name.of(lang)}),
              style: ZType.bodySm.copyWith(fontWeight: FontWeight.w600),
            ),
            Gap(6.h),
            SeasonBar(value: st.seasonProgress),
          ],
          if (next != null && c.isActive) ...[
            Gap(8.h),
            Row(
              children: [
                Icon(ZIcons.rain, size: 16.sp, color: ZaraiColors.rain),
                Gap(6.w),
                Expanded(
                  child: Text(
                    next.state == TaskState.postponed
                        ? '${next.step.name.of(lang)} · ${context.tr('m3_task_postponed')}'
                        : '${next.step.name.of(lang)} · ${relDays(context, next.daysFrom(DateTime.now()))}',
                    style: ZType.caption.copyWith(color: ZaraiColors.ink),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
              ],
            ),
          ],
          if (top != null) ...[
            Gap(6.h),
            Row(
              children: [
                Icon(alertIcon(top.type), size: 16.sp, color: severityColor(top.severity)),
                Gap(6.w),
                Expanded(
                  child: Text(
                    top.titleOf(lang),
                    style: ZType.caption.copyWith(color: severityColor(top.severity), fontWeight: FontWeight.w600),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
              ],
            ),
          ],
        ],
      ),
    );
  }
}

/// A crop in the hub grid: crop, health, stage and season progress, the next
/// irrigation and the most urgent alert. Fixed-height; texts ellipsize.
class CropGridTile extends StatelessWidget {
  final CropDashboard dash;
  final VoidCallback onTap;
  const CropGridTile({super.key, required this.dash, required this.onTap});

  @override
  Widget build(BuildContext context) {
    final lang = langOf(context);
    final c = dash.crop;
    final info = cropInfo(c.cropType);
    final st = dash.stage;
    final next = dash.nextIrrigation;
    final top = dash.alerts.where((a) => a.severity != AlertSeverity.green).firstOrNull;
    final sub = [if (c.variety != null) c.variety!, if (c.plotName != null) c.plotName!].join(' · ');
    final rtl = Directionality.of(context) == TextDirection.rtl;
    final accent = top == null ? info.color : severityColor(top.severity);
    Widget line(IconData icon, Color color, String text, {bool bold = false}) => Row(
      children: [
        Icon(icon, size: 15.sp, color: color),
        Gap(6.w),
        Expanded(
          child: Text(
            text,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: ZType.caption.copyWith(
              height: 1.5,
              color: bold ? color : ZaraiColors.ink,
              fontWeight: bold ? FontWeight.w600 : FontWeight.w400,
            ),
          ),
        ),
      ],
    );

    return ZPanel(
      onTap: onTap,
      child: Stack(
        fit: StackFit.expand,
        children: [
          Positioned(
            top: -30.w,
            right: rtl ? null : -30.w,
            left: rtl ? -30.w : null,
            child: Container(
              width: 104.w,
              height: 104.w,
              decoration: BoxDecoration(shape: BoxShape.circle, color: info.color.withValues(alpha: 0.09)),
            ),
          ),
          PositionedDirectional(
            start: 0,
            top: 0,
            bottom: 0,
            child: Container(width: 4, color: accent),
          ),
          Padding(
            padding: EdgeInsetsDirectional.fromSTEB(16.w, 14.h, 12.w, 12.h),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    ZIconDisc(icon: info.icon, color: info.color, size: 46),
                    Gap(8.w),
                    Expanded(
                      child: Align(
                        alignment: AlignmentDirectional.topEnd,
                        child: HealthPill(health: dash.health),
                      ),
                    ),
                  ],
                ),
                Gap(10.h),
                Text(
                  context.trValue(c.cropType),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: ZType.h3.copyWith(height: 1.45),
                ),
                Text(
                  sub.isEmpty ? fmtDate(context, c.sowingDate, year: true) : sub,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: ZType.caption.copyWith(height: 1.5),
                ),
                const Spacer(),
                if (st != null) ...[
                  Text(
                    st.planned
                        ? context.tr('m3_planned_on', {'date': fmtDate(context, c.sowingDate)})
                        : context.tr('m3_day_stage', {'n': '${st.day}', 'stage': st.stage!.name.of(lang)}),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: ZType.caption.copyWith(height: 1.5, color: ZaraiColors.ink, fontWeight: FontWeight.w600),
                  ),
                  Gap(6.h),
                  SeasonBar(value: st.seasonProgress, color: info.color),
                  Gap(8.h),
                ],
                if (next != null && c.isActive)
                  line(
                    ZIcons.rain,
                    ZaraiColors.rain,
                    next.state == TaskState.postponed
                        ? '${next.step.name.of(lang)} · ${context.tr('m3_task_postponed')}'
                        : '${next.step.name.of(lang)} · ${relDays(context, next.daysFrom(DateTime.now()))}',
                  ),
                if (top != null) ...[
                  Gap(4.h),
                  line(alertIcon(top.type), severityColor(top.severity), top.titleOf(lang), bold: true),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// Today and the next two days: max temperature and rain.
class WeatherStrip extends StatelessWidget {
  final WeatherOutlook weather;
  const WeatherStrip({super.key, required this.weather});

  @override
  Widget build(BuildContext context) {
    const keys = ['wx_today', 'wx_tomorrow', 'wx_day_after'];
    return Row(
      children: [
        for (var i = 0; i < weather.days.length && i < 3; i++)
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(context.tr(keys[i]), style: ZType.caption),
                Text(
                  '${weather.days[i].tMax?.round() ?? '–'}° / ${weather.days[i].tMin?.round() ?? '–'}°',
                  textDirection: TextDirection.ltr,
                  style: ZType.label,
                ),
                Text(
                  weather.days[i].rainMm >= 0.5
                      ? context.tr('wx_rain_mm', {
                          'mm': weather.days[i].rainMm.toStringAsFixed(weather.days[i].rainMm < 10 ? 1 : 0),
                        })
                      : context.tr('wx_dry'),
                  style: ZType.caption.copyWith(
                    color: weather.days[i].rainMm >= 0.5 ? ZaraiColors.rain : ZaraiColors.matti,
                  ),
                ),
              ],
            ),
          ),
      ],
    );
  }
}

/// Label for day 0: "Sowing date", "Transplanting date", "Nursery sowing date".
String day0Label(BuildContext context, CropSpec? spec) => context.tr('m3_day0_${spec?.day0 ?? 'sowing'}');
