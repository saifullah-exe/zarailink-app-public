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

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final scan = ref.read(diseaseScanProvider.notifier);
    return ZPanel(
      padding: EdgeInsets.symmetric(vertical: 14.h),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: EdgeInsets.symmetric(horizontal: 14.w),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(context.tr('ds_select_crop'), style: ZType.h3),
                Text(context.tr('ds_select_crop_sub'), style: ZType.caption),
              ],
            ),
          ),
          Gap(10.h),
          _CropRail(
            selected: state.crop,
            lang: lang,
            onSelect: state.classifying ? null : scan.selectCrop,
          ),
          Gap(12.h),
          Padding(
            padding: EdgeInsetsDirectional.fromSTEB(14.w, 0, 6.w, 0),
            child: _ModelStatusLine(state: state, lang: lang),
          ),
        ],
      ),
    );
  }
}

/// Every crop as a round chip in a sideways rail; the chosen one is ringed in
/// green. Keeps the chosen chip in view when it changes from elsewhere (voice).
class _CropRail extends StatefulWidget {
  final CropType selected;
  final String lang;
  final ValueChanged<CropType>? onSelect;
  const _CropRail({required this.selected, required this.lang, required this.onSelect});

  @override
  State<_CropRail> createState() => _CropRailState();
}

class _CropRailState extends State<_CropRail> {
  final _scroll = ScrollController();

  double get _item => 74.w;
  double get _pad => 10.w;

  @override
  void initState() {
    super.initState();
    _reveal(animate: false);
  }

  @override
  void didUpdateWidget(covariant _CropRail old) {
    super.didUpdateWidget(old);
    if (old.selected != widget.selected) _reveal();
  }

  @override
  void dispose() {
    _scroll.dispose();
    super.dispose();
  }

  /// Centres the chosen chip in the rail (only the rail scrolls, not the page).
  void _reveal({bool animate = true}) {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted || !_scroll.hasClients) return;
      final p = _scroll.position;
      final i = CropType.values.indexOf(widget.selected);
      final target = (_pad + i * _item - (p.viewportDimension - _item) / 2).clamp(0.0, p.maxScrollExtent);
      if (animate) {
        _scroll.animateTo(target, duration: const Duration(milliseconds: 280), curve: Curves.easeOut);
      } else {
        _scroll.jumpTo(target);
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    // A sideways scroll view takes the height of its row, so the rail fits
    // any text size without a fixed height.
    return SingleChildScrollView(
      controller: _scroll,
      scrollDirection: Axis.horizontal,
      padding: EdgeInsets.symmetric(horizontal: _pad),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          for (final c in CropType.values)
            _CropChip(
              crop: c,
              label: c.label(widget.lang),
              spoken: widget.lang == 'ur' ? '${c.urduName} (${c.name})' : '${c.name} (${c.urduName})',
              selected: c == widget.selected,
              disc: 54.w,
              onTap: widget.onSelect == null ? null : () => widget.onSelect!(c),
            ),
        ],
      ),
    );
  }
}

class _CropChip extends StatelessWidget {
  final CropType crop;
  final String label;

