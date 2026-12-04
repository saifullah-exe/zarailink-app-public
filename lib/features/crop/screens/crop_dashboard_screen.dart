import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';

import '../../../core/constants/crops.dart';
import '../../../core/errors/app_error.dart';
import '../../../core/l10n/app_strings.dart';
import '../../../core/router/app_routes.dart';
import '../../../shared/widgets/widgets.dart';
import '../../zarai_bot/screens/askAiScreen.dart' show ZaraiHelpScreen;
import '../data/last_scan.dart';
import '../engine/crop_engine.dart';
import '../engine/crop_protection.dart';
import '../models/crop_models.dart';
import '../models/crop_protection.dart';
import '../providers/crop_providers.dart';
import '../widgets/crop_widgets.dart';
import '../widgets/progress_check_in.dart';
import '../widgets/season_plan.dart';
import 'crop_plan_screen.dart';

final lastScanProvider = FutureProvider.autoDispose.family<LastScan?, String>((ref, crop) {
  ref.watch(scanRevisionProvider);
  return LastScanStore.forCrop(crop);
});

/// SDS FR3.4 Crop Lifecycle Dashboard: stage and milestones, next
/// irrigation, fertiliser plan, colour-coded risk alerts, harvest window.
class CropDashboardScreen extends ConsumerWidget {
  final String cropId;
  const CropDashboardScreen({super.key, required this.cropId});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final dash = ref.watch(cropDashboardProvider(cropId));
    return ProgressCheckIn(
      cropId: cropId,
      child: ZScaffold(
        title: context.tr('m3_dashboard'),
        actions: [if (dash.valueOrNull != null) _Menu(dash: dash.valueOrNull!)],
        body: ZAsyncView<CropDashboard?>(
          value: dash,
          onRetry: () => ref.invalidate(cropDashboardProvider(cropId)),
          data: (d) => d == null ? ZEmptyState(icon: ZIcons.crop, title: context.tr('m3_crop_gone')) : _Body(dash: d),
        ),
      ),
    );
  }
}

class _Body extends ConsumerWidget {
  final CropDashboard dash;
  const _Body({required this.dash});


  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final lang = langOf(context);
    final c = dash.crop;
    final spec = dash.spec;
    final st = dash.stage;
    Future<void> done(CropTask t) => markStepDone(context, ref, dash, t);
    Future<void> move(CropTask t) => moveStepDate(context, ref, dash, t);
    final plan = SeasonPlan.of(dash, province: ref.watch(farmerAreaProvider).valueOrNull?.province);
    void open(int tab) => Navigator.push(context, MaterialPageRoute(builder: (_) => CropPlanScreen(cropId: c.id, initialTab: tab)));
    final moved = dash.allTasks.where((t) => t.state == TaskState.overdue).toList();
    final next = dash.nextIrrigation;
    final wx = dash.weather;
    void dismiss(CropAlert a) => ref.read(dismissedAlertsProvider.notifier).dismiss(a, lang);
    void ask() => Navigator.push(context, MaterialPageRoute(builder: (_) => ZaraiHelpScreen(focusCropId: c.id)));

