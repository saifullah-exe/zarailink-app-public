import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:intl/intl.dart' show DateFormat;

import '../../../shared/widgets/widgets.dart';
import '../../marketplace/widgets/market_widgets.dart' show rs;

/// One day on a price chart: [value] with an optional [low]–[high] band
/// (the day's market range, or a forecast's confidence interval).
class ChartPoint {
  final DateTime date;
  final double value;
  final double? low, high;
  const ChartPoint(this.date, this.value, {this.low, this.high});
}

/// Price over time in PKR per maund (SDS FR6.1, FR7.1): date on the x axis,
/// price on the y axis, the band as a 10% wash, and an optional forecast
/// continuing as a dashed line. Touch or drag to read any day; the reading
/// is written above the chart. Validated pair: green #0E8A5F history, amber
/// #B54708 forecast (dataviz checker, light surface).
class PriceChart extends StatefulWidget {
  final List<ChartPoint> history;
  final List<ChartPoint> forecast;
  final String historyLabel;
  final String? forecastLabel;

  /// The reading shown above the chart for the touched day.
  final String Function(ChartPoint p, {required bool forecast}) describe;
  final String semanticLabel;
  final double height;

  const PriceChart({
    super.key,
    required this.history,
    this.forecast = const [],
    required this.historyLabel,
    this.forecastLabel,
    required this.describe,
    required this.semanticLabel,
    this.height = 180,
  });

  static const historyColor = Color(0xFF0E8A5F);
  static const forecastColor = Color(0xFFB54708);

  @override
  State<PriceChart> createState() => _PriceChartState();
}

class _PriceChartState extends State<PriceChart> {
  int? _touched; // index into history + forecast

  List<ChartPoint> get _all => [...widget.history, ...widget.forecast];

  @override
  void didUpdateWidget(PriceChart old) {
    super.didUpdateWidget(old);
    if (old.history != widget.history || old.forecast != widget.forecast) _touched = null;
  }

  void _touch(Offset local, double width) {
    final all = _all;
    if (all.isEmpty) return;
    final geo = _ChartGeometry(all, Size(width, widget.height));
    var best = 0;
    var bestDx = double.infinity;
    for (var i = 0; i < all.length; i++) {
      final dx = (geo.x(all[i].date) - local.dx).abs();
      if (dx < bestDx) {
        bestDx = dx;
        best = i;
      }
    }
    if (best != _touched) setState(() => _touched = best);
  }

  @override
  Widget build(BuildContext context) {
    final all = _all;
    if (all.isEmpty) return const SizedBox.shrink();
    // Default reading: the latest real price.
    final index = (_touched ?? (widget.history.isEmpty ? 0 : widget.history.length - 1)).clamp(0, all.length - 1);
    final isForecast = index >= widget.history.length;
    final lang = Localizations.localeOf(context).languageCode;

    return Semantics(
      label: widget.semanticLabel,
      excludeSemantics: true,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            widget.describe(all[index], forecast: isForecast),
            maxLines: 2,
            style: ZType.caption.copyWith(color: ZaraiColors.ink, fontWeight: FontWeight.w600),
          ),
          Gap(8.h),
          Directionality(
            // Time runs left to right in both languages.
            textDirection: TextDirection.ltr,
            child: LayoutBuilder(
              builder: (context, box) => GestureDetector(
                behavior: HitTestBehavior.opaque,
                onTapDown: (d) => _touch(d.localPosition, box.maxWidth),
                onHorizontalDragStart: (d) => _touch(d.localPosition, box.maxWidth),
                onHorizontalDragUpdate: (d) => _touch(d.localPosition, box.maxWidth),
                child: CustomPaint(
                  size: Size(box.maxWidth, widget.height),
                  painter: _PricePainter(
                    history: widget.history,
                    forecast: widget.forecast,
                    touched: index,
                    lang: lang,
                    labelStyle: ZType.caption.copyWith(fontSize: 10.5.sp, color: ZaraiColors.matti, height: 1.2),
                  ),
                ),
              ),
            ),
          ),
          if (widget.forecast.isNotEmpty && widget.forecastLabel != null) ...[
            Gap(8.h),
            Wrap(
              spacing: 16.w,
              runSpacing: 4.h,
              children: [
                _LegendKey(color: PriceChart.historyColor, label: widget.historyLabel),
                _LegendKey(color: PriceChart.forecastColor, label: widget.forecastLabel!, dashed: true),
              ],
            ),
          ],
        ],
      ),
    );
  }
}

