import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:url_launcher/url_launcher.dart';

import 'package:zarailink_app/core/errors/app_error.dart';
import 'package:zarailink_app/core/l10n/app_strings.dart';
import 'package:zarailink_app/core/models/farm_plot.dart';
import 'package:zarailink_app/shared/widgets/widgets.dart';

import '../../farm/providers/plots_provider.dart';
import '../../farm/widgets/plot_sheet.dart';
import '../models/soil_models.dart';
import '../providers/soil_providers.dart';
import '../widgets/soil_widgets.dart';
import 'soil_entry_screen.dart';
import 'soil_result_screen.dart';
import 'soil_scan_screen.dart';

/// Soil tab (SDS Module 2): pick a plot, read a lab report or type its
/// values, see what the area's soil is usually like, past tests, and where
/// to get a test done.
class SoilAnalysis extends ConsumerWidget {
  const SoilAnalysis({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final plots = ref.watch(plotsProvider);
    return Material(
      color: ZaraiColors.chuna,
      child: ZAsyncView<List<FarmPlot>>(
        value: plots,
        onRetry: () => ref.invalidate(plotsProvider),
        loading: const Center(child: ZLoader()),
        isEmpty: (l) => l.isEmpty,
        empty: ZPage(
          child: Center(
            child: SingleChildScrollView(
              child: ZEmptyState(
                icon: ZIcons.field,
                title: context.tr('soil_no_plot_title'),
                message: context.tr('soil_no_plot_body'),
                actionLabel: context.tr('plot_add'),
                onAction: () => showPlotSheet(context),
              ),
            ),
          ),
        ),
        data: (list) {
          final wanted = ref.watch(selectedPlotIdProvider);
          final plot = list.firstWhere((p) => p.id == wanted, orElse: () => list.first);
          return _SoilHome(plot: plot, plots: list);
        },
      ),
    );
  }
}

class _SoilHome extends ConsumerWidget {
  final FarmPlot plot;
  final List<FarmPlot> plots;
  const _SoilHome({required this.plot, required this.plots});

  Future<void> _refresh(WidgetRef ref) async {
    ref.invalidate(areaEstimateProvider(plot.id));
    ref.invalidate(soilLabsProvider(plot.id));
    ref.invalidate(soilHistoryProvider(plot.id));
    ref.invalidate(plotsProvider);
    await ref.read(plotsProvider.future);
  }

  void _push(BuildContext context, Widget w) => Navigator.push(context, MaterialPageRoute(builder: (_) => w));

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return ZScrollBody(
      onRefresh: () => _refresh(ref),
      padding: EdgeInsets.only(top: 8.h, bottom: 40.h),
      children: [
        _PlotCard(plot: plot, plots: plots),
        Gap(16.h),
        ZTileGrid(
          columns: 2,
          tileHeight: 172,
          spacing: 10,
          children: [
            ZFeatureTile(
              icon: ZIcons.camera,
              color: ZaraiColors.nehar,
              title: context.tr('soil_scan_report'),
              subtitle: context.tr('soil_scan_report_sub'),
              onTap: () => _push(context, SoilScanScreen(plot: plot)),
            ),
            ZFeatureTile(
              icon: ZIcons.edit,
              color: ZaraiColors.soil,
              title: context.tr('soil_type_values'),
              subtitle: context.tr('soil_type_values_sub'),
              onTap: () => _push(context, SoilEntryScreen(plot: plot)),
            ),
          ],
        ),
        Gap(24.h),
        ZSectionHeader(title: context.tr('soil_area_title'), subtitle: context.tr('soil_area_sub')),
        _AreaSection(plot: plot),
        Gap(24.h),
        ZSectionHeader(title: context.tr('soil_history_title')),
        _HistorySection(plot: plot),
        Gap(24.h),
        ZSectionHeader(title: context.tr('soil_labs_title'), subtitle: context.tr('soil_labs_sub')),
        _LabsSection(plot: plot),
      ],
    );
  }
}

/// The chosen plot: name, size, crop on it and its last soil result. Tap
/// to switch plots or add, edit and delete them.
class _PlotCard extends ConsumerWidget {
  final FarmPlot plot;
  final List<FarmPlot> plots;
  const _PlotCard({required this.plot, required this.plots});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final crop = plot.activeCrop;
    final soil = plot.latestSoil;
    return ZPanel(
      onTap: () => showZSheet<void>(context, builder: (_) => const _PlotPicker()),
      padding: EdgeInsets.all(14.w),
      child: Row(
        children: [
          ZIconDisc(icon: ZIcons.field, color: ZaraiColors.leaf),
          Gap(12.w),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(plot.plotName, style: ZType.h3),
                Text(
                  [
                    if (plot.areaAcres != null) context.tr('acres_n', {'n': fmtSoil(plot.areaAcres!)}),
                    if (crop != null) soilCropLabel(context, crop.cropType.toLowerCase()),
                  ].join(' · '),
                  style: ZType.caption,
                ),
              ],
            ),
          ),
          if (soil != null) ZStatusPill(label: overallLabel(context, soil.overall), tone: overallTone(soil.overall)),
          Gap(6.w),
          Icon(ZIcons.chevronDown, color: ZaraiColors.matti, size: 20.sp),
        ],
      ),
    );
  }
}