    return ZScrollBody(
      onRefresh: () async {
        ref.invalidate(advisoryWeatherDataProvider);
        ref.invalidate(serverAlertsProvider);
        await ref.read(cropsProvider.notifier).refresh();
      },
      padding: EdgeInsets.only(top: 8.h, bottom: 40.h),
      children: [
        _Header(dash: dash),
        Gap(12.h),
        if (moved.isNotEmpty && c.isActive)
          Padding(
            padding: EdgeInsets.only(bottom: 10.h),
            child: ZBanner(
              tone: ZTone.bad,
              icon: ZIcons.warning,
              message: context.tr('m3_sp_moved_banner', {
                'n': '${moved.length}',
                'list': moved
                    .map((t) => '${t.step.name.of(lang)}: ${fmtDate(context, t.dueDate)}')
                    .join(' · '),
              }),
              action: TextButton(onPressed: () => open(1), child: Text(context.tr('m3_sp_see_plan'))),
            ),
          ),
        if (plan != null && st != null) ...[
          Gap(6.h),
          ZSectionHeader(
            title: context.tr('m3_sp_chart'),
            subtitle: context.tr('m3_sp_chart_sub'),
            action: context.tr('m3_sp_tab_calendar'),
            onAction: () => open(0),
          ),
          ZPanel(
            padding: EdgeInsets.fromLTRB(10.w, 12.h, 10.w, 12.h),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                SeasonChart(plan: plan, onTapEvent: (e) => showSeasonEventSheet(context, ref, plan, e)),
                Gap(10.h),
                const SeasonLegend(),
                Gap(12.h),
                ZBanner(
                  tone: sowFitTone(plan.sowing.fit),
                  icon: ZIcons.calendar,
                  message: sowFitText(context, plan),
                ),
              ],
            ),
          ),
          Gap(10.h),
          ZTileGrid(
            columns: 3,
            tileHeight: 128,
            spacing: 10,
            children: [
              ZFeatureTile(
                compact: true,
                icon: ZIcons.calendar,
                color: ZaraiColors.nehar,
                title: context.tr('m3_sp_tab_calendar'),
                onTap: () => open(0),
              ),
              ZFeatureTile(
                compact: true,
                icon: ZIcons.list,
                color: ZaraiColors.rain,
                title: context.tr('m3_sp_tab_plan'),
                onTap: () => open(1),
              ),
              ZFeatureTile(
                compact: true,
                icon: ZIcons.book,
                color: ZaraiColors.harvest,
                title: context.tr('m3_sp_tab_guide'),
                onTap: () => open(2),
              ),
            ],
          ),
          if (st.stage != null && c.isActive) ...[Gap(12.h), _NowCard(dash: dash)],
        ] else if (spec != null && st != null) ...[
          Gap(6.h),
          ZSectionHeader(title: context.tr('m3_timeline')),
          ZPanel(
            padding: EdgeInsets.symmetric(vertical: 8.h),
            child: StageTimeline(spec: spec, day0: c.sowingDate, status: st),
          ),
          if (st.stage != null && c.isActive) ...[Gap(12.h), _NowCard(dash: dash)],
        ],
        Gap(16.h),
        if (spec == null) ZBanner(tone: ZTone.info, icon: ZIcons.info, message: context.tr('m3_no_calendar')),
        if (wx == null && c.isActive)
          Padding(
            padding: EdgeInsets.only(bottom: 10.h),
            child: ZBanner(tone: ZTone.warn, icon: ZIcons.location, message: context.tr('m3_no_weather')),
          )
        else if (wx != null && wx.ageHours > 6)
          Padding(
            padding: EdgeInsets.only(bottom: 10.h),
            child: ZBanner(
              tone: ZTone.warn,
              icon: ZIcons.clock,
              message: context.tr('m3_weather_as_of', {'h': '${wx.ageHours.floor()}'}),
            ),
          ),
        if (dash.stale != null)
          AlertCard(
            alert: dash.stale!,
            onDismiss: () => dismiss(dash.stale!),
            actionLabel: context.tr('m3_scan_leaf'),
            onAction: () => ZaraiRoutes.toDiseaseScan(context, ref),
          ),
        if (dash.alerts.isEmpty && c.isActive)
          Padding(
            padding: EdgeInsets.only(bottom: 10.h),
            child: ZBanner(tone: ZTone.good, icon: ZIcons.ok, message: context.tr('m3_all_clear')),
          ),
        for (final a in dash.alerts)
          AlertCard(
            alert: a,
            onDismiss: () => dismiss(a),
            actionLabel: a.type == 'pest' ? context.tr('m3_scan_leaf') : null,
            onAction: a.type == 'pest' ? () => ZaraiRoutes.toDiseaseScan(context, ref) : null,
          ),
        if (c.isActive && dash.irrigations.isNotEmpty) ...[
          Gap(20.h),
          ZSectionHeader(title: context.tr('m3_next_irrigation')),
          ZPanel(
            child: Column(
              children: [
                if (next != null)
                  TaskRow(task: next, onDone: () => done(next), onMove: () => move(next))
                else
                  Padding(
                    padding: EdgeInsets.all(14.w),
                    child: Text(context.tr('m3_no_more_irrigation'), style: ZType.bodySm),
                  ),
                const Divider(height: 1),
                _AllTasks(
                  tasks: dash.irrigations,
                  title: context.tr('m3_all_irrigations'),
                  onDone: done,
                  onMove: move,
                ),
              ],
            ),
          ),
          if (wx != null) ...[
            Gap(10.h),
            ZPanel(
              padding: EdgeInsets.all(14.w),
              child: WeatherStrip(weather: wx),
            ),
          ],
        ],
        if (c.isActive && dash.nutrients.isNotEmpty) ...[
          Gap(20.h),
          ZSectionHeader(title: context.tr('m3_fertiliser_plan'), subtitle: context.tr('m3_fertiliser_sub')),
          ZPanel(
            child: Column(
              children: [
                if (dash.pendingNutrients.isEmpty)
                  Padding(
                    padding: EdgeInsets.all(14.w),
                    child: Text(context.tr('m3_fertiliser_done'), style: ZType.bodySm),
                  ),
                for (final t in dash.pendingNutrients) ...[
                  TaskRow(task: t, onDone: () => done(t), onMove: () => move(t)),
                  const Divider(height: 1),
                ],
                _AllTasks(tasks: dash.nutrients, title: context.tr('m3_all_fertiliser'), onDone: done, onMove: move),
              ],
            ),
          ),
        ],
        if (c.isActive && spec != null) ...[
          Gap(20.h),
          ZSectionHeader(
            title: context.tr('m3_pp_title'),
            subtitle: context.tr('m3_pp_sub'),
            action: context.tr('m3_pp_report'),
            onAction: () => showReportProblemSheet(context, ref, dash),
          ),
          if (dash.activeCourses.isEmpty)
            ZPanel(
              padding: EdgeInsets.all(14.w),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(context.tr('m3_pp_none'), style: ZType.bodySm),
                  Gap(10.h),
                  Wrap(
                    spacing: 8.w,
                    runSpacing: 8.h,
                    children: [
                      ZButton.tonal(
                        label: context.tr('m3_scan_leaf'),
                        icon: ZIcons.camera,
                        expand: false,
                        height: 38,
                        onPressed: () => ZaraiRoutes.toDiseaseScan(context, ref),
                      ),
                      ZButton.secondary(
                        label: context.tr('m3_pp_report'),
                        icon: ZIcons.bug,
                        expand: false,
                        height: 38,
                        onPressed: () => showReportProblemSheet(context, ref, dash),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          for (final course in dash.activeCourses)
            Padding(
              padding: EdgeInsets.only(bottom: 12.h),
              child: CourseCard(dash: dash, course: course, onDone: done, onMove: move),
            ),
        ],
        if (c.isActive && dash.soil.isNotEmpty) ...[
          Gap(20.h),
          ZSectionHeader(title: context.tr('m3_soil_title'), subtitle: _soilSubtitle(context, dash)),
          ZPanel(
            child: Column(
              children: [
                for (var i = 0; i < dash.soil.length; i++) ...[
                  if (i > 0) const Divider(height: 1),
                  TaskRow(
                    task: dash.soil[i],
                    onDone: () => done(dash.soil[i]),
                    onMove: () => move(dash.soil[i]),
                  ),
                ],
              ],
            ),
          ),
        ],
        if (dash.harvest != null) ...[Gap(20.h), _HarvestCard(dash: dash)],
        Gap(20.h),
        _ScanCard(dash: dash),
        Gap(20.h),
        ZSectionHeader(title: context.tr('quick_actions')),
        ZTileGrid(
          columns: 3,
          tileHeight: 124,
          spacing: 10,
          children: [
            ZFeatureTile(
              compact: true,
              icon: ZIcons.bot,
              color: ZaraiColors.sky,
              title: context.tr('m3_ask_dost'),
              onTap: ask,
            ),
            ZFeatureTile(
              compact: true,
              icon: ZIcons.camera,
              color: ZaraiColors.leaf,
              title: context.tr('m3_scan_leaf'),
              onTap: () => ZaraiRoutes.toDiseaseScan(context, ref),
            ),
            ZFeatureTile(
              compact: true,
              icon: ZIcons.treatment,
              color: ZaraiColors.berry,
              title: context.tr('m3_log_treatment'),
              onTap: () => showTreatmentSheet(context, ref, dash.crop),
            ),
          ],
        ),
        Gap(20.h),
        _History(dash: dash),
      ],
    );
  }
}

class _Header extends StatelessWidget {
  final CropDashboard dash;
  const _Header({required this.dash});

