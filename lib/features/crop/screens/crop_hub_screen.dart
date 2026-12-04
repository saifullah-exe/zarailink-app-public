import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';

import '../../../core/constants/crops.dart';
import '../../../core/l10n/app_strings.dart';
import '../../../core/router/app_routes.dart';
import '../../../shared/widgets/widgets.dart';
import '../../zarai_bot/screens/askAiScreen.dart' show ZaraiHelpScreen;
import '../engine/crop_engine.dart';
import '../models/crop_models.dart';
import '../providers/crop_providers.dart';
import '../widgets/crop_widgets.dart';
import '../widgets/progress_check_in.dart';
import '../widgets/season_plan.dart';
import 'add_crop_screen.dart';
import 'crop_dashboard_screen.dart';
import 'crop_plan_screen.dart';
import 'planting_advisor_screen.dart';

/// Module 3 entry: the farmer's crops with stage, next irrigation and alerts,
/// area weather alerts, and the planting-date advisor.
class CropHubScreen extends ConsumerWidget {
  const CropHubScreen({super.key});

  Future<void> _refresh(WidgetRef ref) async {
    ref.invalidate(advisoryWeatherDataProvider);
    ref.invalidate(serverAlertsProvider);
    await ref.read(cropsProvider.notifier).refresh();
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    void push(Widget w) => Navigator.push(context, MaterialPageRoute(builder: (_) => w));
    final crops = ref.watch(cropsProvider);
    final dashboards = ref.watch(activeDashboardsProvider);
    final area = ref.watch(areaAlertsProvider).valueOrNull ?? const <CropAlert>[];
    final weather = ref.watch(weatherOutlookProvider).valueOrNull;
    final lang = langOf(context);

    return ProgressCheckIn(
      child: ZScaffold(
        title: context.tr('m3_title'),
        actions: [
          IconButton(
            tooltip: context.tr('m3_alert_log'),
            onPressed: () => showAlertLog(context, ref),
            icon: Icon(ZIcons.history, color: ZaraiColors.nehar, size: 22.sp),
          ),
        ],
        body: ZScrollBody(
          onRefresh: () => _refresh(ref),
          maxWidth: 1100,
          padding: EdgeInsets.only(top: 8.h, bottom: 32.h),
          children: [
            if (weather != null && weather.ageHours > 6)
              Padding(
                padding: EdgeInsets.only(bottom: 10.h),
                child: ZBanner(
                  tone: ZTone.warn,
                  icon: ZIcons.clock,
                  message: context.tr('m3_weather_as_of', {'h': '${weather.ageHours.floor()}'}),
                ),
              ),
            for (final a in area.where((a) => a.cropId == null).take(3))
              AlertCard(alert: a, onDismiss: () => ref.read(dismissedAlertsProvider.notifier).dismiss(a, lang)),
            _Stats(
              crops: (crops.valueOrNull ?? const <Crop>[]).where((c) => c.isActive).length,
              dashboards: dashboards.valueOrNull ?? const <CropDashboard>[],
              areaAlerts: area.where((a) => a.cropId == null && a.severity != AlertSeverity.green).length,
            ),
            Gap(22.h),
            ZSectionHeader(title: context.tr('quick_actions')),
            ZTileGrid(
              tileHeight: 164,
              minTileWidth: 150,
              children: [
                ZFeatureTile(
                  icon: ZIcons.calendar,
                  color: ZaraiColors.harvest,
                  title: context.tr('m3_plan_title'),
                  subtitle: context.tr('m3_plan_tile_sub'),
                  onTap: () => push(const PlantingAdvisorScreen()),
                ),
                ZFeatureTile(
                  icon: ZIcons.bot,
                  color: ZaraiColors.sky,
                  title: context.tr('m3_ask_dost'),
                  subtitle: context.tr('tool_ask_sub'),
                  onTap: () => push(const ZaraiHelpScreen()),
                ),
                ZFeatureTile(
                  icon: ZIcons.camera,
                  color: ZaraiColors.leaf,
                  title: context.tr('m3_scan_leaf'),
                  subtitle: context.tr('m3_scan_tile_sub'),
                  onTap: () => ZaraiRoutes.toDiseaseScan(context, ref),
                ),
                ZFeatureTile(
                  icon: ZIcons.history,
                  color: ZaraiColors.berry,
                  title: context.tr('m3_alert_log'),
                  subtitle: context.tr('m3_alert_log_sub'),
                  onTap: () => showAlertLog(context, ref),
                ),
              ],
            ),
            Gap(24.h),
            ZSectionHeader(
              title: context.tr('m3_active_crops'),
              action: (crops.valueOrNull ?? const <Crop>[]).any((c) => c.isActive) ? '+ ${context.tr('m3_add_crop')}' : null,
              onAction: () => push(const AddCropScreen()),
            ),
            crops.when(
              loading: () => const ZSkeletonList(count: 2, withImage: false),
              error: (e, _) =>
                  ZErrorState(message: context.tr('m3_load_failed'), onRetry: () => ref.invalidate(cropsProvider)),
              data: (list) {
                final active = list.where((c) => c.isActive).toList();
                if (active.isEmpty) {
                  return ZPanel(
                    child: ZEmptyState(
                      icon: ZIcons.crop,
                      title: context.tr('m3_empty_title'),
                      message: context.tr('m3_empty_body'),
                      actionLabel: context.tr('m3_add_crop'),
                      onAction: () => push(const AddCropScreen()),
                    ),
                  );
                }
                final dash = {for (final d in dashboards.valueOrNull ?? const <CropDashboard>[]) d.crop.id: d};
                return ZTileGrid(
                  tileHeight: 236,
                  minTileWidth: 160,
                  maxColumns: 4,
                  children: [
                    for (final c in active)
                      dash[c.id] == null
                          ? const _LoadingTile()
                          : CropGridTile(
                              dash: dash[c.id]!,
                              onTap: () => push(CropDashboardScreen(cropId: c.id)),
                            ),
                  ],
                );
              },
            ),
            if ((dashboards.valueOrNull ?? const <CropDashboard>[]).any((d) => d.spec != null)) ...[
              Gap(24.h),
              _SeasonPreview(dashboards: dashboards.valueOrNull!.where((d) => d.spec != null).toList()),
            ],
            _PastCrops(crops: crops.valueOrNull ?? const []),
          ],
        ),
      ),
    );
  }
}

