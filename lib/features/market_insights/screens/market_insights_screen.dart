import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';

import '../../../core/l10n/app_strings.dart';
import '../../../core/voice/voice_service.dart';
import '../../../shared/widgets/widgets.dart';
import '../../marketplace/mandi_rates.dart';
import '../../marketplace/widgets/mandi_board.dart';
import '../../marketplace/widgets/rate_range_chart.dart';
import '../models/insight_models.dart';
import '../providers/insights_providers.dart';
import '../widgets/demand_map.dart';
import '../widgets/forecast_cards.dart';
import '../widgets/insight_common.dart';
import '../widgets/price_cards.dart';
import '../widgets/report_sheet.dart';

/// Market Insights & Forecasting (SDS Modules 6 + 7) for farmers and buyers.
/// One crop at a time, in three tabs:
/// - Prices: AMIS mandi trend, district comparison, ZaraiLink listings,
///   CSV report (FR6.1, 6.3, 6.5, 6.4)
/// - Forecast: buy/sell advice, week/month forecast with its range, price
///   risk (FR7.2, 7.1, 7.4)
/// - Demand: listings and buyer interest per district on a map (FR6.2, 7.3)
class MarketInsightsScreen extends ConsumerStatefulWidget {
  final InsightsSide side;

  /// An AMIS crop, or any crop name the app uses ('wheat', 'Rice').
  final String? crop;

  /// The crop asked for by voice: its price is spoken once it loads.
  final String? spokenCrop;
  final int initialTab;

  const MarketInsightsScreen({
    super.key,
    this.side = InsightsSide.farmer,
    this.crop,
    this.spokenCrop,
    this.initialTab = 0,
  });

  @override
  ConsumerState<MarketInsightsScreen> createState() => _MarketInsightsScreenState();
}

class _MarketInsightsScreenState extends ConsumerState<MarketInsightsScreen> {
  late String _crop = amisCropFor(widget.spokenCrop ?? widget.crop ?? '') ?? 'Wheat';

  @override
  void initState() {
    super.initState();
    final spoken = widget.spokenCrop;
    if (spoken != null) WidgetsBinding.instance.addPostFrameCallback((_) => _speakRate(spoken));
  }

  /// Spoken analysis for "گندم کا ریٹ": mandi price, this week's change,
  /// ZaraiLink asking price, 7-day forecast and the sell/buy advice. Whatever
  /// fails to load is left out; crops AMIS doesn't report get the listings only.
  Future<void> _speakRate(String spoken) async {
    final voice = ref.read(voiceServiceProvider);
    final amis = amisCropFor(spoken);
    final listingCrop = spoken[0].toUpperCase() + spoken.substring(1);
    Future<T?> orNull<T>(Future<T> f) => f.then<T?>((v) => v, onError: (_) => null);
    // started together: the farmer is waiting on the slowest one, not the sum
    final trendF = amis == null
        ? null
        : orNull(ref.read(priceTrendProvider((crop: amis, district: null, period: PricePeriod.week)).future));
    final adviceF = amis == null ? null : orNull(ref.read(adviceProvider(amis).future));
    final ratesF = orNull(ref.read(mandiRatesProvider.future));
    final trend = await trendF, advice = await adviceF, rates = await ratesF;
    if (!mounted) return;

    String rs(double v) => v.toStringAsFixed(0);
    final name = context.trValue(amis ?? listingCrop);
    final p = trend?.latest;
    final r = rates == null ? null : rateFor(rates, spoken);
    final change = trend?.changePct;
    final week = advice?.predictedPrice7d;
    final buyer = widget.side == InsightsSide.buyer;
    final text = [
      if (p != null) context.tr('mi_rate_spoken', {'crop': name, 'price': rs(p.median)}),
      if (p != null && change != null)
        context.tr(change.abs() < 1 ? 'mi_trend_flat' : (change > 0 ? 'mi_trend_up' : 'mi_trend_down'),
            {'pct': rs(change.abs())}),
      if (r != null)
        p == null
            ? context.tr('rate_spoken', {'crop': name, 'avg': rs(r.avg), 'n': '${r.listings}'})
            : context.tr('mi_asking_spoken', {'avg': rs(r.avg), 'n': '${r.listings}'})
      else if (p == null)
        context.tr('rate_none', {'crop': name}),
      if (week != null) context.tr('mi_week_spoken', {'price': rs(week)}),
      if (advice != null)
        context.tr(buyer
            ? switch (advice.buyerSignal) {
                BuyerSignal.buyNow => 'mi_sig_buy_now',
                BuyerSignal.wait => 'mi_sig_wait',
                BuyerSignal.neutral => 'mi_sig_neutral',
              }
            : switch (advice.sellerSignal) {
                SellerSignal.hold => 'mi_sig_hold',
                SellerSignal.sellNow => 'mi_sig_sell_now',
                SellerSignal.neutral => 'mi_sig_neutral',
              }),
    ].join(' ');
    unawaited(speakAloud(voice, text));
  }

  Future<void> _refresh() async {
    refreshInsights(ref.invalidate);
    ref.invalidate(mandiRatesProvider);
    // keep the spinner until the headline numbers are back
    await Future.wait([
      ref.read(priceTrendProvider((crop: _crop, district: null, period: PricePeriod.week)).future),
      ref.read(adviceProvider(_crop).future),
    ]).then((_) {}, onError: (_) {});
  }

