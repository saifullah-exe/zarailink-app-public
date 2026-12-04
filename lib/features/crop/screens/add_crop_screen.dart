import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';

import '../../../core/constants/crops.dart';
import '../../../core/errors/app_error.dart';
import '../../../core/l10n/app_strings.dart';
import '../../../core/models/farm_plot.dart';
import '../../../shared/widgets/widgets.dart';
import '../../farm/providers/plots_provider.dart';
import '../../farm/widgets/plot_sheet.dart';
import '../data/crop_repository.dart' show PlotHasActiveCrop;
import '../engine/crop_engine.dart';
import '../models/crop_calendar.dart';
import '../models/crop_models.dart';
import '../providers/crop_providers.dart';
import '../widgets/crop_widgets.dart';
import 'crop_dashboard_screen.dart';

/// Add a crop to the lifecycle calendar: crop, sowing (or transplanting)
/// date, plot (required: one sown crop per plot, api reference §19.3),
/// optional variety and area. The date is checked against the
/// recommended window for the farmer's province as it is picked.
class AddCropScreen extends ConsumerStatefulWidget {
  final String? initialCrop;
  final DateTime? initialDate;
  const AddCropScreen({super.key, this.initialCrop, this.initialDate});

  @override
  ConsumerState<AddCropScreen> createState() => _AddCropScreenState();
}