/// Crops in the field, open alerts and tasks due today, at a glance.
class _Stats extends StatelessWidget {
  final int crops;
  final List<CropDashboard> dashboards;
  final int areaAlerts;
  const _Stats({required this.crops, required this.dashboards, required this.areaAlerts});

  @override
  Widget build(BuildContext context) {
    final alerts =
        areaAlerts +
        dashboards.fold<int>(0, (n, d) => n + d.alerts.where((a) => a.severity != AlertSeverity.green).length);
    final due = dashboards.fold<int>(
      0,
      (n, d) =>
          n +
          d.allTasks.where((t) => t.state == TaskState.due || t.state == TaskState.overdue).length,
    );
    return ZTileGrid(
      columns: 3,
      tileHeight: 76,
      spacing: 10,
      children: [
        ZStatTile(icon: ZIcons.crop, color: ZaraiColors.nehar, value: '$crops', label: context.tr('m3_stat_crops')),
        ZStatTile(
          icon: ZIcons.warning,
          color: alerts > 0 ? ZaraiColors.blight : ZaraiColors.healthy,
          value: '$alerts',
          label: context.tr('m3_stat_alerts'),
        ),
        ZStatTile(
          icon: ZIcons.rain,
          color: due > 0 ? ZaraiColors.sarson : ZaraiColors.rain,
          value: '$due',
          label: context.tr('m3_stat_due'),
        ),
      ],
    );
  }
}

class _LoadingTile extends StatelessWidget {
  const _LoadingTile();

  @override
  Widget build(BuildContext context) => const ZPanel(
    child: Center(child: ZDots(color: ZaraiColors.nehar, size: 8)),
  );
}

class _PastCrops extends StatelessWidget {
  final List<Crop> crops;
  const _PastCrops({required this.crops});