class _LegendKey extends StatelessWidget {
  final Color color;
  final String label;
  final bool dashed;
  const _LegendKey({required this.color, required this.label, this.dashed = false});

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        SizedBox(width: 18, height: 10, child: CustomPaint(painter: _KeyPainter(color, dashed))),
        Gap(6.w),
        Text(label, style: ZType.caption),
      ],
    );
  }
}

class _KeyPainter extends CustomPainter {
  final Color color;
  final bool dashed;
  const _KeyPainter(this.color, this.dashed);

  @override
  void paint(Canvas canvas, Size size) {
    final p = Paint()
      ..color = color
      ..strokeWidth = 2
      ..strokeCap = StrokeCap.round;
    final y = size.height / 2;
    if (!dashed) {
      canvas.drawLine(Offset(1, y), Offset(size.width - 1, y), p);
    } else {
      canvas.drawLine(Offset(1, y), Offset(7, y), p);
      canvas.drawLine(Offset(11, y), Offset(size.width - 1, y), p);
    }
  }

  @override
  bool shouldRepaint(_KeyPainter old) => old.color != color || old.dashed != dashed;
}

/// Plot area and scales shared by painting and touch.
class _ChartGeometry {
  static const left = 46.0, right = 10.0, top = 8.0, bottom = 22.0;
  final Size size;
  late final double minY, maxY, step;
  late final int t0, t1;

  _ChartGeometry(List<ChartPoint> all, this.size) {
    var lo = double.infinity, hi = -double.infinity;
    for (final p in all) {
      lo = math.min(lo, p.low ?? p.value);
      hi = math.max(hi, p.high ?? p.value);
    }
    if (hi - lo < 1) {
      // a flat line: give it some room
      final pad = math.max(hi.abs() * 0.05, 10);
      lo -= pad;
      hi += pad;
    }
    step = _niceStep((hi - lo) / 3);
    minY = (lo / step).floorToDouble() * step;
    maxY = (hi / step).ceilToDouble() * step;
    t0 = all.first.date.millisecondsSinceEpoch;
    t1 = all.last.date.millisecondsSinceEpoch;
  }

  /// 1, 2 or 5 times a power of ten, so ticks read 4,000 / 4,500 / 5,000.
  static double _niceStep(double raw) {
    if (raw <= 0) return 1;
    final mag = math.pow(10, (math.log(raw) / math.ln10).floor()).toDouble();
    final f = raw / mag;
    return (f <= 1 ? 1 : f <= 2 ? 2 : f <= 5 ? 5 : 10) * mag;
  }

  double get plotW => size.width - left - right;
  double get plotH => size.height - top - bottom;

  double x(DateTime d) {
    if (t1 == t0) return left + plotW / 2;
    return left + (d.millisecondsSinceEpoch - t0) / (t1 - t0) * plotW;
  }

  double y(double v) => top + (1 - (v - minY) / (maxY - minY)) * plotH;
}

class _PricePainter extends CustomPainter {
  final List<ChartPoint> history, forecast;
  final int touched;
  final String lang;
  final TextStyle labelStyle;

  const _PricePainter({
    required this.history,
    required this.forecast,
    required this.touched,
    required this.lang,
    required this.labelStyle,
  });

  static const _grid = Color(0xFFEAECF0);
  static const _surface = Colors.white;

  String _date(DateTime d) {
    try {
      return DateFormat('d MMM', lang).format(d);
    } catch (_) {
      return DateFormat('d MMM').format(d);
    }
  }

  void _text(Canvas canvas, String s, Offset at, {TextAlign align = TextAlign.left}) {
    final tp = TextPainter(text: TextSpan(text: s, style: labelStyle), textDirection: TextDirection.ltr)..layout();
    final dx = switch (align) {
      TextAlign.right => at.dx - tp.width,
      TextAlign.center => at.dx - tp.width / 2,
      _ => at.dx,
    };
    tp.paint(canvas, Offset(dx, at.dy - tp.height / 2));
  }

  Path _line(_ChartGeometry g, List<ChartPoint> pts) {
    final path = Path()..moveTo(g.x(pts.first.date), g.y(pts.first.value));
    for (final p in pts.skip(1)) {
      path.lineTo(g.x(p.date), g.y(p.value));
    }
    return path;
  }