  /// Both names, "Wheat (گندم)", for screen readers.
  final String spoken;
  final bool selected;
  final double disc;
  final VoidCallback? onTap;
  const _CropChip({
    required this.crop,
    required this.label,
    required this.spoken,
    required this.selected,
    required this.disc,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      selected: selected,
      label: spoken,
      excludeSemantics: true,
      child: Opacity(
        opacity: onTap == null && !selected ? 0.5 : 1,
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(ZaraiRadius.input),
          child: SizedBox(
            width: 74.w,
            child: Column(
              children: [
                Gap(2.h),
                AnimatedContainer(
                  duration: const Duration(milliseconds: 200),
                  width: disc,
                  height: disc,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: selected ? ZaraiColors.neharSoft : ZaraiColors.chunaDeep,
                    border: Border.all(color: selected ? ZaraiColors.nehar : Colors.transparent, width: 2.5),
                    boxShadow: selected
                        ? const [BoxShadow(color: Color(0x330E8A5F), blurRadius: 10, offset: Offset(0, 4))]
                        : null,
                  ),
                  child: Text(crop.emoji, style: TextStyle(fontSize: 24.sp, height: 1.0)),
                ),
                Gap(6.h),
                Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  textAlign: TextAlign.center,
                  style: ZType.caption.copyWith(
                    fontSize: 13.sp,
                    height: 1.5,
                    fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
                    color: selected ? ZaraiColors.neharDeep : ZaraiColors.matti,
                  ),
                ),
              ],
            ),
          ),
        ),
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
/// a deep green ground. At least 4:3 (200–300 tall); taller only if the text
/// needs it. A marigold line sweeps over the photo while it is being checked.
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
        return DecoratedBox(
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(ZaraiRadius.modal),
            boxShadow: const [BoxShadow(color: Color(0x33073B2B), blurRadius: 20, offset: Offset(0, 10))],
          ),
          child: ClipRRect(
            borderRadius: BorderRadius.circular(ZaraiRadius.modal),
            child: Stack(
              children: [
                const Positioned.fill(
                  child: DecoratedBox(
                    decoration: BoxDecoration(
                      gradient: RadialGradient(
                        center: Alignment(0, -0.2),
                        radius: 1.1,
                        colors: [Color(0xFF0E6B4A), ZaraiColors.board],
                      ),
                    ),
                  ),
                ),
                if (image == null) const Positioned.fill(child: CustomPaint(painter: _FieldGrid())),
                if (image != null) Positioned.fill(child: Image.file(image, fit: BoxFit.cover)),
                if (image != null && state.classifying) const Positioned.fill(child: _ScanSweep()),
                const Positioned.fill(child: CustomPaint(painter: _CornerBrackets())),
                ConstrainedBox(
                  constraints: BoxConstraints(minHeight: height, minWidth: double.infinity),
                  child: image == null
                      ? Padding(
                          padding: EdgeInsets.symmetric(horizontal: 28.w, vertical: 32.h),
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Container(
                                width: 76.w,
                                height: 76.w,
                                decoration: BoxDecoration(
                                  shape: BoxShape.circle,
                                  color: ZaraiColors.sarson.withValues(alpha: 0.14),
                                  border: Border.all(color: ZaraiColors.sarson.withValues(alpha: 0.4), width: 1.5),
                                ),
                                child: Center(
                                  child: Container(
                                    width: 52.w,
                                    height: 52.w,
                                    decoration: const BoxDecoration(shape: BoxShape.circle, color: ZaraiColors.sarson),
                                    child: Icon(ZIcons.disease, size: 26.sp, color: ZaraiColors.sarsonInk),
                                  ),
                                ),
                              ),
                              Gap(14.h),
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
                      onPressed: state.classifying ? null : ref.read(diseaseScanProvider.notifier).clearPhoto,
                      tooltip: MaterialLocalizations.of(context).closeButtonTooltip,
                      style: IconButton.styleFrom(
                        backgroundColor: Colors.black54,
                        disabledBackgroundColor: Colors.black26,
                      ),
                      icon: Icon(ZIcons.close, color: Colors.white, size: 18.sp),
                    ),
                  ),
                  PositionedDirectional(
                    bottom: 12.h,
                    start: 12.w,
                    child: Container(
                      padding: EdgeInsets.symmetric(horizontal: 12.w, vertical: 4.h),
                      decoration: BoxDecoration(
                        color: Colors.black.withValues(alpha: 0.55),
                        borderRadius: BorderRadius.circular(ZaraiRadius.chip),
                        border: Border.all(color: Colors.white.withValues(alpha: 0.18)),
                      ),
                      child: Text(
                        '${state.crop.emoji} ${context.tr('ds_target', {'crop': state.crop.label(lang)})}',
                        style: ZType.caption.copyWith(color: Colors.white, fontWeight: FontWeight.w600),
                      ),
                    ),
                  ),
                ],
              ],
            ),
          ),
        );
      },
    );
  }
}

/// Faint field rows behind the empty viewfinder.
class _FieldGrid extends CustomPainter {
  const _FieldGrid();

