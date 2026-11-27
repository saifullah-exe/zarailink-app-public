import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';

import '../../../core/constants/crops.dart';
import '../../../core/l10n/app_strings.dart';
import '../../../shared/widgets/widgets.dart';
import '../mandi_rates.dart';
import 'market_widgets.dart';

/// The mandi rate board: a deep green signboard with a marigold glow, one row
/// per crop with its average asking price and the lowest-to-highest spread.
class MandiBoard extends StatelessWidget {
  final List<CropRate> rates;
  final int? limit;
  final bool showRange;
  final String? title;
  final String? subtitle;
  final Widget? footer;
  final Widget? body; // replaces the rows (loading / error / empty)

  const MandiBoard({
    super.key,
    this.rates = const [],
    this.limit,
    this.showRange = false,
    this.title,
    this.subtitle,
    this.footer,
    this.body,
  });

  static const onBoard = ZaraiColors.chuna;
  static const _boardTop = Color(0xFF0B5A40);

  @override
  Widget build(BuildContext context) {
    final shown = limit == null ? rates : rates.take(limit!).toList();
    final radius = BorderRadius.circular(ZaraiRadius.modal);
    Widget glow(double size, double top, double end, Color color) => PositionedDirectional(
          top: top,
          end: end,
          child: IgnorePointer(
            child: Container(
              width: size,
              height: size,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                gradient: RadialGradient(colors: [color, color.withValues(alpha: 0)]),
              ),
            ),
          ),
        );
    return DecoratedBox(
      decoration: BoxDecoration(
        borderRadius: radius,
        boxShadow: const [BoxShadow(color: Color(0x40073B2B), blurRadius: 24, offset: Offset(0, 12))],
        gradient: const LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [_boardTop, ZaraiColors.board],
        ),
      ),
      child: Material(
        color: Colors.transparent,
        borderRadius: radius,
        clipBehavior: Clip.antiAlias,
        child: Stack(
          children: [
            glow(220.w, -110.w, -70.w, ZaraiColors.sarson.withValues(alpha: 0.22)),
            glow(140.w, -40.w, -30.w, ZaraiColors.logoLeaf.withValues(alpha: 0.10)),
            Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                if (title != null || subtitle != null) _Head(title: title, subtitle: subtitle),
                body ??
                    Padding(
                      padding: EdgeInsets.symmetric(horizontal: 10.w),
                      child: Column(
                        children: [
                          for (var i = 0; i < shown.length; i++)
                            MandiBoardRow(rate: shown[i], showRange: showRange, last: i == shown.length - 1),
                        ],
                      ),
                    ),
                footer ?? Gap(10.h),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

/// The board's way out to every rate: a marigold pill along the bottom.
class MandiBoardLink extends StatelessWidget {
  final String label;
  final VoidCallback onTap;
  const MandiBoardLink({super.key, required this.label, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.fromLTRB(14.w, 6.h, 14.w, 14.h),
      child: Material(
        color: ZaraiColors.sarson,
        shape: const StadiumBorder(),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTap,
          child: ConstrainedBox(
            constraints: BoxConstraints(minHeight: 48.h),
            child: Padding(
              padding: EdgeInsetsDirectional.fromSTEB(20.w, 8.h, 8.w, 8.h),
              child: Row(
                children: [
                  Expanded(
                    child: Text(
                      label,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: ZType.label.copyWith(color: ZaraiColors.sarsonInk, fontWeight: FontWeight.w700),
                    ),
                  ),
                  Container(
                    width: 34.w,
                    height: 34.w,
                    decoration: BoxDecoration(color: ZaraiColors.sarsonInk.withValues(alpha: 0.12), shape: BoxShape.circle),
                    child: Icon(ZIcons.chevronForward, color: ZaraiColors.sarsonInk, size: 18.sp),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _Head extends StatelessWidget {
  final String? title;
  final String? subtitle;
  const _Head({this.title, this.subtitle});

  @override
  Widget build(BuildContext context) {
    const onBoard = MandiBoard.onBoard;
    return Padding(
      padding: EdgeInsetsDirectional.fromSTEB(18.w, 18.h, 18.w, 10.h),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 44.w,
            height: 44.w,
            decoration: BoxDecoration(
              color: ZaraiColors.sarson.withValues(alpha: 0.16),
              borderRadius: BorderRadius.circular(ZaraiRadius.input),
              border: Border.all(color: ZaraiColors.sarson.withValues(alpha: 0.28)),
            ),
            child: Icon(ZIcons.trendUp, color: ZaraiColors.sarson, size: 22.sp),
          ),
          Gap(12.w),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                if (title != null) Text(title!, style: ZType.h2.copyWith(color: onBoard, height: 1.35)),
                if (subtitle != null)
                  Text(subtitle!, style: ZType.caption.copyWith(color: onBoard.withValues(alpha: 0.66), height: 1.5)),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class MandiBoardRow extends StatelessWidget {
  final CropRate rate;
  final bool showRange;

  /// The bottom row has no hairline under it.
  final bool last;
  const MandiBoardRow({super.key, required this.rate, this.showRange = false, this.last = false});

  @override
  Widget build(BuildContext context) {
    const onBoard = MandiBoard.onBoard;
    final faint = onBoard.withValues(alpha: 0.62);
    final info = cropInfo(rate.crop);
    final spread = rate.max - rate.min >= 1;
    return Container(
      padding: EdgeInsets.symmetric(horizontal: 8.w, vertical: 12.h),
      decoration: BoxDecoration(
        border: last ? null : Border(bottom: BorderSide(color: onBoard.withValues(alpha: 0.10))),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Container(
                width: 44.w,
                height: 44.w,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(ZaraiRadius.input),
                  gradient: LinearGradient(
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                    colors: [Color.lerp(info.color, Colors.white, 0.18)!, info.color],
                  ),
                  border: Border.all(color: Colors.white.withValues(alpha: 0.18)),
                ),
                child: info.glyph(22.sp, color: Colors.white),
              ),
              Gap(12.w),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      context.trValue(rate.crop),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: ZType.h3.copyWith(fontSize: 18.sp, color: onBoard, height: 1.4),
                    ),
                    Row(
                      children: [
                        Container(
                          width: 6.w,
                          height: 6.w,
                          decoration: const BoxDecoration(color: ZaraiColors.logoLeaf, shape: BoxShape.circle),
                        ),
                        Gap(6.w),
                        Flexible(
                          child: Text(
                            showRange && rate.availableMaund != null
                                ? context.tr('rate_count', {'n': '${rate.listings}', 'qty': rs(rate.availableMaund!)})
                                : context.tr('board_count', {'n': '${rate.listings}'}),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: ZType.caption.copyWith(color: faint, height: 1.5),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              Gap(10.w),
              ZFigure(
                value: rs(rate.avg),
                unit: context.tr('per_maund_short'),
                size: 34,
                color: ZaraiColors.sarson,
                unitColor: faint,
                align: CrossAxisAlignment.end,
              ),
            ],
          ),
          if (spread) ...[
            Gap(10.h),
            _RangeTrack(rate: rate, faint: faint),
          ],
        ],
      ),
    );
  }
}

/// Lowest and highest asking price at the ends of a marigold track, with a
/// marker where the average sits between them.
class _RangeTrack extends StatelessWidget {
  final CropRate rate;
  final Color faint;
  const _RangeTrack({required this.rate, required this.faint});

  @override
  Widget build(BuildContext context) {
    final t = ((rate.avg - rate.min) / (rate.max - rate.min)).clamp(0.0, 1.0);
    final figure = ZType.figure(14, color: faint);
    // Prices read low to high, left to right, in both languages.
    return Semantics(
      label: context.tr('rate_range', {'min': rs(rate.min), 'max': rs(rate.max)}),
      excludeSemantics: true,
      child: Directionality(
        textDirection: TextDirection.ltr,
        child: Row(
          children: [
            Text(rs(rate.min), style: figure),
            Gap(10.w),
            Expanded(
              child: LayoutBuilder(
                builder: (context, box) {
                  final dot = 12.w;
                  return SizedBox(
                    height: dot,
                    child: Stack(
                      alignment: Alignment.centerLeft,
                      children: [
                        Container(
                          height: 4.h,
                          decoration: BoxDecoration(
                            borderRadius: BorderRadius.circular(4),
                            gradient: LinearGradient(
                              colors: [
                                ZaraiColors.sarson.withValues(alpha: 0.22),
                                ZaraiColors.sarson.withValues(alpha: 0.7),
                              ],
                            ),
                          ),
                        ),
                        Positioned(
                          left: (box.maxWidth - dot) * t,
                          child: Container(
                            width: dot,
                            height: dot,
                            decoration: BoxDecoration(
                              color: ZaraiColors.sarson,
                              shape: BoxShape.circle,
                              border: Border.all(color: ZaraiColors.board, width: 2.5),
                            ),
                          ),
                        ),
                      ],
                    ),
                  );
                },
              ),
            ),
            Gap(10.w),
            Text(rs(rate.max), style: figure),
          ],
        ),
      ),
    );
  }
}