class _PlotPicker extends ConsumerWidget {
  const _PlotPicker();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final plots = ref.watch(plotsProvider).valueOrNull ?? const <FarmPlot>[];
    final selected = ref.watch(selectedPlotIdProvider) ?? (plots.isEmpty ? null : plots.first.id);
    return ZPage(
      padding: EdgeInsets.only(bottom: 20.h),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(context.tr('plots_mine'), style: ZType.h2),
          Gap(10.h),
          Flexible(
            child: ListView(
              shrinkWrap: true,
              children: [
                for (final p in plots)
                  ListTile(
                    contentPadding: EdgeInsets.zero,
                    leading: Icon(
                      p.id == selected ? Icons.radio_button_checked : Icons.radio_button_off,
                      color: ZaraiColors.nehar,
                    ),
                    title: Text(p.plotName, style: ZType.label),
                    subtitle: Text(
                      p.activeCrop == null
                          ? context.tr('plot_free')
                          : context.tr('plot_has_crop', {'crop': soilCropLabel(context, p.activeCrop!.cropType.toLowerCase())}),
                      style: ZType.caption,
                    ),
                    onTap: () {
                      ref.read(selectedPlotIdProvider.notifier).state = p.id;
                      Navigator.pop(context);
                    },
                    trailing: PopupMenuButton<String>(
                      icon: Icon(ZIcons.more, size: 20.sp),
                      onSelected: (v) async {
                        if (v == 'edit') {
                          await showPlotSheet(context, plot: p);
                        } else if (await confirmDeletePlot(context, ref, p) && p.id == selected) {
                          ref.read(selectedPlotIdProvider.notifier).state = null;
                        }
                      },
                      itemBuilder: (_) => [
                        PopupMenuItem(value: 'edit', child: Text(context.tr('edit'))),
                        PopupMenuItem(value: 'delete', child: Text(context.tr('delete'))),
                      ],
                    ),
                  ),
              ],
            ),
          ),
          Gap(10.h),
          ZButton.tonal(
            label: context.tr('plot_add'),
            icon: ZIcons.add,
            onPressed: () async {
              final p = await showPlotSheet(context);
              if (p != null) ref.read(selectedPlotIdProvider.notifier).state = p.id;
            },
          ),
        ],
      ),
    );
  }
}

/// Without a GPS point the area estimate and nearby labs can't be found.
class _NeedsLocation extends StatelessWidget {
  final FarmPlot plot;
  const _NeedsLocation({required this.plot});

  @override
  Widget build(BuildContext context) => ZBanner(
        tone: ZTone.info,
        icon: ZIcons.location,
        message: context.tr('soil_plot_no_gps'),
        action: TextButton(onPressed: () => showPlotSheet(context, plot: plot), child: Text(context.tr('plot_add_gps'))),
      );
}

class _AreaSection extends ConsumerWidget {
  final FarmPlot plot;
  const _AreaSection({required this.plot});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    if (!plot.hasLocation) return _NeedsLocation(plot: plot);
    final est = ref.watch(areaEstimateProvider(plot.id));
    return est.when(
      skipLoadingOnRefresh: true,
      loading: () => const ZSkeletonList(count: 2, withImage: false),
      error: (e, _) => ZErrorState(message: describeError(e).message, onRetry: () => ref.invalidate(areaEstimateProvider(plot.id))),
      data: (a) => AreaEstimateCard(estimate: a),
    );
  }
}

/// FR2.8. UI rules: always the disclaimer; every value with its source and
/// sample count; pH only from surveys (never a map guess).
class AreaEstimateCard extends StatelessWidget {
  final AreaEstimate estimate;
  const AreaEstimateCard({super.key, required this.estimate});

  static ZTone _sodicTone(String level) => switch (level) {
        'high' => ZTone.bad,
        'medium' => ZTone.warn,
        'low' => ZTone.good,
        _ => ZTone.neutral,
      };