  @override
  Widget build(BuildContext context) {
    final lang = langOf(context);
    final c = dash.crop;
    final st = dash.stage;
    final spec = dash.spec;
    final info = cropInfo(c.cropType);
    final sub = [
      if (c.variety != null) c.variety!,
      if (c.plotName != null) c.plotName!,
      if (c.areaAcres != null)
        context.tr('m3_acres', {'n': c.areaAcres!.toStringAsFixed(c.areaAcres! % 1 == 0 ? 0 : 1)}),
    ].join(' · ');
    return ZHeroCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 52.w,
                height: 52.w,
                decoration: BoxDecoration(color: Colors.white.withValues(alpha: 0.14), shape: BoxShape.circle),
                child: Center(child: info.glyph(28.sp, color: Colors.white)),
              ),
              Gap(12.w),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(context.trValue(c.cropType), style: ZType.h1.copyWith(color: ZHeroCard.onHero)),
                    if (sub.isNotEmpty)
                      Text(
                        sub,
                        style: ZType.bodySm.copyWith(color: ZHeroCard.onHeroMuted),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                  ],
                ),
              ),
              if (c.isActive)
                HealthPill(health: dash.health)
              else
                ZStatusPill(label: context.tr('m3_status_${c.status}')),
            ],
          ),
          Gap(14.h),
          if (st != null && spec != null) ...[
            Text(
              st.planned
                  ? context.tr('m3_planned_on', {'date': fmtDate(context, c.sowingDate)})
                  : '${st.stage!.name.of(lang)} · ${context.tr('m3_day_of', {'n': '${st.day}', 'total': '${spec.durationMin}–${spec.durationMax}'})}',
              style: ZType.label.copyWith(color: ZaraiColors.sarson),
            ),
            Gap(8.h),
            SeasonBar(value: st.seasonProgress, color: ZaraiColors.sarson, track: Colors.white.withValues(alpha: 0.2)),
            if (st.nextStage != null && st.nextStageStart != null && c.isActive) ...[
              Gap(8.h),
              Text(
                context.tr('m3_next_stage', {
                  'stage': st.nextStage!.name.of(lang),
                  'date': fmtDate(context, st.nextStageStart!),
                }),
                style: ZType.bodySm.copyWith(color: ZHeroCard.onHeroMuted),
              ),
            ],
          ],
          Gap(4.h),
          Text(
            '${day0Label(context, spec)}: ${fmtDate(context, c.sowingDate, year: true)}',
            style: ZType.caption.copyWith(color: ZHeroCard.onHeroMuted),
          ),
          if (c.pendingSync)
            Padding(
              padding: EdgeInsets.only(top: 6.h),
              child: Row(
                children: [
                  Icon(ZIcons.offline, size: 14.sp, color: ZHeroCard.onHeroMuted),
                  Gap(6.w),
                  Text(context.tr('m3_saved_on_phone'), style: ZType.caption.copyWith(color: ZHeroCard.onHeroMuted)),
                ],
              ),
            ),
        ],
      ),
    );
  }
}

