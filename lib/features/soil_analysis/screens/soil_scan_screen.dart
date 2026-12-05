import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:image_picker/image_picker.dart';

import '../../../core/l10n/app_strings.dart';
import '../../../core/models/farm_plot.dart';
import '../../../shared/widgets/widgets.dart';
import '../providers/soil_providers.dart';
import 'soil_entry_screen.dart';

/// FR2.1–2.2: photograph a lab report. ML Kit reads it on the phone (the
/// picture is never uploaded), the server picks the soil values out of the
/// lines, and the farmer confirms them on the next screen. After 3
/// unreadable scans the app switches to typing the values in.
class SoilScanScreen extends ConsumerStatefulWidget {
  final FarmPlot plot;
  const SoilScanScreen({super.key, required this.plot});

  @override
  ConsumerState<SoilScanScreen> createState() => _SoilScanScreenState();
}

class _SoilScanScreenState extends ConsumerState<SoilScanScreen> {
  final _picker = ImagePicker();
  File? _image;
  bool _busy = false;
  String? _problem; // app_strings key of the last unreadable scan

  Future<void> _scan(ImageSource source) async {
    final picked = await _picker.pickImage(source: source, imageQuality: 95, maxWidth: 2400, maxHeight: 2400);
    if (picked == null || !mounted) return;
    setState(() {
      _image = File(picked.path);
      _busy = true;
      _problem = null;
    });
    try {
      final page = await ref.read(soilReaderProvider).read(_image!);
      if (!mounted) return;
      if (page.isEmpty) return _unreadable('soil_scan_no_text');
      final report = await ref.read(soilApiProvider).parseReport(page, lang: ref.read(soilLangProvider));
      if (!mounted) return;
      if (!report.isSoilReport) return _unreadable('soil_scan_not_report');
      if (scanUnreadable(report)) return _unreadable('soil_scan_no_values');
      ref.read(unreadableScansProvider.notifier).state = 0;
      setState(() => _busy = false);
      Navigator.pushReplacement(
        context,
        MaterialPageRoute(
          builder: (_) => SoilEntryScreen(
            plot: widget.plot,
            prefill: ScanPrefill.fromReport(report),
            notes: report.warningsText,
          ),
        ),
      );
    } catch (e) {
      if (!mounted) return;
      setState(() => _busy = false);
      showZErrorDialog(context, e, onRetry: () => _scan(source));
    }
  }

  Future<void> _unreadable(String key) async {
    final n = ref.read(unreadableScansProvider) + 1;
    ref.read(unreadableScansProvider.notifier).state = n;
    setState(() {
      _busy = false;
      _problem = key;
    });
    if (n < kMaxUnreadableScans) return;
    await showZAlert(
      context,
      title: context.tr('soil_scan_switch_t'),
      message: context.tr('soil_scan_switch'),
      tone: ZTone.info,
    );
    if (mounted) _typeInstead();
  }

  void _typeInstead() => Navigator.pushReplacement(
        context,
        MaterialPageRoute(builder: (_) => SoilEntryScreen(plot: widget.plot)),
      );

  @override
  Widget build(BuildContext context) {
    final tries = ref.watch(unreadableScansProvider);
    return ZScaffold(
      title: context.tr('soil_scan_report'),
      body: ZScrollBody(
        children: [
          ZBanner(tone: ZTone.info, icon: ZIcons.lock, message: context.tr('soil_scan_private')),
          Gap(12.h),
          ZPanel(
            padding: EdgeInsets.all(14.w),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(context.tr('soil_scan_tips_t'), style: ZType.h3),
                Gap(6.h),
                for (final k in const ['soil_scan_tip1', 'soil_scan_tip2', 'soil_scan_tip3', 'soil_scan_tip4'])
                  Padding(
                    padding: EdgeInsets.symmetric(vertical: 3.h),
                    child: Text('• ${context.tr(k)}', style: ZType.bodySm),
                  ),
              ],
            ),
          ),
          if (_image != null) ...[
            Gap(12.h),
            ClipRRect(
              borderRadius: BorderRadius.circular(ZaraiRadius.card),
              child: Image.file(_image!, height: 220.h, fit: BoxFit.cover),
            ),
          ],
          if (_busy) ...[
            Gap(16.h),
            ZLoader(size: 56, label: context.tr('soil_scan_reading')),
          ],
          if (_problem != null && !_busy) ...[
            Gap(12.h),
            ZBanner(
              tone: ZTone.warn,
              icon: ZIcons.warning,
              message: '${context.tr(_problem!)}\n${context.tr('soil_scan_tries', {'n': '$tries', 'max': '$kMaxUnreadableScans'})}',
            ),
          ],
          Gap(20.h),
          TextButton.icon(
            onPressed: _busy ? null : _typeInstead,
            icon: Icon(ZIcons.edit, size: 18.sp),
            label: Text(context.tr('soil_type_instead')),
          ),
        ],
      ),
      bottomBar: ZBottomBar(
        children: [
          ZButton.secondary(
            label: context.tr('gallery'),
            icon: ZIcons.gallery,
            onPressed: _busy ? null : () => _scan(ImageSource.gallery),
          ),
          ZButton(
            label: context.tr('camera'),
            icon: ZIcons.camera,
            loading: _busy,
            onPressed: () => _scan(ImageSource.camera),
          ),
        ],
      ),
    );
  }
}