  @override
  Widget build(BuildContext context) {
    final a = estimate;
    if (!a.available) {
      return ZBanner(tone: ZTone.info, icon: ZIcons.info, message: a.message ?? context.tr('soil_outside_punjab'));
    }
    Widget item(String title, Widget body) => Padding(
          padding: EdgeInsets.symmetric(vertical: 8.h),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [Text(title, style: ZType.label), body]),
        );
    Widget line(String s) => Text(s, style: ZType.bodySm);

    final phAvg = a.phAverage;
    final rows = <Widget>[
      if (a.soilTypeText != null)
        item(
          context.tr('soil_est_type'),
          Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            line(a.soilTypeText!),
            SoilSourceLine(source: a.soilTypeSource),
          ]),
        ),
      if (a.phMean != null || phAvg?.value != null)
        item(
          context.tr('soil_est_ph'),
          Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            if (a.phMean != null) ...[
              line(context.tr('soil_est_ph_mean', {'v': fmtSoil(a.phMean!)})),
              if (a.phPctAbove85 != null) line(context.tr('soil_est_ph_high', {'pct': fmtSoil(a.phPctAbove85!)})),
              SoilSourceLine(source: a.phSource),
            ],
            if (phAvg?.value != null) ...[
              line(context.tr('soil_est_avg', {'v': fmtSoil(phAvg!.value!), 'unit': phAvg.unit})),
              SoilSourceLine(source: phAvg.source, nTests: phAvg.nTests),
            ],
          ]),
        ),
      item(
        context.tr('soil_est_sodic'),
        Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Row(children: [
            ZStatusPill(label: context.tr('soil_risk_${a.sodicLevel}'), tone: _sodicTone(a.sodicLevel)),
            if (a.sodicPct != null) ...[Gap(8.w), Text(context.tr('soil_est_pct_fields', {'pct': fmtSoil(a.sodicPct!)}), style: ZType.caption)],
          ]),
          if (a.sodicLevel == 'unknown') line(a.sodicText ?? context.tr('soil_get_test')),
          SoilSourceLine(source: a.sodicSource),
        ]),
      ),
      if (a.salinity?.value != null)
        item(
          context.tr('soil_est_salt'),
          Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            line([
              '${fmtSoil(a.salinity!.value!)} ${a.salinity!.unit}',
              if (a.salinity!.classText != null) a.salinity!.classText!,
            ].join(' · ')),
            SoilSourceLine(source: a.salinity!.source, nTests: a.salinity!.nTests),
          ]),
        ),
      for (final n in a.nutrients)
        item(
          context.tr('soil_est_nut_${n.key}'),
          Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            if (n.pctLow != null) ...[
              line(context.tr('soil_est_low_share', {'pct': fmtSoil(n.pctLow!)})),
              SoilSourceLine(source: n.source),
            ],
            if (n.average?.value != null) ...[
              line([
                context.tr('soil_est_avg', {'v': fmtSoil(n.average!.value!), 'unit': n.average!.unit}),
                if (n.average!.classText != null) n.average!.classText!,
              ].join(' · ')),
              SoilSourceLine(source: n.average!.source, nTests: n.average!.nTests),
            ],
          ]),
        ),
      if (a.microText != null) item(context.tr('soil_est_micro'), line(a.microText!)),
      if (a.rainfallMm != null)
        item(
          context.tr('soil_est_rain'),
          Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            line(context.tr('soil_est_rain_mm', {'mm': fmtSoil(a.rainfallMm!)})),
            if (a.rainfallSource != null) SoilSourceLine(source: SoilSource(id: a.rainfallSource)),
          ]),
        ),
    ];

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        // Always shown (UI rule): an estimate is not the farmer's own field.
        ZBanner(tone: ZTone.warn, icon: ZIcons.info, message: a.disclaimer ?? context.tr('soil_disclaimer')),
        Gap(10.h),
        ZPanel(
          padding: EdgeInsets.symmetric(horizontal: 14.w, vertical: 8.h),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              if (a.district != null)
                Padding(
                  padding: EdgeInsets.only(top: 4.h),
                  child: Text(
                    [a.district!, if (a.tehsil != null && a.tehsil != a.district) a.tehsil!].join(' · '),
                    style: ZType.h3,
                  ),
                ),
              if (a.parentText != null) Text(a.parentText!, style: ZType.caption),
              if (a.basisNote != null) Text(context.tr('soil_est_punjab_wide', {'n': a.basisNote!}), style: ZType.caption),
              for (var i = 0; i < rows.length; i++) ...[if (i > 0) const Divider(height: 1), rows[i]],
            ],
          ),
        ),
      ],
    );
  }
}

