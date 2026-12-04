import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';

import '../../../core/errors/app_error.dart';
import '../../../core/l10n/app_strings.dart';
import '../../../shared/widgets/widgets.dart';
import '../../farm/providers/plots_provider.dart';
import '../models/soil_models.dart';
import '../providers/soil_providers.dart';
import '../widgets/soil_widgets.dart';
import 'soil_entry_screen.dart';

/// What the soil needs: each value with its colour (FR2.3), what to fill in
/// (FR2.4), warnings, and the soil and fertiliser advice. Either a preview
/// (not saved yet, `POST /soil/advice`) or a saved analysis (FR2.7).
class SoilResultScreen extends ConsumerStatefulWidget {
  final SoilDraft? draft;
  final AnalysisResult? result;
  final String? analysisId;

  const SoilResultScreen.preview({super.key, required SoilDraft this.draft, required AnalysisResult this.result})
      : analysisId = null;

  const SoilResultScreen.saved({super.key, required String this.analysisId})
      : draft = null,
        result = null;

  @override
  ConsumerState<SoilResultScreen> createState() => _SoilResultScreenState();
}

class _SoilResultScreenState extends ConsumerState<SoilResultScreen> {
  bool _busy = false;

  Future<void> _save() async {
    final d = widget.draft!;
    setState(() => _busy = true);
    try {
      await ref.read(soilApiProvider).save(
            values: d.values,
            crop: d.crop,
            plotId: d.plot.id,
            inputType: d.inputType,
            sampleDate: d.sampleDate,
            labName: d.labName,
            lang: ref.read(soilLangProvider),
          );
      ref.invalidate(soilHistoryProvider(d.plot.id));
      refreshPlots(ref.invalidate);
      if (!mounted) return;
      showZSnack(context, context.tr('soil_saved'), tone: ZTone.good);
      Navigator.popUntil(context, (r) => r.isFirst);
    } catch (e) {
      if (!mounted) return;
      setState(() => _busy = false);
      showZErrorDialog(context, e, onRetry: _save);
    }
  }

  Future<void> _delete(SoilAnalysis a) async {
    final ok = await showZConfirm(
      context,
      title: context.tr('soil_delete_q'),
      confirmLabel: context.tr('delete'),
      destructive: true,
    );
    if (!ok || !mounted) return;
    try {
      await ref.read(soilApiProvider).delete(a.id);
      if (a.farmPlotId != null) ref.invalidate(soilHistoryProvider(a.farmPlotId!));
      refreshPlots(ref.invalidate);
      if (mounted) Navigator.pop(context);
    } catch (e) {
      if (mounted) showZErrorDialog(context, e);
    }
  }

  @override
  Widget build(BuildContext context) {
    final id = widget.analysisId;
    if (id == null) {
      return ZScaffold(
        title: context.tr('soil_result_title'),
        body: _ResultBody(result: widget.result!, preview: true, onEdit: () => Navigator.pop(context)),
        bottomBar: ZBottomBar(
          children: [
            ZButton.secondary(label: context.tr('soil_edit_values'), icon: ZIcons.edit, onPressed: _busy ? null : () => Navigator.pop(context)),
            ZButton(label: context.tr('save'), icon: ZIcons.check, loading: _busy, onPressed: _save),
          ],
        ),
      );
    }
    final async = ref.watch(soilAnalysisProvider(id));
    final a = async.valueOrNull;
    return ZScaffold(
      title: context.tr('soil_result_title'),
      actions: [
        if (a != null)
          IconButton(tooltip: context.tr('delete'), onPressed: () => _delete(a), icon: const Icon(ZIcons.delete)),
      ],
      body: async.when(
        skipLoadingOnRefresh: true,
        loading: () => const Center(child: ZLoader()),
        error: (e, _) => Center(
          child: ZErrorState(message: describeError(e).message, onRetry: () => ref.invalidate(soilAnalysisProvider(id))),
        ),
        data: (a) => _ResultBody(result: a.result, analysis: a),
      ),
    );
  }
}

class _ResultBody extends StatelessWidget {
  final AnalysisResult result;
  final SoilAnalysis? analysis;
  final bool preview;
  final VoidCallback? onEdit;
  const _ResultBody({required this.result, this.analysis, this.preview = false, this.onEdit});

