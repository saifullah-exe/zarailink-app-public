import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:share_plus/share_plus.dart';

import '../../../core/errors/app_error.dart';
import '../../../core/l10n/app_strings.dart';
import '../../../shared/widgets/widgets.dart';
import '../providers/insights_providers.dart';
import '../services/insights_service.dart';
import 'insight_common.dart';

/// Opens the market report sheet (SDS FR6.4) with [crop] picked.
Future<void> showReportSheet(BuildContext context, {required String crop}) =>
    showZSheet<void>(context, builder: (_) => ReportSheet(crop: crop));

/// Pick crops and a date range, download the CSV report and hand it to the
/// share sheet (save to Files, WhatsApp, email…). The backend builds CSV
/// only; PDF reports are not built yet (api_documentation §14).
class ReportSheet extends ConsumerStatefulWidget {
  final String crop;
  const ReportSheet({super.key, required this.crop});

  /// Days back from today; the API allows at most 366.
  static const ranges = [7, 30, 90, 365];

  @override
  ConsumerState<ReportSheet> createState() => _ReportSheetState();
}

class _ReportSheetState extends ConsumerState<ReportSheet> {
  late final Set<String> _crops = {widget.crop};
  int _days = 30;
  bool _busy = false;

  Future<void> _download() async {
    setState(() => _busy = true);
    final to = DateTime.now();
    try {
      final file = await InsightsService.downloadReport(
        crops: _crops.toList(),
        from: to.subtract(Duration(days: _days)),
        to: to,
      );
      if (!mounted) return;
      final title = context.tr('mi_report_title');
      await SharePlus.instance.share(ShareParams(
        files: [XFile(file.path, mimeType: 'text/csv')],
        subject: title,
        title: title,
      ));
      if (mounted) Navigator.pop(context);
    } catch (e) {
      if (mounted) showZSnack(context, errorMessage(e), tone: ZTone.bad);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final crops = [for (final c in ref.watch(commoditiesProvider).valueOrNull ?? const []) c.cropType];
    final options = crops.isEmpty ? amisCrops : crops;
    return SingleChildScrollView(
      padding: EdgeInsets.fromLTRB(20.w, 0, 20.w, 20.h),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(context.tr('mi_report_title'), style: ZType.h2),
          Gap(4.h),
          Text(context.tr('mi_report_sub'), style: ZType.bodySm.copyWith(color: ZaraiColors.matti)),
          Gap(18.h),
          Text(context.tr('mi_report_crops'), style: ZType.label),
          Gap(8.h),
          Wrap(
            spacing: 6.w,
            runSpacing: 6.h,
            children: [
              for (final c in options)
                FilterChip(
                  avatar: amisCropInfo(c).glyph(16.sp),
                  label: Text(context.trValue(c)),
                  selected: _crops.contains(c),
                  // keep at least one crop picked
                  onSelected: (on) => setState(() => on ? _crops.add(c) : (_crops.length > 1 ? _crops.remove(c) : null)),
                  showCheckmark: false,
                  selectedColor: ZaraiColors.nehar,
                  labelStyle: ZType.caption.copyWith(
                    color: _crops.contains(c) ? Colors.white : ZaraiColors.ink,
                    fontWeight: FontWeight.w600,
                  ),
                  side: BorderSide(color: _crops.contains(c) ? ZaraiColors.nehar : ZaraiColors.rule),
                  shape: const StadiumBorder(),
                ),
            ],
          ),
          Gap(18.h),
          Text(context.tr('mi_report_range'), style: ZType.label),
          Gap(8.h),
          ZChoiceChips<int>(
            options: ReportSheet.ranges,
            selected: _days,
            labelOf: (d) => context.tr('mi_last_days', {'n': '$d'}),
            onSelected: (d) => setState(() => _days = d),
          ),
          Gap(16.h),
          ZBanner(message: context.tr('mi_report_contents'), tone: ZTone.info, icon: ZIcons.document),
          Gap(20.h),
          ZButton(
            label: context.tr(_busy ? 'mi_report_busy' : 'mi_report_download'),
            icon: ZIcons.download,
            loading: _busy,
            onPressed: _busy ? null : _download,
          ),
        ],
      ),
    );
  }
}
