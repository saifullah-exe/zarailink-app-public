import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';

import '../../../core/errors/app_error.dart';
import '../../../core/l10n/app_strings.dart';
import '../../../shared/widgets/widgets.dart';
import '../../marketplace/widgets/market_widgets.dart' show rs;
import '../models/insight_models.dart';
import '../providers/insights_providers.dart';
import 'insight_common.dart';
import 'price_chart.dart';

/// Buy / sell / hold advice for one crop (SDS FR7.2): the farmer's signal or
/// the buyer's, why, and which days of prices it is based on.
class AdviceCard extends ConsumerWidget {
  final String crop;
  final InsightsSide side;
  const AdviceCard({super.key, required this.crop, required this.side});

  static const _onBoard = ZaraiColors.chuna;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final advice = ref.watch(adviceProvider(crop));
    final faint = _onBoard.withValues(alpha: 0.72);
    Widget body(Widget child) => Material(
          color: ZaraiColors.board,
          borderRadius: BorderRadius.circular(ZaraiRadius.card),
          clipBehavior: Clip.antiAlias,
          child: Padding(padding: EdgeInsets.fromLTRB(18.w, 16.h, 18.w, 18.h), child: child),
        );
    Widget note(String text, {VoidCallback? onRetry}) => body(Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _Eyebrow(text: context.tr('mi_advice_eyebrow'), color: ZaraiColors.sarson),
            Gap(8.h),
            Text(text, style: ZType.bodySm.copyWith(color: _onBoard)),
            if (onRetry != null)
              TextButton(
                onPressed: onRetry,
                style: TextButton.styleFrom(foregroundColor: ZaraiColors.sarson, padding: EdgeInsets.zero),
                child: Text(context.tr('retry')),
              ),
          ],
        ));

    return advice.when(
      skipLoadingOnRefresh: true,
      loading: () => body(const SizedBox(height: 120, child: Center(child: ZDots(color: ZaraiColors.sarson, size: 8)))),
      error: (e, _) => note(describeError(e).message, onRetry: () => ref.invalidate(adviceProvider(crop))),
      data: (a) {
        if (a == null) return note(context.tr('mi_no_forecast', {'crop': context.trValue(crop)}));
        final (key, icon) = side == InsightsSide.farmer
            ? switch (a.sellerSignal) {
                SellerSignal.hold => ('mi_sig_hold', ZIcons.trendUp),
                SellerSignal.sellNow => ('mi_sig_sell_now', ZIcons.trendDown),
                SellerSignal.neutral => ('mi_sig_neutral', ZIcons.chart),
              }
            : switch (a.buyerSignal) {
                BuyerSignal.buyNow => ('mi_sig_buy_now', ZIcons.trendUp),
                BuyerSignal.wait => ('mi_sig_wait', ZIcons.trendDown),
                BuyerSignal.neutral => ('mi_sig_neutral', ZIcons.chart),
              };
        final english = Localizations.localeOf(context).languageCode == 'en';
        final change = a.changePct7d;
        return body(Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                Expanded(child: _Eyebrow(text: context.tr('mi_advice_eyebrow'), color: ZaraiColors.sarson)),
                ZStatusPill(
                  label: context.tr(side == InsightsSide.farmer ? 'mi_for_sellers' : 'mi_for_buyers'),
                  tone: ZTone.warn,
                ),
              ],
            ),
            Gap(10.h),
            Row(
              children: [
                Icon(icon, color: ZaraiColors.sarson, size: 28.sp),
                Gap(10.w),
                Expanded(child: Text(context.tr(key), style: ZType.h2.copyWith(color: _onBoard))),
              ],
            ),
            Gap(6.h),
            Text(context.tr('${key}_why'), style: ZType.bodySm.copyWith(color: faint)),
            if (a.currentPrice != null && a.predictedPrice7d != null) ...[
              Gap(14.h),
              Container(
                padding: EdgeInsets.symmetric(horizontal: 14.w, vertical: 12.h),
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: 0.07),
                  borderRadius: BorderRadius.circular(ZaraiRadius.small),
                  border: Border.all(color: Colors.white.withValues(alpha: 0.12)),
                ),
                child: Row(
                  children: [
                    Expanded(
                      child: _BoardFigure(label: context.tr('mi_now'), value: rs(a.currentPrice!)),
                    ),
                    Icon(ZIcons.chevronForward, color: faint, size: 20.sp),
                    Gap(8.w),
                    Expanded(
                      child: _BoardFigure(label: context.tr('mi_in_7_days'), value: rs(a.predictedPrice7d!)),
                    ),
                    if (change != null)
                      Text(
                        pctText(change),
                        textDirection: TextDirection.ltr,
                        style: ZType.label.copyWith(color: ZaraiColors.sarson),
                      ),
                  ],
                ),
              ),
            ],
            if (english && a.rationale.isNotEmpty) ...[
              Gap(12.h),
              Text(a.rationale, style: ZType.caption.copyWith(color: faint)),
            ],
            Gap(10.h),
            Text(
              context.tr('mi_based_on', {'from': dayText(context, a.dataFrom), 'to': dayText(context, a.dataTo)}),
              style: ZType.caption.copyWith(color: faint),
            ),
            if (a.isStale) ...[
              Gap(10.h),
              ZBanner(
                message: english && a.warning != null
                    ? a.warning!
                    : context.tr('mi_stale', {'date': dayText(context, a.dataTo ?? a.generatedAt)}),
                tone: ZTone.warn,
                icon: ZIcons.clock,
              ),
            ],
            Gap(8.h),
            Text(context.tr('mi_advice_disclaimer'), style: ZType.caption.copyWith(color: faint, fontSize: 11.sp)),
          ],
        ));
      },
    );
  }
}