class _HistorySection extends ConsumerWidget {
  final FarmPlot plot;
  const _HistorySection({required this.plot});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final h = ref.watch(soilHistoryProvider(plot.id));
    return h.when(
      skipLoadingOnRefresh: true,
      loading: () => const ZSkeletonList(count: 2, withImage: false),
      error: (e, _) => ZErrorState(message: describeError(e).message, onRetry: () => ref.invalidate(soilHistoryProvider(plot.id))),
      data: (items) => items.isEmpty
          ? ZPanel(
              padding: EdgeInsets.all(14.w),
              child: Text(context.tr('soil_history_empty'), style: ZType.bodySm),
            )
          : Column(
              children: [
                for (final s in items) ...[
                  _HistoryRow(item: s),
                  Gap(8.h),
                ],
              ],
            ),
    );
  }
}

class _HistoryRow extends StatelessWidget {
  final SoilAnalysisSummary item;
  const _HistoryRow({required this.item});

  @override
  Widget build(BuildContext context) {
    String fig(String key, String labelKey) {
      final v = item.summary[key]?.value;
      return v == null ? '' : '${context.tr(labelKey)} ${fmtSoil(v)}';
    }

    final figs = [fig('ph', 'soil_f_ph'), fig('om_pct', 'soil_short_om'), fig('p_mgkg', 'soil_short_p'), fig('k_mgkg', 'soil_short_k')]
        .where((s) => s.isNotEmpty)
        .join(' · ');
    return ZPanel(
      onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => SoilResultScreen.saved(analysisId: item.id))),
      padding: EdgeInsets.all(14.w),
      child: Row(
        children: [
          ZIconDisc(icon: item.inputType == 'scan' ? ZIcons.camera : ZIcons.edit, color: ZaraiColors.soil, size: 40),
          Gap(12.w),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  [
                    soilDate(context, item.sampleDate ?? item.createdAt),
                    if (item.crop != null) soilCropLabel(context, item.crop!),
                  ].join(' · '),
                  style: ZType.label,
                ),
                if (figs.isNotEmpty) Text(figs, style: ZType.caption, textDirection: TextDirection.ltr),
              ],
            ),
          ),
          ZStatusPill(label: overallLabel(context, item.overall, item.overallText), tone: overallTone(item.overall)),
        ],
      ),
    );
  }
}

class _LabsSection extends ConsumerWidget {
  final FarmPlot plot;
  const _LabsSection({required this.plot});

  Future<void> _call(BuildContext context, String phone) async {
    final ok = await launchUrl(Uri(scheme: 'tel', path: phone)).catchError((_) => false);
    if (ok) return;
    await Clipboard.setData(ClipboardData(text: phone));
    if (context.mounted) showZSnack(context, context.tr('number_copied', {'phone': phone}));
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    if (!plot.hasLocation) return _NeedsLocation(plot: plot);
    final labs = ref.watch(soilLabsProvider(plot.id));
    return labs.when(
      skipLoadingOnRefresh: true,
      loading: () => const ZSkeletonList(count: 2, withImage: false),
      error: (e, _) => ZErrorState(message: describeError(e).message, onRetry: () => ref.invalidate(soilLabsProvider(plot.id))),
      data: (items) => items.isEmpty
          ? ZPanel(padding: EdgeInsets.all(14.w), child: Text(context.tr('soil_labs_empty'), style: ZType.bodySm))
          : ZPanel(
              padding: EdgeInsets.symmetric(horizontal: 14.w, vertical: 4.h),
              child: Column(
                children: [
                  for (var i = 0; i < items.length; i++) ...[
                    if (i > 0) const Divider(height: 1),
                    Padding(
                      padding: EdgeInsets.symmetric(vertical: 10.h),
                      child: Row(
                        children: [
                          Icon(ZIcons.lab, color: ZaraiColors.soil, size: 22.sp),
                          Gap(12.w),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(items[i].name, style: ZType.label),
                                Text(
                                  [
                                    context.tr('soil_lab_${items[i].kind}'),
                                    if (items[i].district != null) items[i].district!,
                                    if (items[i].distanceKm != null) context.tr('km_n', {'n': fmtSoil(items[i].distanceKm!)}),
                                  ].join(' · '),
                                  style: ZType.caption,
                                ),
                                if (items[i].address != null) Text(items[i].address!, style: ZType.caption),
                              ],
                            ),
                          ),
                          if (items[i].phone != null)
                            IconButton(
                              tooltip: context.tr('call'),
                              onPressed: () => _call(context, items[i].phone!),
                              icon: Icon(ZIcons.call, color: ZaraiColors.nehar, size: 22.sp),
                            ),
                        ],
                      ),
                    ),
                  ],
                ],
              ),
            ),
    );
  }
}