  @override
  Widget build(BuildContext context) {
    final past = crops.where((c) => !c.isActive).toList();
    if (past.isEmpty) return const SizedBox.shrink();
    return Padding(
      padding: EdgeInsets.only(top: 20.h),
      child: ZPanel(
        child: Theme(
          data: Theme.of(context).copyWith(dividerColor: Colors.transparent),
          child: ExpansionTile(
            title: Text(context.tr('m3_past_crops', {'n': '${past.length}'}), style: ZType.label),
            children: [
              for (final c in past)
                ListTile(
                  leading: cropInfo(c.cropType).glyph(26.sp),
                  title: Text(context.trValue(c.cropType)),
                  subtitle: Text(
                    '${context.tr('m3_status_${c.status}')} · ${fmtDate(context, c.actualHarvestDate ?? c.updatedAt, year: true)}',
                  ),
                  onTap: () =>
                      Navigator.push(context, MaterialPageRoute(builder: (_) => CropDashboardScreen(cropId: c.id))),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

/// FR3.5: the notification log of dismissed alerts.
/// The season chart of one crop right on My Crops (pick the crop with the
/// chips), with Calendar / Plan / Guide buttons, so the plan is one tap away.
class _SeasonPreview extends ConsumerStatefulWidget {
  final List<CropDashboard> dashboards;
  const _SeasonPreview({required this.dashboards});

  @override
  ConsumerState<_SeasonPreview> createState() => _SeasonPreviewState();
}

class _SeasonPreviewState extends ConsumerState<_SeasonPreview> {
  String? _cropId;

  @override
  Widget build(BuildContext context) {
    final lang = langOf(context);
    final list = widget.dashboards;
    final dash = list.where((d) => d.crop.id == _cropId).firstOrNull ?? list.first;
    final plan = SeasonPlan.of(dash, province: ref.watch(farmerAreaProvider).valueOrNull?.province);
    if (plan == null) return const SizedBox.shrink();
    void open(int tab) => Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => CropPlanScreen(cropId: dash.crop.id, initialTab: tab)),
    );
    String name(CropDashboard d) => d.spec?.name.of(lang) ?? context.trValue(d.crop.cropType);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        ZSectionHeader(
          title: context.tr('m3_sp_chart'),
          subtitle: context.tr('m3_sp_chart_sub'),
          action: context.tr('m3_sp_tab_calendar'),
          onAction: () => open(0),
        ),
        if (list.length > 1) ...[
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(
              children: [
                for (final d in list)
                  Padding(
                    padding: EdgeInsetsDirectional.only(end: 8.w),
                    child: ChoiceChip(
                      selected: d.crop.id == dash.crop.id,
                      showCheckmark: false,
                      avatar: cropInfo(d.crop.cropType).glyph(16.sp),
                      label: Text(
                        [name(d), if (d.crop.plotName != null) d.crop.plotName!].join(' · '),
                      ),
                      onSelected: (_) => setState(() => _cropId = d.crop.id),
                    ),
                  ),
              ],
            ),
          ),
          Gap(10.h),
        ],
        ZPanel(
          padding: EdgeInsets.fromLTRB(10.w, 12.h, 10.w, 12.h),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              if (list.length == 1) ...[
                Text(name(dash), style: ZType.label),
                Gap(8.h),
              ],
              SeasonChart(
                key: ValueKey(dash.crop.id),
                plan: plan,
                onTapEvent: (e) => showSeasonEventSheet(context, ref, plan, e),
              ),
              Gap(10.h),
              const SeasonLegend(),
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
      ],
    );
  }
}

/// Alert log: every alert the farmer dismissed, newest first, as a full
/// sheet (an empty log shows an explained empty state, not one tiny line).
Future<void> showAlertLog(BuildContext context, WidgetRef ref) => showZSheet(
  context,
  builder: (context) => Consumer(
    builder: (context, ref, _) {
      final log = ref.watch(dismissedAlertsProvider).valueOrNull ?? const <DismissedAlert>[];
      final items = [...log]..sort((a, b) => b.dismissedAt.compareTo(a.dismissedAt));
      final h = MediaQuery.sizeOf(context).height;
      return ConstrainedBox(
        constraints: BoxConstraints(minHeight: h * 0.45, maxHeight: h * 0.85),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Padding(
              padding: EdgeInsets.fromLTRB(16.w, 0, 16.w, 12.h),
              child: Row(
                children: [
                  const ZIconDisc(icon: ZIcons.history, color: ZaraiColors.berry, size: 44),
                  Gap(12.w),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(context.tr('m3_alert_log'), style: ZType.h3),
                        Text(context.tr('m3_alert_log_intro'), style: ZType.caption),
                      ],
                    ),
                  ),
                  if (items.isNotEmpty) ZStatusPill(label: '${items.length}', tone: ZTone.neutral),
                ],
              ),
            ),
            const Divider(height: 1),
            if (items.isEmpty)
              Padding(
                padding: EdgeInsets.symmetric(horizontal: 24.w, vertical: 32.h),
                child: Column(
                  children: [
                    const ZIconDisc(icon: ZIcons.ok, color: ZaraiColors.healthy, size: 64),
                    Gap(14.h),
                    Text(context.tr('m3_alert_log_empty'), style: ZType.label, textAlign: TextAlign.center),
                    Gap(6.h),
                    Text(context.tr('m3_alert_log_empty_body'), style: ZType.bodySm, textAlign: TextAlign.center),
                  ],
                ),
              )
            else
              Flexible(
                child: ListView.separated(
                  shrinkWrap: true,
                  padding: EdgeInsets.fromLTRB(16.w, 12.h, 16.w, 20.h),
                  itemCount: items.length,
                  separatorBuilder: (_, _) => Gap(8.h),
                  itemBuilder: (context, i) {
                    final d = items[i];
                    final color = severityColor(severityFrom(d.severity));
                    return Container(
                      padding: EdgeInsets.all(12.w),
                      decoration: BoxDecoration(
                        color: ZaraiColors.chuna,
                        borderRadius: BorderRadius.circular(12),
                        border: BorderDirectional(start: BorderSide(color: color, width: 4)),
                      ),
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Icon(ZIcons.notOk, color: color, size: 20.sp),
                          Gap(10.w),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(d.title, style: ZType.label),
                                Gap(2.h),
                                Text(
                                  context.tr('m3_dismissed_on', {'date': fmtDate(context, d.dismissedAt, year: true)}),
                                  style: ZType.caption,
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    );
                  },
                ),
              ),
          ],
        ),
      );
    },
  ),
);