class _Eyebrow extends StatelessWidget {
  final String text;
  final Color color;
  const _Eyebrow({required this.text, required this.color});

  @override
  Widget build(BuildContext context) => Row(
        children: [
          Icon(ZIcons.clean, color: color, size: 16.sp),
          Gap(6.w),
          Flexible(child: Text(text, style: ZType.label.copyWith(color: color))),
        ],
      );
}

class _BoardFigure extends StatelessWidget {
  final String label, value;
  const _BoardFigure({required this.label, required this.value});

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label, style: ZType.caption.copyWith(color: ZaraiColors.chuna.withValues(alpha: 0.72))),
        ZFigure(value: '${context.tr('rs')} $value', size: 22, color: ZaraiColors.chuna),
      ],
    );
  }
}

/// Next week and next month with their confidence range, and the last 30
/// days of prices running into the 30-day forecast (SDS FR7.1).
class ForecastCard extends ConsumerWidget {
  final String crop;
  const ForecastCard({super.key, required this.crop});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final forecast = ref.watch(forecastProvider(crop));
    final history = ref.watch(priceTrendProvider((crop: crop, district: null, period: PricePeriod.month))).valueOrNull;

    return InsightCard(
      icon: ZIcons.clean,
      title: context.tr('mi_forecast_title'),
      subtitle: context.tr('mi_forecast_sub'),
      children: [
        forecast.when(
          skipLoadingOnRefresh: true,
          loading: () => const InsightPlaceholder(height: 260),
          error: (e, _) => InsightPlaceholder(
            error: describeError(e).message,
            onRetry: () => ref.invalidate(forecastProvider(crop)),
          ),
          data: (f) {
            if (f == null || f.points.isEmpty) {
              return InsightPlaceholder(empty: context.tr('mi_no_forecast', {'crop': context.trValue(crop)}));
            }
            final conf = '${(f.confidence * 100).round()}%';
            final past = [
              for (final p in history?.points ?? const <PricePoint>[])
                if (f.basedOnDataUntil == null || !p.date.isAfter(f.basedOnDataUntil!)) ChartPoint(p.date, p.median),
            ];
            return Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                if (f.isStale) StaleNote(asOf: f.basedOnDataUntil, warning: f.warning),
                IntrinsicHeight(
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Expanded(child: _ForecastTile(label: context.tr('mi_next_week'), point: f.nextWeek)),
                      Gap(10.w),
                      Expanded(child: _ForecastTile(label: context.tr('mi_next_month'), point: f.nextMonth)),
                    ],
                  ),
                ),
                Gap(8.h),
                Text(context.tr('mi_range_note', {'conf': conf}), style: ZType.caption),
                Gap(14.h),
                PriceChart(
                  history: past,
                  forecast: [for (final p in f.points) ChartPoint(p.date, p.mean, low: p.low, high: p.high)],
                  historyLabel: context.tr('mi_mandi_price'),
                  forecastLabel: context.tr('mi_forecast_band', {'conf': conf}),
                  semanticLabel: context.tr('mi_forecast_semantic', {
                    'crop': context.trValue(crop),
                    'week': rs(f.nextWeek?.mean ?? 0),
                    'month': rs(f.nextMonth?.mean ?? 0),
                  }),
                  describe: (p, {required forecast}) => forecast
                      ? context.tr('mi_reading_forecast', {
                          'date': dayText(context, p.date),
                          'price': rs(p.value),
                          'low': rs(p.low ?? p.value),
                          'high': rs(p.high ?? p.value),
                        })
                      : context.tr('mi_reading_past', {'date': dayText(context, p.date), 'price': rs(p.value)}),
                ),
                Gap(8.h),
                Text(
                  context.tr('mi_forecast_foot', {
                    'date': dayText(context, f.basedOnDataUntil),
                    'model': f.modelVersion.isEmpty ? '–' : f.modelVersion,
                  }),
                  style: ZType.caption,
                ),
              ],
            );
          },
        ),
      ],
    );
  }
}

