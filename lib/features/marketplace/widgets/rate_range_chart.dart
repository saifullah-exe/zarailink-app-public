import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';

import '../../../core/constants/crops.dart';
import '../../../core/l10n/app_strings.dart';
import '../../../shared/widgets/widgets.dart';
import '../mandi_rates.dart';
import 'market_widgets.dart';

/// For each crop, where the average asking price sits between its lowest
/// and highest. One hue in two shades (validated with the dataviz
/// checker); every value is also written out, and the board below is the table.
class RateRangeChart extends StatelessWidget {
  final List<CropRate> rates;
  const RateRangeChart({super.key, required this.rates});

  static const rangeColor = Color(0xFF36BF84);
  static const avgColor = Color(0xFF0B7A53);

  @override
  Widget build(BuildContext context) {
    if (rates.isEmpty) return const SizedBox.shrink();
    return ZPanel(
      padding: EdgeInsets.fromLTRB(16.w, 14.h, 16.w, 12.h),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(context.tr('chart_range_title'), style: ZType.h3),
          Text(context.tr('chart_range_sub'), style: ZType.caption),
          Gap(12.h),
          // Prices always read low to high, left to right, in both languages.
          Directionality(
            textDirection: TextDirection.ltr,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [for (final r in rates) _Row(rate: r)],
            ),
          ),
        ],
      ),
    );
  }
}

class _Row extends StatelessWidget {
  final CropRate rate;
  const _Row({required this.rate});

  @override
  Widget build(BuildContext context) {
    final info = cropInfo(rate.crop);
    final name = context.trValue(rate.crop);
    final spoken = '$name: ${context.tr('rate_range', {'min': rs(rate.min), 'max': rs(rate.max)})}, '
        '${context.tr('chart_avg', {'avg': rs(rate.avg)})}';
    return Semantics(
      label: spoken,
      excludeSemantics: true,
      child: Tooltip(
        message: spoken,
        triggerMode: TooltipTriggerMode.tap,
        child: Padding(
          padding: EdgeInsets.symmetric(vertical: 7.h),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  Icon(info.icon, size: 16.sp, color: info.color),
                  Gap(6.w),
                  Expanded(
                    child: Directionality(
                      textDirection: Directionality.of(context),
                      child: Text(name, maxLines: 1, overflow: TextOverflow.ellipsis, style: ZType.label),
                    ),
                  ),
                  Text(
                    context.tr('chart_avg', {'avg': rs(rate.avg)}),
                    style: ZType.caption.copyWith(color: ZaraiColors.ink, fontWeight: FontWeight.w600),
                  ),
                ],
              ),
              Gap(4.h),
              SizedBox(
                height: 16,
                child: CustomPaint(painter: _RangePainter(rate: rate)),
              ),
              Row(
                children: [
                  Text(rs(rate.min), style: ZType.caption.copyWith(fontSize: 11.sp)),
                  const Spacer(),
                  Text(rs(rate.max), style: ZType.caption.copyWith(fontSize: 11.sp)),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// One crop's own low-to-high track (its ends are labelled under it), with
/// the average marked where it falls.
class _RangePainter extends CustomPainter {
  final CropRate rate;
  const _RangePainter({required this.rate});

  @override
  void paint(Canvas canvas, Size size) {
    final cy = size.height / 2;
    canvas.drawRRect(
      RRect.fromLTRBR(0, cy - 5, size.width, cy + 5, const Radius.circular(4)),
      Paint()..color = RateRangeChart.rangeColor,
    );
    final span = rate.max - rate.min;
    final t = span <= 0 ? 0.5 : ((rate.avg - rate.min) / span).clamp(0.0, 1.0);
    final ax = (8 + t * (size.width - 16)).toDouble();
    canvas.drawCircle(Offset(ax, cy), 8, Paint()..color = Colors.white);
    canvas.drawCircle(Offset(ax, cy), 6, Paint()..color = RateRangeChart.avgColor);
  }

  @override
  bool shouldRepaint(_RangePainter old) => old.rate != rate;
}
