import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';

import '../../../core/constants/crops.dart';
import '../../../core/errors/app_error.dart';
import '../../../core/l10n/app_strings.dart';
import '../../../shared/widgets/widgets.dart';
import '../engine/crop_engine.dart';
import '../providers/crop_providers.dart';
import '../widgets/crop_widgets.dart';
import 'add_crop_screen.dart';
import 'crop_plan_screen.dart' show CropGuideView;

/// SDS FR3.1: best planting dates for a crop in the farmer's province,
/// checked against the 3-day forecast, with the expected harvest window.
class PlantingAdvisorScreen extends ConsumerStatefulWidget {
  final String? initialCrop;
  const PlantingAdvisorScreen({super.key, this.initialCrop});

  @override
  ConsumerState<PlantingAdvisorScreen> createState() => _PlantingAdvisorScreenState();
}

class _PlantingAdvisorScreenState extends ConsumerState<PlantingAdvisorScreen> {
  String? _crop;
  String? _province;

  @override
  void initState() {
    super.initState();
    _crop = widget.initialCrop;
  }

  @override
  Widget build(BuildContext context) {
    final cal = ref.watch(cropCalendarProvider);
    final area = ref.watch(farmerAreaProvider).valueOrNull;
    final wx = ref.watch(weatherOutlookProvider).valueOrNull;
    final lang = langOf(context);
    final province = _province ?? area?.province ?? 'Punjab';

    return ZScaffold(
      title: context.tr('m3_plan_title'),
      body: cal.when(
        loading: () => const Center(child: ZLoader(size: 56)),
        error: (e, _) => ZErrorState(message: describeError(e).message),
        data: (cal) {
          final crop = _crop ?? cal.appCrops.first;
          final spec = cal.specFor(crop)!;
          final advice = plantingAdvice(spec, province, DateTime.now(), weather: wx);
          final (ZTone tone, String head) = switch (advice.status) {
            'now' => (ZTone.good, context.tr('m3_sow_now')),
            'late' => (ZTone.warn, context.tr('m3_sow_late')),
            'soon' => (ZTone.info, context.tr('m3_sow_soon', {'n': '${advice.daysToStart}'})),
            _ => (ZTone.neutral, context.tr('m3_sow_wait', {'date': fmtDate(context, advice.start, year: true)})),
          };
          final canAddNow = advice.status == 'now' || advice.status == 'late';
          return ZScrollBody(
            padding: EdgeInsets.only(top: 8.h, bottom: 32.h),
            children: [
              Text(context.tr('m3_plan_sub'), style: ZType.bodySm.copyWith(color: ZaraiColors.matti)),
              Gap(14.h),
              Wrap(
                spacing: 8.w,
                runSpacing: 8.h,
                children: [
                  for (final name in cal.appCrops)
                    ChoiceChip(
                      selected: crop == name,
                      showCheckmark: false,
                      avatar: cropInfo(name).glyph(20.sp),
                      label: Text(context.trValue(name)),
                      onSelected: (_) => setState(() => _crop = name),
                    ),
                ],
              ),
              Gap(14.h),
              Text(context.tr('m3_province'), style: ZType.label),
              Gap(6.h),
              ZChoiceChips<String>(
                options: const ['Punjab', 'Sindh', 'KPK'],
                selected: spec.sowing.containsKey(province) ? province : 'Punjab',
                labelOf: (p) => context.trValue(p),
                onSelected: (p) => setState(() => _province = p),
              ),
              Gap(18.h),
              ZPanel(
                padding: EdgeInsets.all(16.w),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    ZBanner(tone: tone, icon: tone == ZTone.good ? ZIcons.ok : ZIcons.calendar, message: head),
                    Gap(14.h),
                    ZInfoRow(
                      icon: ZIcons.calendar,
                      label: '${day0Label(context, spec)} (${context.tr('m3_season_${advice.window.season}')})',
                      value: '${fmtDate(context, advice.start)} – ${fmtDate(context, advice.end)}',
                    ),
                    ZInfoRow(
                      icon: ZIcons.star,
                      label: context.tr('m3_best_until'),
                      value: fmtDate(context, advice.bestEnd, year: true),
                      valueColor: ZaraiColors.nehar,
                    ),
                    ZInfoRow(
                      icon: ZIcons.grain,
                      label: context.tr('m3_expected_harvest'),
                      value:
                          '${fmtDate(context, advice.harvestFrom)} – ${fmtDate(context, advice.harvestTo, year: true)}',
                    ),
                    if (advice.weatherHold != null) ...[
                      Gap(10.h),
                      ZBanner(
                        tone: ZTone.warn,
                        icon: advice.weatherHold == 'rain' ? ZIcons.cloudRain : ZIcons.temperature,
                        message: context.tr('m3_hold_${advice.weatherHold}'),
                      ),
                    ],
                    if (advice.status == 'late' && spec.lateNote != null) ...[
                      Gap(10.h),
                      Text(spec.lateNote!.of(lang), style: ZType.bodySm),
                    ],
                    if (wx == null) ...[Gap(10.h), Text(context.tr('m3_plan_no_weather'), style: ZType.caption)],
                  ],
                ),
              ),
              Gap(10.h),
              Text(context.tr('m3_plan_source'), style: ZType.caption),
              Gap(18.h),
              ZButton(
                label: canAddNow ? context.tr('m3_add_sow_today') : context.tr('m3_add_planned'),
                icon: ZIcons.add,
                onPressed: () => Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (_) =>
                        AddCropScreen(initialCrop: crop, initialDate: canAddNow ? DateTime.now() : advice.start),
                  ),
                ),
              ),
              Gap(24.h),
              ZSectionHeader(title: context.tr('m3_sp_guide_for', {'crop': spec.name.of(lang)})),
              CropGuideView(spec: spec, province: province, rules: cal.irrigation),
            ],
          );
        },
      ),
    );
  }
}