class _ForecastTile extends StatelessWidget {
  final String label;
  final ForecastPoint? point;
  const _ForecastTile({required this.label, required this.point});

  @override
  Widget build(BuildContext context) {
    final p = point;
    return Container(
      padding: EdgeInsets.all(12.w),
      decoration: BoxDecoration(color: ZaraiColors.chuna, borderRadius: BorderRadius.circular(ZaraiRadius.small)),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(label, style: ZType.caption),
          Gap(2.h),
          ZFigure(value: p == null ? '–' : '${context.tr('rs')} ${rs(p.mean)}', size: 22),
          if (p != null)
            Text(
              context.tr('mi_between', {'low': rs(p.low), 'high': rs(p.high)}),
              style: ZType.caption.copyWith(color: ZaraiColors.ink),
            ),
          if (p != null) Text(dayText(context, p.date), style: ZType.caption.copyWith(fontSize: 11.sp)),
        ],
      ),
    );
  }
}

/// How much the price has been swinging (SDS FR7.4): low (<10% 30-day
/// volatility), medium (10–25%) or high (>25%), and what drives it.
class RiskCard extends ConsumerWidget {
  final String crop;
  const RiskCard({super.key, required this.crop});

  static (ZTone, IconData) look(RiskLevel l) => switch (l) {
        RiskLevel.low => (ZTone.good, ZIcons.ok),
        RiskLevel.medium => (ZTone.warn, ZIcons.warning),
        RiskLevel.high => (ZTone.bad, ZIcons.error),
      };

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final risk = ref.watch(riskProvider(crop));
    return InsightCard(
      icon: ZIcons.warning,
      title: context.tr('mi_risk_title'),
      subtitle: context.tr('mi_risk_sub'),
      children: [
        risk.when(
          skipLoadingOnRefresh: true,
          loading: () => const InsightPlaceholder(height: 140),
          error: (e, _) => InsightPlaceholder(
            error: describeError(e).message,
            onRetry: () => ref.invalidate(riskProvider(crop)),
          ),
          data: (r) {
            if (r.insufficient || r.level == null) {
              return InsightPlaceholder(empty: context.tr('mi_risk_insufficient', {'n': '${r.dataPoints}'}));
            }
            final level = r.level!;
            final (tone, icon) = look(level);
            final english = Localizations.localeOf(context).languageCode == 'en';
            return Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  children: [
                    ZStatusPill(label: context.tr('mi_risk_${level.name}'), tone: tone, icon: icon),
                    const Spacer(),
                    if (r.volatilityPct != null)
                      ZFigure(
                        value: '${r.volatilityPct!.toStringAsFixed(1)}%',
                        unit: context.tr('mi_volatility'),
                        size: 24,
                        align: CrossAxisAlignment.end,
                      ),
                  ],
                ),
                Gap(12.h),
                if (r.volatilityPct != null) _RiskMeter(volatility: r.volatilityPct!),
                Gap(12.h),
                Text(context.tr('mi_risk_${level.name}_why'), style: ZType.bodySm.copyWith(color: ZaraiColors.ink)),
                if (r.factors.isNotEmpty) ...[
                  Gap(10.h),
                  Text(context.tr('mi_risk_factors'), style: ZType.label),
                  Gap(4.h),
                  for (final f in r.factors)
                    Padding(
                      padding: EdgeInsets.only(top: 4.h),
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Padding(
                            padding: EdgeInsets.only(top: 7.h),
                            child: Container(width: 5, height: 5, decoration: const BoxDecoration(color: ZaraiColors.matti, shape: BoxShape.circle)),
                          ),
                          Gap(8.w),
                          // The server writes factors in English.
                          Expanded(child: Text(f, textDirection: textDirOf(f), style: ZType.bodySm)),
                        ],
                      ),
                    ),
                ],
                if (english && r.message != null && r.message!.isNotEmpty) ...[
                  Gap(8.h),
                  Text(r.message!, style: ZType.caption),
                ],
              ],
            );
          },
        ),
      ],
    );
  }
}

