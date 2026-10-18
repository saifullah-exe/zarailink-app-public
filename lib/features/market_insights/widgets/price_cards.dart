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

/// Mandi price trend for one crop over 24 h / 7 / 30 days, Punjab or one
/// district (SDS FR6.1).
class TrendCard extends ConsumerStatefulWidget {
  final String crop;
  const TrendCard({super.key, required this.crop});

  @override
  ConsumerState<TrendCard> createState() => _TrendCardState();
}

class _TrendCardState extends ConsumerState<TrendCard> {
  PricePeriod _period = PricePeriod.week;
  String? _district; // null = all of Punjab

  @override
  void didUpdateWidget(TrendCard old) {
    super.didUpdateWidget(old);
    if (old.crop != widget.crop) _district = null; // that district may not trade the new crop
  }

  @override
  Widget build(BuildContext context) {
    final key = (crop: widget.crop, district: _district, period: _period);
    final trend = ref.watch(priceTrendProvider(key));
    final districts = ref.watch(districtsProvider(widget.crop)).valueOrNull ?? const <String>[];
    final crop = context.trValue(widget.crop);

    return InsightCard(
      icon: ZIcons.chart,
      title: context.tr('mi_trend_title'),
      subtitle: context.tr('mi_trend_sub'),
      children: [
        ZChoiceChips<PricePeriod>(
          options: PricePeriod.values,
          selected: _period,
          labelOf: (p) => periodLabel(context, p),
          onSelected: (p) => setState(() => _period = p),
        ),
        Gap(12.h),
        ZDropdown<String?>(
          key: ValueKey('district-${widget.crop}-${districts.length}'),
          label: context.tr('mi_region'),
          value: districts.contains(_district) ? _district : null,
          icon: ZIcons.location,
          items: [null, ...districts],
          itemLabel: (d) => d == null ? context.tr('mi_all_punjab') : context.trValue(d),
          onChanged: (d) => setState(() => _district = d),
        ),
        Gap(14.h),
        trend.when(
          skipLoadingOnRefresh: true,
          loading: () => const InsightPlaceholder(height: 230),
          error: (e, _) => InsightPlaceholder(
            error: describeError(e).message,
            onRetry: () => ref.invalidate(priceTrendProvider(key)),
          ),
          data: (t) {
            final latest = t.latest;
            if (latest == null) {
              return InsightPlaceholder(empty: context.tr('mi_trend_empty', {'crop': crop}));
            }
            return Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                if (t.isStale) StaleNote(asOf: t.dataAsOf),
                Row(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    Expanded(
                      child: ZFigure(
                        value: '${context.tr('rs')} ${rs(latest.median)}',
                        unit: context.tr('mi_median_unit', {'region': context.trValue(t.region)}),
                        size: 30,
                      ),
                    ),
                    if (t.changePct != null) _ChangePill(pct: t.changePct!, period: periodLabel(context, _period)),
                  ],
                ),
                Gap(14.h),
                PriceChart(
                  history: [
                    for (final p in t.points) ChartPoint(p.date, p.median, low: p.min, high: p.max),
                  ],
                  historyLabel: context.tr('mi_mandi_price'),
                  semanticLabel: context.tr('mi_trend_semantic', {
                    'crop': crop,
                    'from': rs(t.points.first.median),
                    'to': rs(latest.median),
                    'period': periodLabel(context, _period),
                  }),
                  describe: (p, {required forecast}) => context.tr('mi_reading', {
                    'date': dayText(context, p.date),
                    'price': rs(p.value),
                    'low': rs(p.low ?? p.value),
                    'high': rs(p.high ?? p.value),
                  }),
                ),
                Gap(8.h),
                Text(
                  context.tr('mi_trend_foot', {
                    'date': dayText(context, t.dataAsOf ?? latest.date),
                    'n': '${latest.markets}',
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

/// Price change over the period, with an arrow so it is not colour alone.
class _ChangePill extends StatelessWidget {
  final double pct;
  final String period;
  const _ChangePill({required this.pct, required this.period});

  @override
  Widget build(BuildContext context) {
    final flat = pct.abs() < 0.05;
    return Semantics(
      label: context.tr('mi_change_semantic', {'pct': pctText(pct), 'period': period}),
      excludeSemantics: true,
      child: ZStatusPill(
        label: pctText(pct),
        tone: flat ? ZTone.neutral : (pct > 0 ? ZTone.good : ZTone.bad),
        icon: flat ? null : (pct > 0 ? ZIcons.trendUp : ZIcons.trendDown),
      ),
    );
  }
}

/// Up to three districts side by side for one crop (SDS FR6.3). A district
/// with fewer than 5 prices says "Insufficient data" instead of a price.
class CompareCard extends ConsumerStatefulWidget {
  final String crop;
  const CompareCard({super.key, required this.crop});

  @override
  ConsumerState<CompareCard> createState() => _CompareCardState();
}

class _CompareCardState extends ConsumerState<CompareCard> {
  static const _max = 3;
  PricePeriod _period = PricePeriod.month;
  List<String>? _picked; // null = the three busiest districts

  @override
  void didUpdateWidget(CompareCard old) {
    super.didUpdateWidget(old);
    if (old.crop != widget.crop) _picked = null;
  }

  void _toggle(String d, List<String> current) {
    final next = [...current];
    if (next.contains(d)) {
      if (next.length == 1) return; // keep at least one
      next.remove(d);
    } else {
      if (next.length >= _max) {
        showZSnack(context, context.tr('mi_compare_max'));
        return;
      }
      next.add(d);
    }
    setState(() => _picked = next);
  }

  @override
  Widget build(BuildContext context) {
    final districts = ref.watch(districtsProvider(widget.crop));
    return InsightCard(
      icon: ZIcons.bars,
      title: context.tr('mi_compare_title'),
      subtitle: context.tr('mi_compare_sub'),
      children: [
        districts.when(
          skipLoadingOnRefresh: true,
          loading: () => const InsightPlaceholder(height: 160),
          error: (e, _) => InsightPlaceholder(
            error: describeError(e).message,
            onRetry: () => ref.invalidate(districtsProvider(widget.crop)),
          ),
          data: (all) {
            if (all.isEmpty) {
              return InsightPlaceholder(empty: context.tr('mi_compare_none', {'crop': context.trValue(widget.crop)}));
            }
            final picked = (_picked ?? all.take(_max).toList()).where(all.contains).toList();
            if (picked.isEmpty) picked.add(all.first);
            return Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                ZChoiceChips<PricePeriod>(
                  options: const [PricePeriod.week, PricePeriod.month],
                  selected: _period,
                  labelOf: (p) => periodLabel(context, p),
                  onSelected: (p) => setState(() => _period = p),
                ),
                Gap(10.h),
                Text(context.tr('mi_compare_pick'), style: ZType.label),
                Gap(6.h),
                Wrap(
                  spacing: 6.w,
                  runSpacing: 6.h,
                  children: [
                    for (final d in all.take(15))
                      FilterChip(
                        label: Text(context.trValue(d)),
                        selected: picked.contains(d),
                        onSelected: (_) => _toggle(d, picked),
                        showCheckmark: true,
                        checkmarkColor: Colors.white,
                        selectedColor: ZaraiColors.nehar,
                        labelStyle: ZType.caption.copyWith(
                          color: picked.contains(d) ? Colors.white : ZaraiColors.ink,
                          fontWeight: FontWeight.w600,
                        ),
                        side: BorderSide(color: picked.contains(d) ? ZaraiColors.nehar : ZaraiColors.rule),
                        shape: const StadiumBorder(),
                      ),
                  ],
                ),
                Gap(14.h),
                _CompareBars(
                  key: ValueKey(picked.join(',')),
                  crop: widget.crop,
                  regions: picked,
                  period: _period,
                ),
              ],
            );
          },
        ),
      ],
    );
  }
}

class _CompareBars extends ConsumerWidget {
  final String crop;
  final List<String> regions;
  final PricePeriod period;
  const _CompareBars({super.key, required this.crop, required this.regions, required this.period});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final key = (crop: crop, regions: regions.join(','), period: period);
    return ref.watch(priceCompareProvider(key)).when(
          skipLoadingOnRefresh: true,
          loading: () => InsightPlaceholder(height: 44.h * regions.length),
          error: (e, _) => InsightPlaceholder(
            error: describeError(e).message,
            onRetry: () => ref.invalidate(priceCompareProvider(key)),
          ),
          data: (c) {
            final top = c.regions.fold<double>(0, (m, r) => (r.median ?? 0) > m ? r.median! : m);
            return Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                for (final r in c.regions) _CompareRow(region: r, top: top),
                Gap(6.h),
                Text(
                  context.tr('mi_compare_foot', {'period': periodLabel(context, period), 'date': dayText(context, c.dataAsOf)}),
                  style: ZType.caption,
                ),
              ],
            );
          },
        );
  }
}

/// One district: its median as a bar from a shared zero, the value at the tip.
class _CompareRow extends StatelessWidget {
  final RegionPrice region;
  final double top;
  const _CompareRow({required this.region, required this.top});

  @override
  Widget build(BuildContext context) {
    final name = context.trValue(region.region);
    return Padding(
      padding: EdgeInsets.symmetric(vertical: 6.h),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(name, maxLines: 1, overflow: TextOverflow.ellipsis, style: ZType.label),
          Gap(4.h),
          if (region.insufficient || region.median == null)
            Align(
              alignment: AlignmentDirectional.centerStart,
              child: ZStatusPill(label: context.tr('mi_insufficient'), icon: ZIcons.info),
            )
          else
            Semantics(
              label: '$name: ${context.tr('rs_amount', {'amount': rs(region.median!)})}',
              excludeSemantics: true,
              child: Directionality(
                textDirection: TextDirection.ltr,
                child: LayoutBuilder(
                  builder: (context, box) {
                    final labelW = 74.w;
                    final barW = ((box.maxWidth - labelW) * (top <= 0 ? 0 : region.median! / top)).clamp(4.0, box.maxWidth);
                    return Row(
                      children: [
                        Container(
                          width: barW,
                          height: 14,
                          decoration: const BoxDecoration(
                            color: PriceChart.historyColor,
                            borderRadius: BorderRadius.horizontal(right: Radius.circular(4)),
                          ),
                        ),
                        Gap(6.w),
                        Flexible(
                          child: Text(
                            rs(region.median!),
                            maxLines: 1,
                            style: ZType.caption.copyWith(color: ZaraiColors.ink, fontWeight: FontWeight.w600),
                          ),
                        ),
                      ],
                    );
                  },
                ),
              ),
            ),
        ],
      ),
    );
  }
}