  void _band(Canvas canvas, _ChartGeometry g, List<ChartPoint> pts, Color color) {
    if (pts.length < 2 || pts.every((p) => p.low == null && p.high == null)) return;
    final path = Path()..moveTo(g.x(pts.first.date), g.y(pts.first.high ?? pts.first.value));
    for (final p in pts.skip(1)) {
      path.lineTo(g.x(p.date), g.y(p.high ?? p.value));
    }
    for (final p in pts.reversed) {
      path.lineTo(g.x(p.date), g.y(p.low ?? p.value));
    }
    canvas.drawPath(path..close(), Paint()..color = color.withValues(alpha: 0.12));
  }

  void _dashed(Canvas canvas, Path path, Paint paint) {
    for (final metric in path.computeMetrics()) {
      var d = 0.0;
      while (d < metric.length) {
        canvas.drawPath(metric.extractPath(d, math.min(d + 6, metric.length)), paint);
        d += 10;
      }
    }
  }

  void _dot(Canvas canvas, Offset c, Color color, {double r = 4.5}) {
    canvas.drawCircle(c, r + 2, Paint()..color = _surface);
    canvas.drawCircle(c, r, Paint()..color = color);
  }

  @override
  void paint(Canvas canvas, Size size) {
    final all = [...history, ...forecast];
    final g = _ChartGeometry(all, size);

    // Recessive grid with y labels at clean prices.
    final grid = Paint()
      ..color = _grid
      ..strokeWidth = 1;
    for (var v = g.minY; v <= g.maxY + g.step / 2; v += g.step) {
      final y = g.y(v);
      canvas.drawLine(Offset(_ChartGeometry.left, y), Offset(size.width - _ChartGeometry.right, y), grid);
      _text(canvas, rs(v), Offset(_ChartGeometry.left - 6, y), align: TextAlign.right);
    }

    // x labels: first day, last day, and where the forecast starts.
    final yLabel = size.height - _ChartGeometry.bottom / 2 + 2;
    _text(canvas, _date(all.first.date), Offset(_ChartGeometry.left, yLabel));
    _text(canvas, _date(all.last.date), Offset(size.width - _ChartGeometry.right, yLabel), align: TextAlign.right);
    if (history.isNotEmpty && forecast.isNotEmpty) {
      final x = g.x(history.last.date);
      if (x - _ChartGeometry.left > 60 && size.width - _ChartGeometry.right - x > 60) {
        _text(canvas, _date(history.last.date), Offset(x, yLabel), align: TextAlign.center);
      }
      canvas.drawLine(
        Offset(x, _ChartGeometry.top),
        Offset(x, size.height - _ChartGeometry.bottom),
        Paint()
          ..color = ZaraiColors.matti.withValues(alpha: 0.35)
          ..strokeWidth = 1,
      );
    }

    // Bands under the lines.
    _band(canvas, g, history, PriceChart.historyColor);
    _band(canvas, g, [if (history.isNotEmpty) history.last, ...forecast], PriceChart.forecastColor);

    final stroke = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;
    if (history.length > 1) {
      canvas.drawPath(_line(g, history), stroke..color = PriceChart.historyColor);
    }
    if (forecast.isNotEmpty) {
      _dashed(canvas, _line(g, [if (history.isNotEmpty) history.last, ...forecast]), stroke..color = PriceChart.forecastColor);
    }

    // The touched day: a hairline and a ringed dot.
    final t = all[touched.clamp(0, all.length - 1)];
    final tx = g.x(t.date);
    canvas.drawLine(
      Offset(tx, _ChartGeometry.top),
      Offset(tx, size.height - _ChartGeometry.bottom),
      Paint()
        ..color = ZaraiColors.ink.withValues(alpha: 0.25)
        ..strokeWidth = 1,
    );
    if (history.isNotEmpty) _dot(canvas, Offset(g.x(history.last.date), g.y(history.last.value)), PriceChart.historyColor, r: 4);
    _dot(
      canvas,
      Offset(tx, g.y(t.value)),
      touched >= history.length ? PriceChart.forecastColor : PriceChart.historyColor,
      r: 5,
    );
  }

  @override
  bool shouldRepaint(_PricePainter old) =>
      old.history != history || old.forecast != forecast || old.touched != touched || old.lang != lang;
}
