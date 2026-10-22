import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:image_picker/image_picker.dart';

import '../../../core/l10n/app_strings.dart';
import '../../../shared/widgets/widgets.dart';
import '../classifiers/wheat_disease_classifier.dart' show DiseasePrediction;
import '../context/disease_names.dart';
import '../crop_type.dart';
import '../providers/disease_scan_provider.dart';
import '../providers/photo_guide_provider.dart';
import 'photo_guide_screen.dart' show cropPhotoTip;
import '../widgets/weather_context_card.dart';

export '../crop_type.dart';

class DiseaseScanScreen extends ConsumerWidget {
  const DiseaseScanScreen({super.key, this.showAppBar = true, this.autoLoad = true});

  /// false when the screen is a tab inside a page that has its own app bar
  /// (MainPage bottom navigation).
  final bool showAppBar;

  /// Load the crop model as soon as the screen appears. MainPage builds this
  /// tab at start-up and passes false: it loads the model when the tab opens.
  final bool autoLoad;

  @override
  Widget build(BuildContext context, WidgetRef ref) =>
      autoLoad ? _LoadModelOnShow(child: _screen(context, ref)) : _screen(context, ref);

  Widget _screen(BuildContext context, WidgetRef ref) {
    final s = ref.watch(diseaseScanProvider);
    final lang = Localizations.localeOf(context).languageCode;
    ref.listen(diseaseScanProvider.select((s) => s.error), (before, now) {
      if (now != null && now.kind == ScanErrorKind.notLeaf && !identical(before, now)) {
        showZAlert(
          context,
          title: context.tr('ds_not_leaf_title'),
          message: context.tr('ds_not_leaf_body', {'crop': now.crop.label(lang)}),
          retryLabel: context.tr('ds_retake'),
          onRetry: ref.read(diseaseScanProvider.notifier).retake,
        );
      }
    });

    final setup = <Widget>[
      _CropSelector(state: s, lang: lang),
      Gap(14.h),
      _Viewfinder(state: s, lang: lang),
      Gap(12.h),
      _PhotoButtons(busy: s.classifying),
    ];
    final outcome = <Widget>[
      if (s.classifying) _Analyzing(crop: s.crop.label(lang)),
      if (s.error != null) ...[ZBanner(tone: ZTone.bad, message: _errorText(context, s.error!, lang)), Gap(12.h)],
      if (s.result != null && !s.classifying && s.resultCrop != null) ...[
        _ResultPanel(result: s.result!, crop: s.resultCrop!, lang: lang),
        // Weather & spray advice (context only; never changes the result).
        WeatherContextCard(
          key: ObjectKey(s.result),
          crop: s.resultCrop!.name.toLowerCase(),
          prediction: s.result!,
        ),
      ],
    ];

    return Scaffold(
      backgroundColor: ZaraiColors.chuna,
      appBar: showAppBar
          ? ZAppBar(title: context.tr('ds_title', {'emoji': s.crop.emoji, 'crop': s.crop.label(lang)}))
          : null,
      // Phones: one column. Wide screens: set-up on one side, the answer on
      // the other, so the photo and its result are seen together.
      body: LayoutBuilder(
        builder: (context, box) {
          if (ZBreakpoints.of(box.maxWidth) != ZWidth.wide) {
            return ZScrollBody(children: [...setup, Gap(18.h), ...outcome]);
          }
          return ZScrollBody(
            maxWidth: 1100,
            children: [
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: setup)),
                  Gap(20.w),
                  Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: outcome)),
                ],
              ),
            ],
          );
        },
      ),
    );
  }

  String _errorText(BuildContext context, ScanError e, String lang) {
    final crop = e.crop.label(lang);
    return switch (e.kind) {
      // Technical details (e.detail) stay out of the farmer's view.
      ScanErrorKind.pickFailed => context.tr('ds_pick_failed'),
      ScanErrorKind.notReady => context.tr('ds_not_ready_error', {
          'crop': crop,
          'reason': context.tr(e.detail == null ? 'ds_wait_load' : 'ds_init_failed'),
        }),
      ScanErrorKind.classifyFailed => context.tr('ds_classify_failed', {'crop': crop}),
      ScanErrorKind.notLeaf => context.tr('ds_not_leaf', {'crop': crop}),
      ScanErrorKind.gateUnavailable => context.tr('ds_gate_unavailable'),
    };
  }
}

class _CropSelector extends ConsumerWidget {
  final ScanState state;
  final String lang;
  const _CropSelector({required this.state, required this.lang});