/// What to do in the current stage, and what to watch for.
class _NowCard extends StatelessWidget {
  final CropDashboard dash;
  const _NowCard({required this.dash});

  @override
  Widget build(BuildContext context) {
    final lang = langOf(context);
    final s = dash.stage!.stage!;
    return ZPanel(
      color: ZaraiColors.selectedTint,
      borderColor: ZaraiColors.neharSoft,
      padding: EdgeInsets.all(14.w),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            context.tr('m3_this_stage', {'stage': s.name.of(lang)}),
            style: ZType.label.copyWith(color: ZaraiColors.nehar),
          ),
          Gap(4.h),
          Text(s.tip.of(lang), style: ZType.body),
          if (dash.watch.isNotEmpty) ...[
            Gap(10.h),
            Text(context.tr('m3_watch_for'), style: ZType.caption.copyWith(fontWeight: FontWeight.w700)),
            Gap(4.h),
            Wrap(
              spacing: 6.w,
              runSpacing: 6.h,
              children: [
                for (final w in dash.watch) ZStatusPill(label: w.of(lang), tone: ZTone.warn, icon: ZIcons.bug),
              ],
            ),
          ],
        ],
      ),
    );
  }
}

class _AllTasks extends ConsumerWidget {
  final List<CropTask> tasks;
  final String title;
  final ValueChanged<CropTask> onDone;
  final ValueChanged<CropTask> onMove;
  const _AllTasks({required this.tasks, required this.title, required this.onDone, required this.onMove});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return Theme(
      data: Theme.of(context).copyWith(dividerColor: Colors.transparent),
      child: ExpansionTile(
        title: Text(
          title,
          style: ZType.bodySm.copyWith(color: ZaraiColors.nehar, fontWeight: FontWeight.w600),
        ),
        childrenPadding: EdgeInsets.zero,
        children: [
          for (final t in tasks)
            TaskRow(
              task: t,
              onDone: () => onDone(t),
              onMove: () => onMove(t),
              onUndo: t.doneBy == null ? null : () => ref.read(cropActionsProvider.notifier).undo(t.doneBy!.id),
            ),
        ],
      ),
    );
  }
}

