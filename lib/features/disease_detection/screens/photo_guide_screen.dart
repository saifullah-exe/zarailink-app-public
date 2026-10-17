import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';

import '../../../core/l10n/app_strings.dart';
import '../../../shared/widgets/widgets.dart';
import '../crop_type.dart';
import '../providers/disease_scan_provider.dart';
import '../providers/photo_guide_provider.dart';

/// The crop-specific hint for photographing [crop].
String cropPhotoTip(BuildContext context, CropType crop, String lang) => switch (crop) {
      CropType.maize => context.tr('ds_tip_maize'),
      CropType.apple => context.tr('ds_tip_apple'),
      CropType.banana => context.tr('ds_tip_banana'),
      CropType.mango => context.tr('ds_tip_mango'),
      CropType.chilli => context.tr('ds_tip_chilli'),
      _ => context.tr('ds_tip_default', {'crop': lang == 'ur' ? crop.urduName : crop.name.toLowerCase()}),
    };

/// Step-by-step help for taking a leaf photo the disease check can read,
/// shown when the disease check is opened.
class PhotoGuideScreen extends ConsumerWidget {
  const PhotoGuideScreen({super.key});

  static const _steps = [
    (ZIcons.crop, 'ps_s1'),
    (ZIcons.disease, 'ps_s2'),
    (ZIcons.clean, 'ps_s3'),
    (ZIcons.sun, 'ps_s4'),
    (ZIcons.hand, 'ps_s5'),
    (ZIcons.closeUp, 'ps_s6'),
    (ZIcons.focus, 'ps_s7'),
    (ZIcons.retake, 'ps_s8'),
  ];

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final lang = Localizations.localeOf(context).languageCode;
    final crop = ref.watch(diseaseScanProvider.select((s) => s.crop));
    final hidden = ref.watch(photoGuideHiddenProvider);

    return ZScaffold(
      title: context.tr('ps_title'),
      actions: [
        Padding(
          padding: EdgeInsetsDirectional.only(end: 8.w),
          child: TextButton.icon(
            onPressed: () => toggleAppLanguage(context),
            icon: Icon(ZIcons.language, size: 18.sp),
            label: Text(
              lang == 'ur' ? 'English' : 'اردو',
              style: TextStyle(fontSize: lang == 'ur' ? 14.sp : 17.sp, height: 1.4, fontWeight: FontWeight.w600),
            ),
          ),
        ),
      ],
      body: ZScrollBody(
        maxWidth: 720,
        children: [
          Text(context.tr('ps_intro'), style: ZType.body.copyWith(color: ZaraiColors.matti)),
          Gap(16.h),
          const _GoodExample(),
          Gap(20.h),
          Text(context.tr('ps_avoid_title'), style: ZType.h3),
          Gap(10.h),
          const _BadExamples(),
          Gap(24.h),
          Text(context.tr('ps_steps_title'), style: ZType.h2),
          Gap(12.h),
          for (var i = 0; i < _steps.length; i++)
            _Step(
              number: i + 1,
              icon: _steps[i].$1,
              title: context.tr('${_steps[i].$2}_t'),
              body: context.tr('${_steps[i].$2}_b'),
              last: i == _steps.length - 1,
            ),
          Gap(8.h),
          ZBanner(
            tone: ZTone.brand,
            icon: ZIcons.info,
            message: context.tr('ps_crop_tip', {
              'crop': '${crop.emoji} ${crop.label(lang)}',
              'tip': cropPhotoTip(context, crop, lang),
            }),
          ),
        ],
      ),
      bottomBar: ZBottomBar(
        above: _DontShowAgain(
          value: hidden,
          onChanged: ref.read(photoGuideHiddenProvider.notifier).set,
        ),
        children: [
          ZButton(
            label: context.tr('ps_start'),
            icon: ZIcons.camera,
            onPressed: () => Navigator.maybePop(context),
          ),
        ],
      ),
    );
  }
}

class _DontShowAgain extends StatelessWidget {
  final bool value;
  final ValueChanged<bool> onChanged;
  const _DontShowAgain({required this.value, required this.onChanged});