class _AddCropScreenState extends ConsumerState<AddCropScreen> {
  String? _crop;
  late DateTime _date;
  FarmPlot? _plot;
  final _variety = TextEditingController();
  final _area = TextEditingController();
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    _crop = widget.initialCrop;
    _date = day(widget.initialDate ?? DateTime.now());
  }

  @override
  void dispose() {
    _variety.dispose();
    _area.dispose();
    super.dispose();
  }

  Future<void> _pickDate(CropSpec? spec) async {
    final now = DateTime.now();
    final picked = await showDatePicker(
      context: context,
      initialDate: _date,
      firstDate: now.subtract(Duration(days: (spec?.durationMax ?? 365) + 30)),
      lastDate: now.add(const Duration(days: 180)),
      helpText: day0Label(context, spec),
    );
    if (picked != null) setState(() => _date = day(picked));
  }

  /// The active crop already on [plot], if any (phone copy first, then
  /// what the server says about the plot).
  Crop? _cropOn(FarmPlot plot) {
    final crops = ref.read(cropsProvider).valueOrNull ?? const <Crop>[];
    final serverId = plot.activeCrop?.cropId;
    return crops.where((c) => c.isActive && (c.farmPlotId == plot.id || c.id == serverId)).firstOrNull;
  }

  /// One sown crop per plot: offer to mark the old one harvested. Returns
  /// true when the plot is free now.
  Future<bool> _freePlot(FarmPlot plot) async {
    final old = _cropOn(plot);
    final name = old != null
        ? context.trValue(old.cropType)
        : (plot.activeCrop == null ? '' : context.trValue(_cap(plot.activeCrop!.cropType)));
    if (old == null) {
      await showZAlert(
        context,
        title: context.tr('m3_plot_busy_t'),
        message: context.tr('m3_plot_busy_other', {'plot': plot.plotName, 'crop': name}),
        tone: ZTone.warn,
      );
      return false;
    }
    final ok = await showZConfirm(
      context,
      title: context.tr('m3_plot_busy_t'),
      message: context.tr('m3_plot_busy', {'plot': plot.plotName, 'crop': name}),
      confirmLabel: context.tr('m3_mark_old_harvested'),
    );
    if (!ok || !mounted) return false;
    try {
      await ref.read(cropsProvider.notifier).markHarvested(old, DateTime.now());
      refreshPlots(ref.invalidate);
      return true;
    } catch (e) {
      if (mounted) showZErrorDialog(context, e);
      return false;
    }
  }

  /// Something is still sown on [plot]. The server's `active_crop` can be
  /// a moment old: a crop the phone has just marked harvested does not count.
  bool _isBusy(FarmPlot plot) {
    if (_cropOn(plot) != null) return true;
    final server = plot.activeCrop;
    if (server == null) return false;
    final crops = ref.read(cropsProvider).valueOrNull ?? const <Crop>[];
    return !crops.any((c) => c.id == server.cropId && !c.isActive);
  }

  static String _cap(String s) => s.isEmpty ? s : s[0].toUpperCase() + s.substring(1);

  Future<void> _addPlot() async {
    final p = await showPlotSheet(context);
    if (p != null && mounted) setState(() => _plot = p);
  }

  Future<void> _save() async {
    final crop = _crop;
    if (crop == null) {
      showZSnack(context, context.tr('m3_pick_crop'), tone: ZTone.bad);
      return;
    }
    final plot = _plot;
    if (plot == null) {
      showZSnack(context, context.tr('m3_pick_plot'), tone: ZTone.bad);
      return;
    }
    if (_isBusy(plot) && !await _freePlot(plot)) return;
    if (!mounted) return;
    setState(() => _saving = true);
    try {
      final saved = await ref
          .read(cropsProvider.notifier)
          .add(
            cropType: crop,
            sowingDate: _date,
            variety: _variety.text,
            plot: plot,
            areaAcres: double.tryParse(_area.text.trim()),
          );
      refreshPlots(ref.invalidate);
      if (!mounted) return;
      showZSnack(context, context.tr('m3_crop_added'));
      Navigator.pushReplacement(context, MaterialPageRoute(builder: (_) => CropDashboardScreen(cropId: saved.id)));
    } on PlotHasActiveCrop {
      // The server knows of an active crop the phone did not: reload and ask.
      refreshPlots(ref.invalidate);
      ref.read(cropsProvider.notifier).refresh().ignore();
      if (mounted) {
        setState(() => _saving = false);
        await _freePlot(plot);
      }
    } catch (e) {
      if (mounted) showZErrorDialog(context, e);
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final cal = ref.watch(cropCalendarProvider);
    final area = ref.watch(farmerAreaProvider).valueOrNull;
    final plots = ref.watch(farmPlotsProvider).valueOrNull ?? const <FarmPlot>[];
    ref.watch(cropsProvider); // the busy-plot note follows harvests
    // Keep the chosen plot's latest copy (active crop) after a reload.
    final i = _plot == null ? -1 : plots.indexOf(_plot!);
    if (i >= 0) _plot = plots[i];
    if (_plot == null && plots.length == 1) _plot = plots.first;
    final lang = langOf(context);

    return ZScaffold(
      title: context.tr('m3_add_crop'),
      bottomBar: ZBottomBar(
        children: [ZButton(label: context.tr('m3_save_crop'), icon: ZIcons.check, loading: _saving, onPressed: _save)],
      ),
      body: cal.when(
        loading: () => const Center(child: ZLoader(size: 56)),
        error: (e, _) => ZErrorState(message: describeError(e).message),
        data: (cal) {
          final spec = _crop == null ? null : cal.specFor(_crop!);
          final check = spec == null ? null : checkSowingDate(spec, area?.province, _date);
          return ZScrollBody(
            padding: EdgeInsets.only(top: 8.h, bottom: 24.h),
            children: [
              Text(context.tr('m3_which_crop'), style: ZType.label),
              Gap(8.h),
              Wrap(
                spacing: 8.w,
                runSpacing: 8.h,
                children: [
                  for (final name in cal.appCrops)
                    ChoiceChip(
                      selected: _crop == name,
                      showCheckmark: false,
                      avatar: cropInfo(name).glyph(20.sp),
                      label: Text(context.trValue(name)),
                      onSelected: (_) => setState(() => _crop = name),
                    ),
                ],
              ),
              Gap(20.h),
              Text(day0Label(context, spec), style: ZType.label),
              Gap(6.h),
              ZPanel(
                onTap: () => _pickDate(spec),
                padding: EdgeInsets.symmetric(horizontal: 14.w, vertical: 14.h),
                child: Row(
                  children: [
                    Icon(ZIcons.calendar, color: ZaraiColors.nehar, size: 22.sp),
                    Gap(12.w),
                    Expanded(child: Text(fmtDate(context, _date, year: true), style: ZType.body)),
                    Text(context.tr('m3_change'), style: ZType.label.copyWith(color: ZaraiColors.nehar)),
                  ],
                ),
              ),
              if (check != null) ...[Gap(10.h), _SowingFitNote(check: check, spec: spec!, lang: lang)],
              if (spec != null && _date.isAfter(DateTime.now())) ...[
                Gap(8.h),
                ZBanner(tone: ZTone.info, icon: ZIcons.info, message: context.tr('m3_planned_note')),
              ],
              Gap(16.h),
              if (plots.isEmpty)
                ZBanner(
                  tone: ZTone.warn,
                  icon: ZIcons.field,
                  message: context.tr('m3_plot_needed'),
                  action: TextButton(onPressed: _addPlot, child: Text(context.tr('plot_add'))),
                )
              else ...[
                ZDropdown<FarmPlot>(
                  label: context.tr('m3_plot_required'),
                  value: plots.contains(_plot) ? _plot : null,
                  items: plots,
                  itemLabel: (p) => p.activeCrop == null
                      ? p.plotName
                      : '${p.plotName} (${context.trValue(_cap(p.activeCrop!.cropType))})',
                  hint: context.tr('m3_plot_pick_hint'),
                  onChanged: (p) => setState(() => _plot = p),
                ),
                if (_plot != null && _isBusy(_plot!)) ...[
                  Gap(8.h),
                  ZBanner(
                    tone: ZTone.warn,
                    icon: ZIcons.warning,
                    message: context.tr('m3_plot_busy_note'),
                    action: TextButton(
                      onPressed: () async {
                        if (await _freePlot(_plot!) && mounted) setState(() {});
                      },
                      child: Text(context.tr('m3_mark_old_harvested')),
                    ),
                  ),
                ],
                Align(
                  alignment: AlignmentDirectional.centerStart,
                  child: TextButton.icon(
                    onPressed: _addPlot,
                    icon: Icon(ZIcons.add, size: 18.sp),
                    label: Text(context.tr('plot_add')),
                  ),
                ),
              ],
              Gap(12.h),
              ZField(label: context.tr('m3_variety'), hint: context.tr('m3_variety_hint'), controller: _variety),
              Gap(12.h),
              ZField(
                label: context.tr('m3_area_acres'),
                controller: _area,
                keyboardType: const TextInputType.numberWithOptions(decimal: true),
                inputFormatters: [FilteringTextInputFormatter.allow(RegExp(r'[0-9.]'))],
              ),
            ],
          );
        },
      ),
    );
  }
}

class _SowingFitNote extends StatelessWidget {
  final SowingCheck check;
  final CropSpec spec;
  final String lang;
  const _SowingFitNote({required this.check, required this.spec, required this.lang});

  @override
  Widget build(BuildContext context) {
    final d = check.dates;
    final range = {
      'from': fmtDate(context, d.start),
      'best': fmtDate(context, d.bestEnd),
      'to': fmtDate(context, d.end),
    };
    final (ZTone tone, String key) = switch (check.fit) {
      SowingFit.best => (ZTone.good, 'm3_fit_best'),
      SowingFit.late => (ZTone.warn, 'm3_fit_late'),
      SowingFit.early => (ZTone.warn, 'm3_fit_early'),
      SowingFit.tooLate => (ZTone.bad, 'm3_fit_too_late'),
    };
    final late = check.fit == SowingFit.late || check.fit == SowingFit.tooLate;
    final note = late && spec.lateNote != null ? ' ${spec.lateNote!.of(lang)}' : '';
    return ZBanner(
      tone: tone,
      icon: check.fit == SowingFit.best ? ZIcons.ok : ZIcons.warning,
      message: '${context.tr(key, range)}$note',
    );
  }
}