class _HarvestCard extends ConsumerWidget {
  final CropDashboard dash;
  const _HarvestCard({required this.dash});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final h = dash.harvest!;
    final c = dash.crop;
    final due = dash.stage?.harvestDue ?? false;
    return ZPanel(
      padding: EdgeInsets.all(14.w),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              ZIconDisc(icon: ZIcons.grain, color: ZaraiColors.wheat, size: 42),
              Gap(12.w),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(context.tr('m3_harvest_window'), style: ZType.label),
                    Text('${fmtDate(context, h.from)} – ${fmtDate(context, h.to, year: true)}', style: ZType.body),
                  ],
                ),
              ),
            ],
          ),
          if (c.actualHarvestDate != null) ...[
            Gap(8.h),
            Text(
              context.tr('m3_harvested_on', {'date': fmtDate(context, c.actualHarvestDate!, year: true)}),
              style: ZType.bodySm,
            ),
          ],
          if ((dash.stage?.overdue ?? false) && c.isActive) ...[
            Gap(8.h),
            ZBanner(tone: ZTone.warn, icon: ZIcons.grain, message: context.tr('m3_harvest_overdue')),
          ],
          if (h.rainSoon && c.isActive) ...[
            Gap(8.h),
            ZBanner(tone: ZTone.warn, icon: ZIcons.cloudRain, message: context.tr('m3_harvest_rain')),
          ],
          if (due && c.isActive) ...[
            Gap(10.h),
            ZButton.tonal(
              label: context.tr('m3_mark_harvested'),
              icon: ZIcons.check,
              onPressed: () async {
                final on = await showDatePicker(
                  context: context,
                  initialDate: DateTime.now(),
                  firstDate: c.sowingDate,
                  lastDate: DateTime.now(),
                );
                if (on != null) await ref.read(cropsProvider.notifier).markHarvested(c, on);
              },
            ),
          ],
        ],
      ),
    );
  }
}

/// Latest disease scan of this crop, with "log treatment" (cure confirmation).
class _ScanCard extends ConsumerWidget {
  final CropDashboard dash;
  const _ScanCard({required this.dash});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final scan = ref.watch(lastScanProvider(dash.crop.cropType)).valueOrNull;
    if (scan == null) return const SizedBox.shrink();
    final ago = DateTime.now().difference(scan.at).inDays;
    final tone = scan.healthy ? ZTone.good : (scan.unsure ? ZTone.neutral : ZTone.warn);
    return ZPanel(
      padding: EdgeInsets.all(14.w),
      child: Row(
        children: [
          ZIconDisc(icon: ZIcons.disease, color: ZaraiColors.leaf, size: 42),
          Gap(12.w),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(context.tr('m3_last_scan'), style: ZType.caption),
                Text(scan.label, style: ZType.label),
                Text(relDays(context, -ago), style: ZType.caption),
              ],
            ),
          ),
          ZStatusPill(label: '${(scan.confidence * 100).round()}%', tone: tone),
        ],
      ),
    );
  }
}