  /// "Wheat (گندم)" in English, "گندم (Wheat)" in Urdu.
  String _option(CropType c) => lang == 'ur' ? '${c.urduName} (${c.name})' : '${c.name} (${c.urduName})';

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final scan = ref.read(diseaseScanProvider.notifier);
    Widget row(CropType c, {required bool compact}) {
      // Only the selected crop's model is loaded; others are not an error.
      final failed = state.statusOf(c).load == ModelLoad.failed;
      return Row(
        children: [
          Text(c.emoji, style: TextStyle(fontSize: 22.sp)),
          Gap(12.w),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(_option(c), maxLines: 1, overflow: TextOverflow.ellipsis, style: ZType.label),
                if (!compact)
                  Text(
                    lang == 'ur' ? c.modelDescUr : c.modelDesc,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: ZType.caption.copyWith(color: failed ? ZaraiColors.blight : ZaraiColors.matti),
                  ),
              ],
            ),
          ),
        ],
      );
    }

    return ZPanel(
      padding: EdgeInsets.all(14.w),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(context.tr('ds_select_crop'), style: ZType.h3),
          Text(context.tr('ds_select_crop_sub'), style: ZType.caption),
          Gap(10.h),
          Container(
            padding: EdgeInsets.symmetric(horizontal: 12.w),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(ZaraiRadius.input),
              border: Border.all(color: ZaraiColors.rule),
            ),
            child: DropdownButtonHideUnderline(
              child: DropdownButton<CropType>(
                value: state.crop,
                isExpanded: true,
                itemHeight: null,
                borderRadius: BorderRadius.circular(ZaraiRadius.input),
                dropdownColor: ZaraiColors.surface,
                icon: Icon(ZIcons.chevronDown, color: ZaraiColors.matti, size: 20.sp),
                selectedItemBuilder: (_) => [
                  for (final c in CropType.values)
                    Padding(padding: EdgeInsets.symmetric(vertical: 8.h), child: row(c, compact: true)),
                ],
                items: [
                  for (final c in CropType.values)
                    DropdownMenuItem(
                      value: c,
                      child: Padding(padding: EdgeInsets.symmetric(vertical: 6.h), child: row(c, compact: false)),
                    ),
                ],
                onChanged: state.classifying ? null : (c) => c == null ? null : scan.selectCrop(c),
              ),
            ),
          ),
          Gap(10.h),
          _ModelStatusLine(state: state, lang: lang),
        ],
      ),
    );
  }
}

class _ModelStatusLine extends ConsumerWidget {
  final ScanState state;
  final String lang;
  const _ModelStatusLine({required this.state, required this.lang});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final status = state.current;
    final (Widget lead, String text, Color color) = switch (status.load) {
      ModelLoad.loading => (
          ZDots(size: 4.w, color: ZaraiColors.matti),
          context.tr('ds_loading_models'),
          ZaraiColors.matti,
        ),
      ModelLoad.ready => (
          Icon(ZIcons.ok, size: 16.sp, color: ZaraiColors.healthy),
          context.tr('ds_model_ready', {'crop': state.crop.label(lang)}),
          ZaraiColors.healthy,
        ),
      ModelLoad.failed => (
          Icon(ZIcons.error, size: 16.sp, color: ZaraiColors.blight),
          context.tr('ds_model_not_ready', {'error': context.tr('ds_init_failed')}),
          ZaraiColors.blight,
        ),
    };
    return Row(
      children: [
        lead,
        Gap(8.w),
        Expanded(
          child: Text(
            text,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: ZType.caption.copyWith(color: color, fontWeight: FontWeight.w600),
          ),
        ),
        if (status.load == ModelLoad.failed)
          TextButton(
            onPressed: ref.read(diseaseScanProvider.notifier).retryModel,
            child: Text(context.tr('retry')),
          ),
      ],
    );
  }
}