/// Low | medium | high bands on one track, with a marker at this crop's
/// volatility. Bands carry words under them, not colour alone.
class _RiskMeter extends StatelessWidget {
  final double volatility;
  const _RiskMeter({required this.volatility});

  static const _cap = 40.0; // the track ends at 40%

  @override
  Widget build(BuildContext context) {
    final t = (volatility / _cap).clamp(0.0, 1.0);
    return Directionality(
      textDirection: TextDirection.ltr,
      child: Column(
        children: [
          LayoutBuilder(
            builder: (context, box) {
              final w = box.maxWidth;
              Widget band(double from, double to, ZTone tone) => Positioned(
                    left: w * from / _cap + (from == 0 ? 0 : 1),
                    width: w * (to - from) / _cap - (from == 0 || to == _cap ? 1 : 2),
                    top: 6,
                    height: 8,
                    child: DecoratedBox(
                      decoration: BoxDecoration(color: tone.ink.withValues(alpha: 0.85), borderRadius: BorderRadius.circular(4)),
                    ),
                  );
              return SizedBox(
                height: 20,
                child: Stack(
                  clipBehavior: Clip.none,
                  children: [
                    band(0, 10, ZTone.good),
                    band(10, 25, ZTone.warn),
                    band(25, _cap, ZTone.bad),
                    Positioned(
                      left: (w * t - 8).clamp(0.0, w - 16),
                      top: 2,
                      child: Container(
                        width: 16,
                        height: 16,
                        decoration: BoxDecoration(
                          color: ZaraiColors.ink,
                          shape: BoxShape.circle,
                          border: Border.all(color: Colors.white, width: 2),
                        ),
                      ),
                    ),
                  ],
                ),
              );
            },
          ),
          Gap(4.h),
          // Labels sit under their bands, so they follow the track's left-to-right order.
          Row(
            children: [
              Expanded(flex: 10, child: Text(context.tr('mi_risk_low'), style: ZType.caption.copyWith(fontSize: 11.sp))),
              Expanded(flex: 15, child: Text(context.tr('mi_risk_medium'), textAlign: TextAlign.center, style: ZType.caption.copyWith(fontSize: 11.sp))),
              Expanded(flex: 15, child: Text(context.tr('mi_risk_high'), textAlign: TextAlign.right, style: ZType.caption.copyWith(fontSize: 11.sp))),
            ],
          ),
        ],
      ),
    );
  }
}