class _History extends ConsumerWidget {
  final CropDashboard dash;
  const _History({required this.dash});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final all = ref.watch(cropActionsProvider).valueOrNull ?? const <CropAction>[];
    final mine = all.where((a) => a.cropId == dash.crop.id).toList()
      ..sort((a, b) => b.completedAt.compareTo(a.completedAt));
    if (mine.isEmpty) return const SizedBox.shrink();
    final names = {
      for (final t in [...dash.irrigations, ...dash.nutrients]) t.step.id: t.step.name.of(langOf(context)),
    };
    return ZPanel(
      child: Theme(
        data: Theme.of(context).copyWith(dividerColor: Colors.transparent),
        child: ExpansionTile(
          title: Text(context.tr('m3_history', {'n': '${mine.length}'}), style: ZType.label),
          children: [
            for (final a in mine.take(30))
              ListTile(
                dense: true,
                leading: Icon(switch (a.type) {
                  'irrigation' => ZIcons.rain,
                  'fertilizer' => ZIcons.lab,
                  'pesticide' => ZIcons.spray,
                  'treatment' => ZIcons.treatment,
                  'disease_check' => ZIcons.disease,
                  _ => ZIcons.notes,
                }, color: ZaraiColors.nehar),
                title: Text(
                  names[a.stepId] ?? [context.tr('m3_action_${a.type}'), if (a.disease != null) a.disease!].join(': '),
                ),
                subtitle: Text(
                  [
                    fmtDate(context, a.completedAt, year: true),
                    if (a.outcome != null) context.tr('m3_outcome_${a.outcome}'),
                    if (a.pendingSync) context.tr('m3_saved_on_phone'),
                  ].join(' · '),
                ),
                trailing: IconButton(
                  tooltip: context.tr('m3_undo'),
                  icon: Icon(ZIcons.delete, size: 18.sp, color: ZaraiColors.matti),
                  onPressed: () => ref.read(cropActionsProvider.notifier).undo(a.id),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

class _Menu extends ConsumerWidget {
  final CropDashboard dash;
  const _Menu({required this.dash});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final c = dash.crop;
    final notifier = ref.read(cropsProvider.notifier);
    return PopupMenuButton<String>(
      icon: Icon(ZIcons.more, color: ZaraiColors.nehar),
      onSelected: (v) async {
        switch (v) {
          case 'date':
            final d = await showDatePicker(
              context: context,
              initialDate: c.sowingDate,
              firstDate: DateTime.now().subtract(const Duration(days: 400)),
              lastDate: DateTime.now().add(const Duration(days: 180)),
              helpText: day0Label(context, dash.spec),
            );
            if (d != null) {
              final spec = dash.spec;
              await notifier.save(
                c.copyWith(
                  sowingDate: day(d),
                  expectedHarvestDate: spec == null ? null : day(d).add(Duration(days: spec.durationMin)),
                ),
              );
            }
          case 'failed':
            final ok = await showZConfirm(
              context,
              title: context.tr('m3_mark_failed'),
              message: context.tr('m3_mark_failed_body'),
              confirmLabel: context.tr('m3_mark_failed'),
            );
            if (ok) await notifier.markFailed(c);
          case 'delete':
            final ok = await showZConfirm(
              context,
              title: context.tr('m3_delete'),
              message: context.tr('m3_delete_body'),
              confirmLabel: context.tr('m3_delete'),
            );
            if (ok && context.mounted) {
              await notifier.remove(c.id);
              if (context.mounted) Navigator.pop(context);
            }
        }
      },
      itemBuilder: (context) => [
        PopupMenuItem(value: 'date', child: Text(context.tr('m3_edit_date'))),
        if (c.isActive) PopupMenuItem(value: 'failed', child: Text(context.tr('m3_mark_failed'))),
        PopupMenuItem(value: 'delete', child: Text(context.tr('m3_delete'))),
      ],
    );
  }
}

/// Cure confirmation (ZaraiDost flow, SDS Fig 3.7): which problem was
/// treated and how it went. Restores the crop's health when it worked.
Future<void> showTreatmentSheet(BuildContext context, WidgetRef ref, Crop crop) async {
  final scan = await LastScanStore.forCrop(crop.cropType);
  if (!context.mounted) return;
  final disease = TextEditingController(text: scan != null && !scan.healthy && !scan.unsure ? scan.label : '');
  final notes = TextEditingController();
  var outcome = 'better';
  try {
    await showZSheet(
      context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setState) => Padding(
          padding: EdgeInsets.fromLTRB(16.w, 4.h, 16.w, 20.h),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(ctx.tr('m3_log_treatment'), style: ZType.h3),
              Gap(12.h),
              ZField(label: ctx.tr('m3_treated_problem'), controller: disease, hint: ctx.tr('m3_treated_hint')),
              Gap(12.h),
              Text(ctx.tr('m3_how_now'), style: ZType.label),
              Gap(6.h),
              ZChoiceChips<String>(
                options: const ['cured', 'better', 'same', 'worse'],
                selected: outcome,
                labelOf: (o) => ctx.tr('m3_outcome_$o'),
                onSelected: (o) => setState(() => outcome = o),
              ),
              Gap(12.h),
              ZField(label: ctx.tr('m3_notes'), controller: notes, maxLines: 2),
              Gap(16.h),
              ZButton(
                label: ctx.tr('m3_save'),
                icon: ZIcons.check,
                onPressed: () async {
                  try {
                    await ref
                        .read(cropActionsProvider.notifier)
                        .log(
                          cropId: crop.id,
                          type: 'treatment',
                          disease: disease.text.trim().isEmpty ? null : disease.text.trim(),
                          outcome: outcome,
                          notes: notes.text.trim().isEmpty ? null : notes.text.trim(),
                        );
                    if (ctx.mounted) Navigator.pop(ctx);
                  } catch (e) {
                    if (ctx.mounted) showZSnack(ctx, describeError(e).message, tone: ZTone.bad);
                  }
                },
              ),
            ],
          ),
        ),
      ),
    );
  } finally {
    disease.dispose();
    notes.dispose();
  }
}

String _soilSubtitle(BuildContext context, CropDashboard dash) {
  final s = dash.soilStatus;
  if (s?.lastTestAt == null) return context.tr('m3_soil_none');
  return context.tr('m3_soil_tested', {
    'date': fmtDate(context, s!.lastTestAt!, year: true),
    'overall': s.overall == null ? '' : ' · ${context.trValue(s.overall!)}',
  });
}

/// One running treatment: the problem, the medicine and its dose, every
/// dated step (field work, sprays, the check) with Mark done / Move date,
/// the other allowed medicines, and next season's prevention.
class CourseCard extends ConsumerWidget {
  final CropDashboard dash;
  final ProtectionCourse course;
  final ValueChanged<CropTask> onDone, onMove;
  const CourseCard({super.key, required this.dash, required this.course, required this.onDone, required this.onMove});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final lang = langOf(context);
    final p = course.problem;
    final book = ref.watch(protectionBookProvider).valueOrNull;
    return ZPanel(
      padding: EdgeInsets.all(14.w),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              ZIconDisc(icon: p == null ? ZIcons.camera : ZIcons.bug, color: ZaraiColors.berry, size: 42),
              Gap(10.w),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(p?.name.of(lang) ?? context.tr('m3_pp_unclear'), style: ZType.h3),
                    Text(
                      context.tr(course.source == 'report' ? 'm3_pp_found_report' : 'm3_pp_found_scan', {
                        'date': fmtDate(context, course.start),
                      }),
                      style: ZType.caption,
                    ),
                  ],
                ),
              ),
              Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  if (p != null) ZStatusPill(label: context.tr('m3_pp_kind_${p.kind}'), tone: ZTone.warn),
                  if (course.round > 1) ...[
                    Gap(4.h),
                    ZStatusPill(label: context.tr('m3_pp_round', {'n': '${course.round}'}), tone: ZTone.bad),
                  ],
                ],
              ),
            ],
          ),
          if (course.tooCloseToHarvest) ...[
            Gap(10.h),
            ZBanner(tone: ZTone.bad, icon: ZIcons.warning, message: context.tr('m3_pp_too_close')),
          ],
          if (course.product != null) ...[
            Gap(12.h),
            Text(context.tr('m3_pp_medicine'), style: ZType.caption.copyWith(fontWeight: FontWeight.w700)),
            Gap(6.h),
            MedicineCard(product: course.product!, chosen: true, sprayUntil: course.sprayUntil),
            if (course.round > 1) ...[
              Gap(6.h),
              Text(context.tr('m3_pp_rotated'), style: ZType.caption),
            ],
          ],
          Gap(8.h),
          for (final t in course.tasks) ...[
            TaskRow(task: t, onDone: () => onDone(t), onMove: t.kind == TaskKind.check ? null : () => onMove(t)),
            const Divider(height: 1),
          ],
          if (p != null && book != null) ...[
            Gap(8.h),
            Theme(
              data: Theme.of(context).copyWith(dividerColor: Colors.transparent),
              child: ExpansionTile(
                tilePadding: EdgeInsets.zero,
                title: Text(
                  context.tr('m3_pp_more'),
                  style: ZType.bodySm.copyWith(color: ZaraiColors.nehar, fontWeight: FontWeight.w600),
                ),
                expandedCrossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  ProtectionPlanBody(
                    problem: p,
                    products: course.others,
                    chosen: course.product,
                    plan: null,
                  ),
                  Gap(6.h),
                  Text(context.tr('m3_pp_safety_title'), style: ZType.caption.copyWith(fontWeight: FontWeight.w700)),
                  Gap(4.h),
                  for (final s in book.safety)
                    Padding(
                      padding: EdgeInsets.only(bottom: 4.h),
                      child: Text('• ${s.of(lang)}', style: ZType.bodySm),
                    ),
                ],
              ),
            ),
          ],
        ],
      ),
    );
  }
}