/// The photo area, framed like a camera viewfinder: four corner brackets on
/// a dark ground. At least 4:3 (200–300 tall); taller only if the text needs it.
class _Viewfinder extends ConsumerWidget {
  final ScanState state;
  final String lang;
  const _Viewfinder({required this.state, required this.lang});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final image = state.image;
    return LayoutBuilder(
      builder: (context, box) {
        final height = (box.maxWidth * 3 / 4).clamp(200.0, 300.0);
        // The frame is at least [height] tall and grows if the hint text
        // needs more room (large system text sizes).
        return ClipRRect(
          borderRadius: BorderRadius.circular(ZaraiRadius.card),
          child: Stack(
            children: [
              const Positioned.fill(child: ColoredBox(color: ZaraiColors.neharDeep)),
              if (image != null) Positioned.fill(child: Image.file(image, fit: BoxFit.cover)),
              const Positioned.fill(child: CustomPaint(painter: _CornerBrackets())),
              ConstrainedBox(
                constraints: BoxConstraints(minHeight: height, minWidth: double.infinity),
                child: image == null
                    ? Padding(
                        padding: EdgeInsets.symmetric(horizontal: 28.w, vertical: 32.h),
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(ZIcons.disease, size: 40.sp, color: ZaraiColors.sarson),
                            Gap(10.h),
                            Text(
                              context.tr('ds_no_image', {'crop': state.crop.label(lang)}),
                              textAlign: TextAlign.center,
                              style: ZType.h3.copyWith(color: ZaraiColors.chuna),
                            ),
                            Gap(4.h),
                            Text(
                              cropPhotoTip(context, state.crop, lang),
                              textAlign: TextAlign.center,
                              style: ZType.bodySm.copyWith(color: ZaraiColors.chuna.withValues(alpha: 0.75)),
                            ),
                          ],
                        ),
                      )
                    : SizedBox(height: height),
              ),
              if (image != null) ...[
                PositionedDirectional(
                  top: 10.h,
                  end: 10.w,
                  child: IconButton.filled(
                    onPressed: ref.read(diseaseScanProvider.notifier).clearPhoto,
                    tooltip: MaterialLocalizations.of(context).closeButtonTooltip,
                    style: IconButton.styleFrom(backgroundColor: Colors.black54),
                    icon: Icon(ZIcons.close, color: Colors.white, size: 18.sp),
                  ),
                ),
                PositionedDirectional(
                  bottom: 12.h,
                  start: 12.w,
                  child: Container(
                    padding: EdgeInsets.symmetric(horizontal: 10.w, vertical: 2.h),
                    decoration: BoxDecoration(color: Colors.black54, borderRadius: BorderRadius.circular(20)),
                    child: Text(
                      '${state.crop.emoji} ${context.tr('ds_target', {'crop': state.crop.label(lang)})}',
                      style: ZType.caption.copyWith(color: Colors.white, fontWeight: FontWeight.w600),
                    ),
                  ),
                ),
              ],
            ],
          ),
        );
      },
    );
  }
}

class _CornerBrackets extends CustomPainter {
  const _CornerBrackets();

  @override
  void paint(Canvas canvas, Size size) {
    final p = Paint()
      ..color = ZaraiColors.sarson
      ..strokeWidth = 3
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round;
    const inset = 18.0, arm = 26.0;
    final r = Rect.fromLTRB(inset, inset, size.width - inset, size.height - inset);
    for (final (corner, dx, dy) in [
      (r.topLeft, 1.0, 1.0),
      (r.topRight, -1.0, 1.0),
      (r.bottomLeft, 1.0, -1.0),
      (r.bottomRight, -1.0, -1.0),
    ]) {
      canvas.drawLine(corner, corner.translate(arm * dx, 0), p);
      canvas.drawLine(corner, corner.translate(0, arm * dy), p);
    }
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

class _PhotoButtons extends ConsumerWidget {
  final bool busy;
  const _PhotoButtons({required this.busy});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final scan = ref.read(diseaseScanProvider.notifier);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            Expanded(
              child: ZButton(
                label: context.tr('camera'),
                icon: ZIcons.camera,
                onPressed: busy ? null : () => scan.pickAndClassify(ImageSource.camera),
              ),
            ),
            Gap(10.w),
            Expanded(
              child: ZButton.secondary(
                label: context.tr('gallery'),
                icon: ZIcons.gallery,
                onPressed: busy ? null : () => scan.pickAndClassify(ImageSource.gallery),
              ),
            ),
          ],
        ),
        Gap(4.h),
        Center(
          child: TextButton.icon(
            onPressed: () => openPhotoGuide(context),
            icon: Icon(ZIcons.photoHelp, size: 18.sp),
            label: Text(context.tr('ps_open')),
          ),
        ),
      ],
    );
  }
}

