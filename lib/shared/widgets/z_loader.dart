import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:lottie/lottie.dart';

import '../../core/theme/app_theme.dart';
import '../../core/theme/z_type.dart';

/// The app's loading animation: a seedling growing out of the soil
/// (assets/animations/seedling_loader.json, see its README for the licence).
///
/// The animation grows in its first ~30% and then stands still, so only the
/// growing part is played, forward and back. Phones set to reduce motion get
/// the grown plant without movement.
class ZLoader extends StatefulWidget {
  final double size;
  final String? label;
  const ZLoader({super.key, this.size = 72, this.label});

  @override
  State<ZLoader> createState() => _ZLoaderState();
}

class _ZLoaderState extends State<ZLoader> with SingleTickerProviderStateMixin {
  static const _asset = 'assets/animations/seedling_loader.json';
  static const _grown = 0.30; // where the plant is fully grown

  // Created in initState, not lazily: with reduce-motion on, build never
  // touches it, and creating it first in dispose() is not allowed.
  late final AnimationController _c;
  late final Animation<double> _progress;

  @override
  void initState() {
    super.initState();
    _c = AnimationController(vsync: this, duration: const Duration(milliseconds: 1300))..repeat(reverse: true);
    _progress = Tween(begin: 0.03, end: _grown).animate(CurvedAnimation(parent: _c, curve: Curves.easeInOut));
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final still = MediaQuery.maybeDisableAnimationsOf(context) ?? false;
    final s = widget.size.w;
    // The drawing sits low in a square canvas: zoom in and keep the soil at
    // the bottom so the plant fills the box.
    const zoom = 1.42;
    final art = SizedBox.square(
      dimension: s,
      child: ClipRect(
        child: OverflowBox(
          maxWidth: s * zoom,
          maxHeight: s * zoom,
          alignment: const Alignment(0.05, 0.92),
          child: Lottie.asset(
            _asset,
            controller: still ? const AlwaysStoppedAnimation(_grown) : _progress,
            width: s * zoom,
            height: s * zoom,
            frameRate: FrameRate.max,
            errorBuilder: (_, _, _) => ZDots(color: ZaraiColors.nehar, size: s / 8),
          ),
        ),
      ),
    );
    final label = widget.label;
    return Semantics(
      label: label ?? MaterialLocalizations.of(context).refreshIndicatorSemanticLabel,
      child: label == null
          ? art
          : Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                art,
                SizedBox(height: 6.h),
                Text(label, textAlign: TextAlign.center, style: ZType.caption.copyWith(color: ZaraiColors.matti)),
              ],
            ),
    );
  }
}

/// Small inline loader for buttons, send icons and status lines: three dots
/// rising in turn. [size] is one dot's diameter.
class ZDots extends StatefulWidget {
  final Color color;
  final double size;
  const ZDots({super.key, this.color = ZaraiColors.nehar, this.size = 6});

  @override
  State<ZDots> createState() => _ZDotsState();
}

class _ZDotsState extends State<ZDots> with SingleTickerProviderStateMixin {
  late final AnimationController _c;

  @override
  void initState() {
    super.initState();
    _c = AnimationController(vsync: this, duration: const Duration(milliseconds: 900))..repeat();
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final still = MediaQuery.maybeDisableAnimationsOf(context) ?? false;
    final d = widget.size;
    return Semantics(
      label: MaterialLocalizations.of(context).refreshIndicatorSemanticLabel,
      child: SizedBox(
        width: d * 4.6,
        height: d * 2.2,
        child: AnimatedBuilder(
          animation: _c,
          builder: (_, _) => Row(
            mainAxisAlignment: MainAxisAlignment.center,
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              for (var i = 0; i < 3; i++) ...[
                if (i > 0) SizedBox(width: d * 0.4),
                _dot(still ? 0.5 : _phase(i), d),
              ],
            ],
          ),
        ),
      ),
    );
  }

  /// 0..1..0 for dot [i], each a third of a cycle behind the previous.
  double _phase(int i) {
    final t = (_c.value - i / 3) % 1.0;
    return t < 0.5 ? Curves.easeOut.transform(t * 2) : Curves.easeIn.transform((1 - t) * 2);
  }

  Widget _dot(double lift, double d) => Transform.translate(
        offset: Offset(0, -lift * d * 0.9),
        child: Opacity(
          opacity: 0.45 + 0.55 * lift,
          child: Container(
            width: d,
            height: d,
            decoration: BoxDecoration(color: widget.color, shape: BoxShape.circle),
          ),
        ),
      );
}