  @override
  Widget build(BuildContext context) {
    return InkWell(
      borderRadius: BorderRadius.circular(ZaraiRadius.small),
      onTap: () => onChanged(!value),
      child: Row(
        children: [
          Checkbox(value: value, onChanged: (v) => onChanged(v ?? false)),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(context.tr('ps_dont_show'), style: ZType.label),
                if (value) Text(context.tr('ps_reopen_note'), style: ZType.caption),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _GoodExample extends StatelessWidget {
  const _GoodExample();

  @override
  Widget build(BuildContext context) {
    return Semantics(
      image: true,
      label: context.tr('ps_good'),
      excludeSemantics: true,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          LayoutBuilder(
            builder: (context, box) => SizedBox(
              height: (box.maxWidth * 0.6).clamp(160.0, 260.0),
              child: const _PhotoFrame(kind: _Shot.good),
            ),
          ),
          Gap(8.h),
          Row(
            children: [
              Icon(ZIcons.ok, size: 18.sp, color: ZaraiColors.healthy),
              Gap(6.w),
              Expanded(
                child: Text(
                  context.tr('ps_good'),
                  style: ZType.label.copyWith(color: ZTone.good.ink),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _BadExamples extends StatelessWidget {
  const _BadExamples();

  static const _shots = [
    (_Shot.blur, 'ps_bad_blur'),
    (_Shot.far, 'ps_bad_far'),
    (_Shot.dark, 'ps_bad_dark'),
    (_Shot.glare, 'ps_bad_glare'),
  ];

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, box) {
        // Four across when each frame can be at least 110 wide, otherwise two.
        final cols = box.maxWidth >= 4 * 130 + 3 * 10 ? 4 : 2;
        final w = (box.maxWidth - (cols - 1) * 10.w) / cols;
        return Wrap(
          spacing: 10.w,
          runSpacing: 12.h,
          children: [
            for (final (shot, key) in _shots)
              SizedBox(
                width: w,
                child: Semantics(
                  image: true,
                  label: context.tr(key),
                  excludeSemantics: true,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      AspectRatio(aspectRatio: 4 / 3, child: _PhotoFrame(kind: shot)),
                      Gap(6.h),
                      Row(
                        children: [
                          Icon(ZIcons.notOk, size: 16.sp, color: ZaraiColors.blight),
                          Gap(5.w),
                          Expanded(
                            child: Text(
                              context.tr(key),
                              style: ZType.label.copyWith(color: ZTone.bad.ink),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
          ],
        );
      },
    );
  }
}

class _Step extends StatelessWidget {
  final int number;
  final IconData icon;
  final String title, body;
  final bool last;
  const _Step({required this.number, required this.icon, required this.title, required this.body, required this.last});

  @override
  Widget build(BuildContext context) {
    final disc = 34.w;
    return Semantics(
      container: true,
      label: '${context.tr('ps_step_n', {'n': '$number'})}. $title. $body',
      excludeSemantics: true,
      child: IntrinsicHeight(
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // Number disc with a line down to the next step.
            SizedBox(
              width: disc,
              child: Column(
                children: [
                  Container(
                    width: disc,
                    height: disc,
                    alignment: Alignment.center,
                    decoration: const BoxDecoration(color: ZaraiColors.nehar, shape: BoxShape.circle),
                    child: Text(
                      '$number',
                      style: ZType.figure(16, color: Colors.white),
                    ),
                  ),
                  if (!last)
                    Expanded(
                      child: Container(
                        width: 2,
                        margin: EdgeInsets.symmetric(vertical: 4.h),
                        color: ZaraiColors.neharSoft,
                      ),
                    ),
                ],
              ),
            ),
            Gap(12.w),
            Expanded(
              child: Padding(
                padding: EdgeInsets.only(bottom: last ? 12.h : 18.h),
                child: ZPanel(
                  padding: EdgeInsets.fromLTRB(14.w, 12.h, 14.w, 12.h),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(title, style: ZType.label.copyWith(fontSize: ZType.h3.fontSize)),
                            Gap(4.h),
                            Text(body, style: ZType.bodySm.copyWith(color: ZaraiColors.matti)),
                          ],
                        ),
                      ),
                      Gap(10.w),
                      Icon(icon, size: 22.sp, color: ZaraiColors.nehar),
                    ],
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

enum _Shot { good, blur, far, dark, glare }

/// A drawn example photo of a spotted leaf, framed like the scan viewfinder.
class _PhotoFrame extends StatelessWidget {
  final _Shot kind;
  const _PhotoFrame({required this.kind});

  @override
  Widget build(BuildContext context) {
    final good = kind == _Shot.good;
    return ClipRRect(
      borderRadius: BorderRadius.circular(ZaraiRadius.card),
      child: Container(
        foregroundDecoration: BoxDecoration(
          border: Border.all(color: good ? ZaraiColors.healthy : ZaraiColors.blight, width: good ? 3 : 2),
          borderRadius: BorderRadius.circular(ZaraiRadius.card),
        ),
        // Photos are not mirrored in Urdu.
        child: Directionality(
          textDirection: TextDirection.ltr,
          child: CustomPaint(painter: _ShotPainter(kind), size: Size.infinite),
        ),
      ),
    );
  }
}

class _ShotPainter extends CustomPainter {
  final _Shot kind;
  const _ShotPainter(this.kind);

  static const _palm = Color(0xFFE9D3BF);
  static const _soil = Color(0xFF7A5A43);
  static const _leaf = Color(0xFF3E9B4F);
  static const _leafLight = Color(0xFF7CC47F);
  static const _spot = Color(0xFF6B3E1F);
  static const _halo = Color(0xFFE5C23A);

  @override
  void paint(Canvas canvas, Size size) {
    final rect = Offset.zero & size;
    switch (kind) {
      case _Shot.far:
        // A whole patch of field: soil, many small plants, no detail.
        canvas.drawRect(rect, Paint()..color = _soil);
        canvas.drawRect(
          Rect.fromLTWH(0, 0, size.width, size.height * 0.28),
          Paint()..color = const Color(0xFFBFDDF2),
        );
        for (var row = 0; row < 3; row++) {
          for (var i = 0; i < 6; i++) {
            final c = Offset(size.width * (0.1 + i * 0.16), size.height * (0.42 + row * 0.2));
            _drawLeaf(canvas, c, size.shortestSide * 0.13, -0.6 + i * 0.25, spots: false);
          }
        }
        _drawLeaf(canvas, Offset(size.width * 0.5, size.height * 0.62), size.shortestSide * 0.14, 0.3);
      case _Shot.blur:
        canvas.saveLayer(rect, Paint()..imageFilter = ui.ImageFilter.blur(sigmaX: 5, sigmaY: 5));
        _closeUp(canvas, size);
        canvas.restore();
      case _Shot.dark:
        _closeUp(canvas, size);
        canvas.drawRect(rect, Paint()..color = Colors.black.withValues(alpha: 0.72));
      case _Shot.glare:
        _closeUp(canvas, size);
        final c = Offset(size.width * 0.58, size.height * 0.42);
        canvas.drawCircle(
          c,
          size.shortestSide * 0.55,
          Paint()
            ..shader = ui.Gradient.radial(c, size.shortestSide * 0.55, [
              Colors.white,
              Colors.white.withValues(alpha: 0.85),
              Colors.white.withValues(alpha: 0),
            ], [0, 0.45, 1]),
        );
      case _Shot.good:
        _closeUp(canvas, size);
        _brackets(canvas, size);
    }
  }

  /// One leaf held against a palm, filling the frame.
  void _closeUp(Canvas canvas, Size size) {
    canvas.drawRect(Offset.zero & size, Paint()..color = _palm);
    final len = (size.width * 0.82).clamp(0.0, size.height * 1.45);
    _drawLeaf(canvas, Offset(size.width / 2, size.height / 2), len, -0.4);
  }

  void _drawLeaf(Canvas canvas, Offset c, double len, double angle, {bool spots = true}) {
    canvas.save();
    canvas.translate(c.dx, c.dy);
    canvas.rotate(angle);
    final h = len / 2, w = len * 0.24;
    final blade = Path()
      ..moveTo(-h, 0)
      ..quadraticBezierTo(-h * 0.1, -w * 1.7, h, 0)
      ..quadraticBezierTo(-h * 0.1, w * 1.7, -h, 0)
      ..close();
    canvas.drawPath(
      blade,
      Paint()
        ..shader = ui.Gradient.linear(Offset(0, -w), Offset(0, w), [_leafLight, _leaf]),
    );
    final vein = Paint()
      ..color = _leafLight
      ..strokeWidth = (len * 0.012).clamp(0.6, 2.5)
      ..style = PaintingStyle.stroke;
    canvas.drawLine(Offset(-h * 1.15, 0), Offset(h * 0.95, 0), vein);
    for (var i = 1; i <= 4; i++) {
      final x = -h + i * len / 5.5;
      canvas.drawLine(Offset(x, 0), Offset(x + len * 0.12, -w * 0.75), vein);
      canvas.drawLine(Offset(x, 0), Offset(x + len * 0.12, w * 0.75), vein);
    }
    if (spots) {
      // Small blight spots, each with a yellow halo.
      for (final (dx, dy, r) in [
        (-0.25, -0.4, 0.032),
        (-0.05, 0.35, 0.026),
        (0.2, -0.3, 0.03),
        (0.38, 0.22, 0.022),
        (-0.48, 0.18, 0.024),
        (0.05, -0.08, 0.018),
        (0.55, -0.08, 0.016),
      ]) {
        final p = Offset(dx * h * 1.3, dy * w * 2);
        canvas.drawCircle(p, len * r * 1.7, Paint()..color = _halo.withValues(alpha: 0.6));
        canvas.drawCircle(p, len * r, Paint()..color = _spot);
      }
    }
    canvas.restore();
  }

  void _brackets(Canvas canvas, Size size) {
    final p = Paint()
      ..color = ZaraiColors.sarson
      ..strokeWidth = 3
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round;
    const inset = 14.0, arm = 22.0;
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
  bool shouldRepaint(_ShotPainter old) => old.kind != kind;
}