class _Analyzing extends StatelessWidget {
  final String crop;
  const _Analyzing({required this.crop});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.only(bottom: 12.h),
      child: ZPanel(
        padding: EdgeInsets.all(16.w),
        child: Row(
          children: [
            const ZLoader(size: 48),
            Gap(14.w),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(context.tr('ds_analyzing', {'crop': crop}), style: ZType.label),
                  Text(context.tr('ds_on_device'), style: ZType.caption),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _ResultPanel extends ConsumerWidget {
  final DiseasePrediction result;
  final CropType crop;
  final String lang;
  const _ResultPanel({required this.result, required this.crop, required this.lang});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final rules = ref.watch(diseaseRulesProvider).valueOrNull;
    String name(String label) => diseaseLabel(label, rules?.crops[crop.name.toLowerCase()], lang);

    final healthy = result.label.toLowerCase().contains('healthy');
    final notSure = result.label.startsWith('Not sure');
    final possible = result.label.startsWith('Possible'); // weak class: confirm with an expert
    final tone = healthy ? ZTone.good : (notSure || possible ? ZTone.warn : ZTone.bad);
    final pct = (result.confidence * 100).clamp(0.0, 100.0);
    final verdictKey =
        healthy ? 'ds_healthy_leaf' : (notSure ? 'ds_not_sure' : (possible ? 'ds_possible' : 'ds_detected'));
    final confKey = pct >= 80 ? 'ds_conf_high' : (pct >= 50 ? 'ds_conf_mid' : 'ds_conf_low');

    return ZPanel(
      borderColor: tone.fill,
      borderWidth: 2,
      padding: EdgeInsets.all(16.w),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  context.tr('ds_scan_result', {'emoji': crop.emoji, 'crop': crop.label(lang)}),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: ZType.caption.copyWith(fontWeight: FontWeight.w600),
                ),
              ),
              ZStatusPill(
                label: context.tr(verdictKey),
                tone: tone,
                icon: healthy ? ZIcons.ok : ZIcons.warning,
              ),
            ],
          ),
          Gap(10.h),
          Text(name(result.label), style: ZType.h1),
          Gap(10.h),
          // The confidence figure is the one big number on this screen.
          Row(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Text(
                '${pct.toStringAsFixed(0)}%',
                textDirection: TextDirection.ltr,
                style: ZType.figure(44, color: tone.ink),
              ),
              Gap(10.w),
              Expanded(
                child: Padding(
                  padding: EdgeInsets.only(bottom: 4.h),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(context.tr(confKey), style: ZType.label.copyWith(color: tone.ink)),
                      Text(
                        context.tr('ds_confidence', {'pct': pct.toStringAsFixed(1)}),
                        style: ZType.caption,
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
          Gap(8.h),
          _Bar(value: pct / 100, color: tone.ink, height: 8),
          if (result.topPredictions.length > 1) ...[
            Gap(16.h),
            const Divider(height: 1),
            Gap(12.h),
            Text(context.tr('ds_other'), style: ZType.label),
            Gap(6.h),
            for (final p in result.topPredictions.skip(1))
              Padding(
                padding: EdgeInsets.only(bottom: 8.h),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Row(
                      children: [
                        Expanded(child: Text(name(p.key), style: ZType.bodySm)),
                        Text(
                          '${(p.value * 100).clamp(0.0, 100.0).toStringAsFixed(1)}%',
                          textDirection: TextDirection.ltr,
                          style: ZType.figure(16, color: ZaraiColors.matti),
                        ),
                      ],
                    ),
                    Gap(4.h),
                    _Bar(value: p.value, color: AppColors.gray500, height: 4),
                  ],
                ),
              ),
          ],
          Gap(8.h),
          ZBanner(tone: ZTone.neutral, message: context.tr('ds_switch_tip')),
        ],
      ),
    );
  }
}

class _Bar extends StatelessWidget {
  final double value;
  final Color color;
  final double height;
  const _Bar({required this.value, required this.color, required this.height});

  @override
  Widget build(BuildContext context) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(height),
      child: LinearProgressIndicator(
        value: value.clamp(0.0, 1.0),
        minHeight: height,
        backgroundColor: ZaraiColors.chunaDeep,
        valueColor: AlwaysStoppedAnimation(color),
      ),
    );
  }
}

/// Starts loading the selected crop's model once, when first shown.
class _LoadModelOnShow extends ConsumerStatefulWidget {
  final Widget child;
  const _LoadModelOnShow({required this.child});

  @override
  ConsumerState<_LoadModelOnShow> createState() => _LoadModelOnShowState();
}

class _LoadModelOnShowState extends ConsumerState<_LoadModelOnShow> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) ref.read(diseaseScanProvider.notifier).warmUp();
    });
  }

  @override
  Widget build(BuildContext context) => widget.child;
}
