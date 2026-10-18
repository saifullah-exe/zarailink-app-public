import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';

import '../../../core/constants/crops.dart';
import '../../../core/l10n/app_strings.dart';
import '../../../shared/widgets/widgets.dart';
import '../mandi_rates.dart';
import 'market_widgets.dart';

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

  @override
  Widget build(BuildContext context) {
    final shown = limit == null ? rates : rates.take(limit!).toList();
    return Material(
      color: ZaraiColors.board,
      borderRadius: BorderRadius.circular(ZaraiRadius.card),
      clipBehavior: Clip.antiAlias,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (title != null || subtitle != null)
            Padding(
              padding: EdgeInsetsDirectional.fromSTEB(18.w, 16.h, 18.w, 6.h),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  if (title != null) Text(title!, style: ZType.h2.copyWith(color: onBoard)),
                  if (subtitle != null)
                    Text(subtitle!, style: ZType.caption.copyWith(color: onBoard.withValues(alpha: 0.65))),
                ],
              ),
            ),
          body ?? Column(children: [for (final r in shown) MandiBoardRow(rate: r, showRange: showRange)]),
          ?footer,
        ],
      ),
    );
  }
}

class MandiBoardRow extends StatelessWidget {
  final CropRate rate;
  final bool showRange;
  const MandiBoardRow({super.key, required this.rate, this.showRange = false});

  @override
  Widget build(BuildContext context) {
    const onBoard = MandiBoard.onBoard;
    final faint = onBoard.withValues(alpha: 0.62);
    return Container(
      padding: EdgeInsets.symmetric(horizontal: 18.w, vertical: 10.h),
      decoration: BoxDecoration(border: Border(bottom: BorderSide(color: onBoard.withValues(alpha: 0.14)))),
      child: Row(
        children: [
          Container(
            width: 38.w,
            height: 38.w,
            alignment: Alignment.center,
            decoration: BoxDecoration(color: cropInfo(rate.crop).color, shape: BoxShape.circle),
            child: cropInfo(rate.crop).glyph(20.sp, color: Colors.white),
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
                  style: ZType.h3.copyWith(fontSize: 19.sp, color: onBoard),
                ),
                Text(
                  showRange && rate.availableMaund != null
                      ? context.tr('rate_count', {'n': '${rate.listings}', 'qty': rs(rate.availableMaund!)})
                      : context.tr('board_count', {'n': '${rate.listings}'}),
                  style: ZType.caption.copyWith(color: faint),
                ),
                if (showRange)
                  Text(
                    context.tr('rate_range', {'min': rs(rate.min), 'max': rs(rate.max)}),
                    style: ZType.caption.copyWith(color: faint),
                  ),
              ],
            ),
          ),
          Gap(10.w),
          ZFigure(
            value: rs(rate.avg),
            unit: context.tr('per_maund_short'),
            size: 36,
            color: ZaraiColors.sarson,
            unitColor: faint,
            align: CrossAxisAlignment.end,
          ),
        ],
      ),
    );
  }
}