  @override
  Widget build(BuildContext context) {
    final tabs = ['mi_tab_prices', 'mi_tab_forecast', 'mi_tab_demand'];
    return DefaultTabController(
      length: tabs.length,
      initialIndex: widget.initialTab.clamp(0, tabs.length - 1),
      child: ZScaffold(
        title: context.tr('mi_screen_title'),
        actions: [
          IconButton(
            tooltip: context.tr('mi_report_title'),
            icon: Icon(ZIcons.download, size: 22.sp, color: ZaraiColors.ink),
            onPressed: () => showReportSheet(context, crop: _crop),
          ),
        ],
        body: Column(
          children: [
            _CropStrip(selected: _crop, onSelected: (c) => setState(() => _crop = c)),
            ZPage(
              child: TabBar(
                labelStyle: ZType.label,
                unselectedLabelStyle: ZType.label.copyWith(fontWeight: FontWeight.w500),
                tabs: [for (final t in tabs) Tab(text: context.tr(t))],
              ),
            ),
            Expanded(
              child: TabBarView(
                children: [
                  ZScrollBody(
                    onRefresh: _refresh,
                    children: [
                      TrendCard(crop: _crop),
                      Gap(14.h),
                      CompareCard(crop: _crop),
                      Gap(14.h),
                      const _ListingSummary(),
                      Gap(14.h),
                      _ReportCard(onTap: () => showReportSheet(context, crop: _crop)),
                      Gap(12.h),
                      Text(context.tr('mi_source'), style: ZType.caption),
                    ],
                  ),
                  ZScrollBody(
                    onRefresh: _refresh,
                    children: [
                      AdviceCard(crop: _crop, side: widget.side),
                      Gap(14.h),
                      ForecastCard(crop: _crop),
                      Gap(14.h),
                      RiskCard(crop: _crop),
                      Gap(12.h),
                      Text(context.tr('mi_forecast_source'), style: ZType.caption),
                    ],
                  ),
                  ZScrollBody(
                    onRefresh: _refresh,
                    children: [DemandMapCard(crop: _crop)],
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// The crops AMIS reports, as a row of chips with the crop's picture.
class _CropStrip extends ConsumerWidget {
  final String selected;
  final ValueChanged<String> onSelected;
  const _CropStrip({required this.selected, required this.onSelected});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final loaded = [for (final c in ref.watch(commoditiesProvider).valueOrNull ?? const <Commodity>[]) c.cropType];
    final crops = loaded.isEmpty ? amisCrops : loaded;
    return SizedBox(
      height: 52.h,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        padding: EdgeInsets.symmetric(horizontal: 16.w, vertical: 8.h),
        itemCount: crops.length,
        separatorBuilder: (_, _) => Gap(6.w),
        itemBuilder: (context, i) {
          final c = crops[i];
          final on = c.toLowerCase() == selected.toLowerCase();
          return ChoiceChip(
            avatar: amisCropInfo(c).glyph(16.sp),
            label: Text(context.trValue(c)),
            selected: on,
            onSelected: (_) => onSelected(c),
            showCheckmark: false,
            labelStyle: ZType.label.copyWith(
              color: on ? Colors.white : ZaraiColors.ink,
              fontWeight: on ? FontWeight.w600 : FontWeight.w500,
            ),
            color: WidgetStatePropertyAll(on ? ZaraiColors.nehar : ZaraiColors.surface),
            side: BorderSide(color: on ? ZaraiColors.nehar : ZaraiColors.rule),
            shape: const StadiumBorder(),
          );
        },
      ),
    );
  }
}

/// Asking prices in active ZaraiLink listings, every crop (SDS FR6.5).
class _ListingSummary extends ConsumerWidget {
  const _ListingSummary();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final rates = ref.watch(mandiRatesProvider);
    return InsightCard(
      icon: ZIcons.basket,
      title: context.tr('mi_listings_title'),
      subtitle: context.tr('mi_listings_sub'),
      children: [
        rates.when(
          skipLoadingOnRefresh: true,
          loading: () => const InsightPlaceholder(height: 160),
          error: (e, _) => InsightPlaceholder(
            error: context.tr('board_failed'),
            onRetry: () => ref.invalidate(mandiRatesProvider),
          ),
          data: (l) {
            if (l.isEmpty) return InsightPlaceholder(empty: context.tr('no_listings_found'));
            return Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                RateRangeChart(rates: l),
                Gap(14.h),
                MandiBoard(rates: l, showRange: true),
                Gap(8.h),
                Text(
                  context.tr('mi_listings_total', {
                    'n': '${l.fold<int>(0, (n, r) => n + r.listings)}',
                    'crops': '${l.length}',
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

class _ReportCard extends StatelessWidget {
  final VoidCallback onTap;
  const _ReportCard({required this.onTap});

  @override
  Widget build(BuildContext context) {
    return InsightCard(
      icon: ZIcons.document,
      title: context.tr('mi_report_title'),
      subtitle: context.tr('mi_report_sub'),
      children: [
        ZButton.secondary(label: context.tr('mi_report_open'), icon: ZIcons.download, onPressed: onTap),
      ],
    );
  }
}
