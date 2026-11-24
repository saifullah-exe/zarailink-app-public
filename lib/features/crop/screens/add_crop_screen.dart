import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';

import '../../../core/constants/crops.dart';
import '../../../core/errors/app_error.dart';
import '../../../core/l10n/app_strings.dart';
import '../../../core/models/farm_plot.dart';
import '../../../shared/widgets/widgets.dart';
import '../engine/crop_engine.dart';
import '../models/crop_calendar.dart';
import '../models/crop_models.dart';
import '../providers/crop_providers.dart';
import '../widgets/crop_widgets.dart';
import 'crop_dashboard_screen.dart';

/// Add a crop to the lifecycle calendar: crop, sowing (or transplanting)
/// date, optional variety, area and plot. The date is checked against the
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

  Future<void> _save() async {
    final crop = _crop;
    if (crop == null) {
      showZSnack(context, context.tr('m3_pick_crop'), tone: ZTone.bad);
      return;
    }
    setState(() => _saving = true);
    try {
      final saved = await ref
          .read(cropsProvider.notifier)
          .add(
            cropType: crop,
            sowingDate: _date,
            variety: _variety.text,
            plot: _plot,
            areaAcres: double.tryParse(_area.text.trim()),
          );
      if (!mounted) return;
      showZSnack(context, context.tr('m3_crop_added'));
      Navigator.pushReplacement(context, MaterialPageRoute(builder: (_) => CropDashboardScreen(cropId: saved.id)));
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
              ZField(label: context.tr('m3_variety'), hint: context.tr('m3_variety_hint'), controller: _variety),
              Gap(12.h),
              ZField(
                label: context.tr('m3_area_acres'),
                controller: _area,
                keyboardType: const TextInputType.numberWithOptions(decimal: true),
                inputFormatters: [FilteringTextInputFormatter.allow(RegExp(r'[0-9.]'))],
              ),
              if (plots.isNotEmpty) ...[
                Gap(12.h),
                ZDropdown<FarmPlot>(
                  label: context.tr('m3_plot'),
                  value: _plot,
                  items: plots,
                  itemLabel: (p) => p.plotName,
                  hint: context.tr('m3_plot_none'),
                  onChanged: (p) => setState(() => _plot = p),
                ),
              ],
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