/// "Report a problem": for a crop without a leaf scanner (rice, onion, gram,
/// mustard), a pest the scanner does not see, or an unclear scan. The farmer
/// picks what they see; the same treatment course starts. Logged as a
/// `disease_check` action with the problem key and notes `reported`.
Future<void> showReportProblemSheet(BuildContext context, WidgetRef ref, CropDashboard dash) async {
  final book = await ref.read(protectionBookProvider.future);
  final spec = dash.spec;
  if (spec == null || !context.mounted) return;
  final problems = book.problemsOf(spec.key).where((p) => p.canReport).toList();
  final picked = await showZSheet<ProtectProblem>(
    context,
    builder: (ctx) {
      final lang = langOf(ctx);
      return ConstrainedBox(
        constraints: BoxConstraints(maxHeight: MediaQuery.sizeOf(ctx).height * 0.8),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Padding(
              padding: EdgeInsets.fromLTRB(16.w, 0, 16.w, 8.h),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(ctx.tr('m3_pp_report_title', {'crop': spec.name.of(lang)}), style: ZType.h3),
                  Gap(4.h),
                  Text(ctx.tr('m3_pp_report_body'), style: ZType.bodySm),
                ],
              ),
            ),
            Flexible(
              child: ListView(
                shrinkWrap: true,
                padding: EdgeInsets.symmetric(horizontal: 8.w),
                children: [
                  for (final p in problems)
                    ListTile(
                      leading: Icon(p.kind == 'pest' ? ZIcons.bug : ZIcons.disease, color: ZaraiColors.berry),
                      title: Text(p.name.of(lang), style: ZType.label),
                      subtitle: Text(ctx.tr('m3_pp_kind_${p.kind}'), style: ZType.caption),
                      trailing: Icon(ZIcons.chevronForward, size: 18.sp),
                      onTap: () => Navigator.pop(ctx, p),
                    ),
                ],
              ),
            ),
            Padding(
              padding: EdgeInsets.fromLTRB(16.w, 8.h, 16.w, 16.h),
              child: ZButton.secondary(
                label: ctx.tr('m3_pp_not_listed'),
                icon: ZIcons.camera,
                onPressed: () {
                  Navigator.pop(ctx);
                  ZaraiRoutes.toDiseaseScan(context, ref);
                },
              ),
            ),
          ],
        ),
      );
    },
  );
  if (picked == null || !context.mounted) return;
  try {
    await ref
        .read(cropActionsProvider.notifier)
        .log(cropId: dash.crop.id, type: 'disease_check', disease: picked.key, notes: 'reported');
    if (context.mounted) {
      showZSnack(context, context.tr('m3_pp_report_saved', {'problem': picked.name.of(langOf(context))}), tone: ZTone.good);
    }
  } catch (e) {
    if (context.mounted) showZErrorDialog(context, e);
  }
}