  @override
  void paint(Canvas canvas, Size size) {
    final p = Paint()
      ..color = const Color(0x12FFFFFF)
      ..strokeWidth = 1;
    const step = 28.0;
    for (var x = step; x < size.width; x += step) {
      canvas.drawLine(Offset(x, 0), Offset(x, size.height), p);
    }
    for (var y = step; y < size.height; y += step) {
      canvas.drawLine(Offset(0, y), Offset(size.width, y), p);
    }
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

/// A glowing line that sweeps up and down the photo while it is checked.
class _ScanSweep extends StatefulWidget {
  const _ScanSweep();

  @override
  State<_ScanSweep> createState() => _ScanSweepState();
}

class _ScanSweepState extends State<_ScanSweep> with SingleTickerProviderStateMixin {
  late final _c = AnimationController(vsync: this, duration: const Duration(milliseconds: 1500))
    ..repeat(reverse: true);

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    // Respect "reduce motion": a still tint instead of the sweep.
    if (MediaQuery.disableAnimationsOf(context)) {
      return const ColoredBox(color: Color(0x33073B2B));
    }
    return IgnorePointer(
      child: ColoredBox(
        color: const Color(0x33073B2B),
        child: AnimatedBuilder(
          animation: _c,
          builder: (context, _) => Align(
            alignment: Alignment(0, Curves.easeInOut.transform(_c.value) * 2 - 1),
            child: Container(
              height: 3,
              decoration: const BoxDecoration(
                color: ZaraiColors.sarson,
                boxShadow: [BoxShadow(color: Color(0xAAF5A524), blurRadius: 16, spreadRadius: 4)],
              ),
            ),
          ),
        ),
      ),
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
    final others = result.topPredictions.skip(1).toList();

    return ZPanel(
      borderColor: Color.lerp(tone.fill, tone.ink, 0.15)!,
      borderWidth: 1.5,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // Verdict band: tinted by the outcome, the confidence ring on the end.
          Container(
            padding: EdgeInsets.fromLTRB(16.w, 14.h, 16.w, 16.h),
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [tone.fill, Color.lerp(tone.fill, Colors.white, 0.55)!],
              ),
            ),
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
                        style: ZType.caption.copyWith(fontWeight: FontWeight.w600, color: tone.ink),
                      ),
                    ),
                    Gap(8.w),
                    Container(
                      padding: EdgeInsets.symmetric(horizontal: 10.w, vertical: 3.h),
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(ZaraiRadius.chip),
                        boxShadow: const [BoxShadow(color: Color(0x14101828), blurRadius: 6, offset: Offset(0, 2))],
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(healthy ? ZIcons.ok : ZIcons.warning, size: 14.sp, color: tone.ink),
                          Gap(5.w),
                          Text(
                            context.tr(verdictKey),
                            style: ZType.caption.copyWith(fontWeight: FontWeight.w700, color: tone.ink, height: 1.5),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
                Gap(12.h),
                Row(
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(name(result.label), style: ZType.h1.copyWith(fontSize: 25.sp, height: 1.35)),
                          Gap(4.h),
                          Text(context.tr(confKey), style: ZType.label.copyWith(color: tone.ink)),
                          Text(context.tr('ds_confidence', {'pct': pct.toStringAsFixed(1)}), style: ZType.caption),
                        ],
                      ),
                    ),
                    Gap(12.w),
                    // The confidence figure is the one big number on this screen.
                    _ConfidenceRing(value: pct / 100, color: tone.ink, label: '${pct.toStringAsFixed(0)}%'),
                  ],
                ),
              ],
            ),
          ),
          Padding(
            padding: EdgeInsets.fromLTRB(16.w, 14.h, 16.w, 16.h),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                if (others.isNotEmpty) ...[
                  Text(context.tr('ds_other'), style: ZType.label),
                  Gap(8.h),
                  for (var i = 0; i < others.length; i++)
                    Padding(
                      padding: EdgeInsets.only(bottom: 10.h),
                      child: Row(
                        children: [
                          Container(
                            width: 24.w,
                            height: 24.w,
                            alignment: Alignment.center,
                            decoration: const BoxDecoration(color: ZaraiColors.chunaDeep, shape: BoxShape.circle),
                            child: Text('${i + 2}', style: ZType.figure(13, color: ZaraiColors.matti)),
                          ),
                          Gap(10.w),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.stretch,
                              children: [
                                Row(
                                  children: [
                                    Expanded(child: Text(name(others[i].key), style: ZType.bodySm.copyWith(height: 1.5))),
                                    Gap(8.w),
                                    Text(
                                      '${(others[i].value * 100).clamp(0.0, 100.0).toStringAsFixed(1)}%',
                                      textDirection: TextDirection.ltr,
                                      style: ZType.figure(16, color: ZaraiColors.matti),
                                    ),
                                  ],
                                ),
                                Gap(5.h),
                                _Bar(value: others[i].value, color: AppColors.gray500, height: 5),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                  Gap(2.h),
                ],
                ZBanner(tone: ZTone.neutral, message: context.tr('ds_switch_tip')),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// Confidence as a ring that fills clockwise, the percentage in the middle.
class _ConfidenceRing extends StatelessWidget {
  final double value;
  final Color color;
  final String label;
  const _ConfidenceRing({required this.value, required this.color, required this.label});

  @override
  Widget build(BuildContext context) {
    final size = 92.w;
    return TweenAnimationBuilder<double>(
      tween: Tween(begin: 0, end: value.clamp(0.0, 1.0)),
      duration: MediaQuery.disableAnimationsOf(context) ? Duration.zero : const Duration(milliseconds: 700),
      curve: Curves.easeOutCubic,
      builder: (context, v, _) => SizedBox(
        width: size,
        height: size,
        child: CustomPaint(
          painter: _RingPainter(value: v, color: color),
          child: Center(
            child: Padding(
              padding: EdgeInsets.all(14.w),
              child: FittedBox(
                fit: BoxFit.scaleDown,
                child: Text(label, textDirection: TextDirection.ltr, style: ZType.figure(30, color: color)),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _RingPainter extends CustomPainter {
  final double value;
  final Color color;
  const _RingPainter({required this.value, required this.color});

  @override
  void paint(Canvas canvas, Size size) {
    const stroke = 9.0;
    final rect = (Offset.zero & size).deflate(stroke / 2);
    canvas.drawCircle(rect.center, rect.width / 2, Paint()..color = Colors.white);
    final track = Paint()
      ..color = color.withValues(alpha: 0.14)
      ..style = PaintingStyle.stroke
      ..strokeWidth = stroke;
    canvas.drawArc(rect, 0, 6.2832, false, track);
    if (value <= 0) return;
    final arc = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = stroke
      ..strokeCap = StrokeCap.round;
    canvas.drawArc(rect, -1.5708, 6.2832 * value, false, arc);
  }

  @override
  bool shouldRepaint(_RingPainter old) => old.value != value || old.color != color;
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