  @override
  Widget build(BuildContext context) {
    final r = result;
    final a = analysis;
    final soilAdvice = r.advice.where((x) => x.layer == 'soil').toList();
    final cropAdvice = r.advice.where((x) => x.layer != 'soil').toList();
    return ZScrollBody(
      children: [
        ZPanel(
          padding: EdgeInsets.all(14.w),
          child: Row(
            children: [
              ZIconDisc(icon: ZIcons.soil, color: ZaraiColors.soil),
              Gap(12.w),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(context.tr('soil_fertility'), style: ZType.caption),
                    Text(overallLabel(context, r.overall, r.overallText), style: ZType.h2),
                    if (a != null)
                      Text(
                        [
                          if (a.plotName != null) a.plotName!,
                          soilDate(context, a.sampleDate ?? a.createdAt),
                          if (a.crop != null) soilCropLabel(context, a.crop!),
                          if (a.labName != null) a.labName!,
                        ].join(' · '),
                        style: ZType.caption,
                      ),
                  ],
                ),
              ),
              ZStatusPill(label: overallLabel(context, r.overall, r.overallText), tone: overallTone(r.overall)),
            ],
          ),
        ),
        if (preview) ...[
          Gap(8.h),
          ZBanner(tone: ZTone.info, icon: ZIcons.info, message: context.tr('soil_preview_note')),
        ],
        // FR2.4: crop, variety, rainfall… or values to confirm.
        if (r.needsInputText.isNotEmpty) ...[
          Gap(12.h),
          ZBanner(
            tone: ZTone.info,
            icon: ZIcons.edit,
            message: r.needsInputText.map((l) => '• $l').join('\n'),
            action: preview && onEdit != null ? TextButton(onPressed: onEdit, child: Text(context.tr('soil_edit_values'))) : null,
          ),
        ],
        if (r.warningsText.isNotEmpty) ...[Gap(12.h), SoilNotes(lines: r.warningsText)],
        Gap(20.h),
        ZSectionHeader(title: context.tr('soil_your_values')),
        ZPanel(
          padding: EdgeInsets.symmetric(horizontal: 14.w, vertical: 4.h),
          child: r.results.isEmpty
              ? Padding(padding: EdgeInsets.all(10.w), child: Text(context.tr('soil_no_results'), style: ZType.bodySm))
              : Column(
                  children: [
                    for (var i = 0; i < r.results.length; i++) ...[
                      if (i > 0) const Divider(height: 1),
                      SoilResultTile(row: r.results[i]),
                    ],
                  ],
                ),
        ),
        Gap(8.h),
        Wrap(
          spacing: 10.w,
          children: [
            for (final (tone, key) in const [
              (ZTone.good, 'soil_legend_ok'),
              (ZTone.warn, 'soil_legend_mid'),
              (ZTone.bad, 'soil_legend_bad'),
            ])
              Row(mainAxisSize: MainAxisSize.min, children: [
                Container(width: 10.w, height: 10.w, decoration: BoxDecoration(color: tone.ink, shape: BoxShape.circle)),
                Gap(4.w),
                Text(context.tr(key), style: ZType.caption),
              ]),
          ],
        ),
        if (soilAdvice.isNotEmpty) ...[
          Gap(20.h),
          ZSectionHeader(title: context.tr('soil_advice_soil')),
          for (final x in soilAdvice) ...[_AdviceCard(advice: x), Gap(8.h)],
        ],
        if (cropAdvice.isNotEmpty) ...[
          Gap(20.h),
          ZSectionHeader(title: context.tr('soil_advice_crop')),
          for (final x in cropAdvice) ...[_AdviceCard(advice: x), Gap(8.h)],
        ],
      ],
    );
  }
}

class _AdviceCard extends StatelessWidget {
  final SoilAdvice advice;
  const _AdviceCard({required this.advice});

  @override
  Widget build(BuildContext context) {
    return ZPanel(
      padding: EdgeInsets.all(14.w),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(advice.text, style: ZType.body),
          for (final p in advice.products) ...[
            Gap(8.h),
            Container(
              padding: EdgeInsets.symmetric(horizontal: 10.w, vertical: 8.h),
              decoration: BoxDecoration(color: ZaraiColors.chuna, borderRadius: BorderRadius.circular(ZaraiRadius.small)),
              child: Row(
                children: [
                  Icon(ZIcons.package, size: 18.sp, color: ZaraiColors.soil),
                  Gap(8.w),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(p.name, style: ZType.label),
                        if (p.timing != null) Text(p.timing!, style: ZType.caption),
                      ],
                    ),
                  ),
                  if (p.bagsPerAcre != null)
                    Text(context.tr('soil_bags_acre', {'n': fmtSoil(p.bagsPerAcre!)}), style: ZType.label)
                  else if (p.kgPerAcre != null)
                    Text(context.tr('soil_kg_acre', {'n': fmtSoil(p.kgPerAcre!)}), style: ZType.label),
                ],
              ),
            ),
          ],
        ],
      ),
    );
  }
}
