import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';

import 'package:zarailink_app/core/l10n/app_strings.dart';
import 'package:zarailink_app/features/profile/providers/account_provider.dart';
import 'package:zarailink_app/shared/widgets/widgets.dart';

import '../mandi_rates.dart';
import '../models/negotiation_models.dart';
import '../providers/marketplace_providers.dart';
import '../screens/BuyDetails.dart';
import '../../market_insights/screens/market_insights_screen.dart';
import '../../market_insights/widgets/insight_common.dart' show InsightsSide;
import '../widgets/mandi_board.dart';
import '../widgets/market_widgets.dart';

/// Buyer dashboard → Home: greeting, buying at a glance, today's rates and
/// listings worth a look.
class HomePage extends ConsumerWidget {
  const HomePage({super.key});

  Future<void> _refresh(WidgetRef ref) async {
    ref.invalidate(myOrdersProvider);
    ref.invalidate(myThreadsProvider);
    ref.invalidate(mandiRatesProvider);
    await ref.refresh(marketListingsProvider.future).then((_) {}, onError: (_) {});
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final hour = DateTime.now().hour;
    final greeting = context.tr(hour < 12 ? 'good_morning' : (hour < 17 ? 'good_afternoon' : 'good_evening'));
    final name = ref.watch(accountProvider).valueOrNull?.name?.split(' ').first ?? '';

    return Material(
      color: ZaraiColors.chuna,
      child: ZScrollBody(
        onRefresh: () => _refresh(ref),
        children: [
          ZHeroCard(
            child: Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(greeting, style: ZType.bodySm.copyWith(color: ZHeroCard.onHeroMuted)),
                      Text(
                        name.isEmpty ? context.tr('buyer') : name,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: ZType.h1.copyWith(color: ZHeroCard.onHero),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          Gap(16.h),
          const _Stats(),
          Gap(24.h),
          _Rates(onAll: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const MarketInsightsScreen(side: InsightsSide.buyer)))),
          Gap(24.h),
          ZSectionHeader(title: context.tr('recommended')),
          const _Recommended(),
        ],
      ),
    );
  }
}

class _Stats extends ConsumerWidget {
  const _Stats();

  /// 1,250,000 -> "1.3M", 45,000 -> "45K".
  String _compact(double v) {
    if (v >= 1000000) return '${(v / 1000000).toStringAsFixed(1)}M';
    if (v >= 1000) return '${(v / 1000).toStringAsFixed(0)}K';
    return rs(v);
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final orders = ref.watch(myOrdersProvider).valueOrNull;
    // Open negotiations where I am the buyer (the API's my-orders has no bids).
    final activeBids = ref.watch(myThreadsProvider).valueOrNull?.where((t) => t.isActive && !t.iAmSeller).length;
    final spent = orders == null
        ? null
        : [...orders.confirmedOrders, ...orders.completedOrders].fold<double>(0, (s, o) => s + o.totalPrice);
    String n(int? v) => v == null ? '–' : '$v';
    return ZPanel(
      padding: EdgeInsets.symmetric(horizontal: 16.w, vertical: 14.h),
      child: IntrinsicHeight(
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(child: _ColoredStat(icon: ZIcons.bids, color: ZaraiColors.sky, value: n(activeBids), label: context.tr('active_bids'))),
            const VerticalDivider(width: 20),
            Expanded(
              child: _ColoredStat(
                icon: ZIcons.delivery,
                color: ZaraiColors.harvest,
                value: n(orders?.confirmedOrders.length),
                label: context.tr('confirmed_orders'),
              ),
            ),
            const VerticalDivider(width: 20),
            Expanded(
              child: _ColoredStat(
                icon: ZIcons.money,
                color: ZaraiColors.leaf,
                value: spent == null ? '–' : '${context.tr('rs')} ${_compact(spent)}',
                label: context.tr('total_spent'),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _ColoredStat extends StatelessWidget {
  final IconData icon;
  final Color color;
  final String value, label;
  const _ColoredStat({required this.icon, required this.color, required this.value, required this.label});

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        ZIconDisc(icon: icon, color: color, size: 34),
        Gap(8.h),
        ZStat(value: value, label: label, color: ZaraiColors.ink),
      ],
    );
  }
}

class _Rates extends ConsumerWidget {
  final VoidCallback onAll;
  const _Rates({required this.onAll});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final rates = ref.watch(mandiRatesProvider);
    final list = rates.valueOrNull ?? const <CropRate>[];
    // Shown even with no listings: its link is the buyer's way into Market Insights.
    Widget message(String text) => Padding(
          padding: EdgeInsets.fromLTRB(18.w, 10.h, 18.w, 4.h),
          child: Text(text, style: ZType.bodySm.copyWith(color: MandiBoard.onBoard.withValues(alpha: 0.85))),
        );
    return MandiBoard(
      title: context.tr('screen_insights'),
      subtitle: context.tr('board_sub'),
      rates: list,
      limit: 3,
      body: list.isNotEmpty
          ? null
          : rates.isLoading
              ? Padding(
                  padding: EdgeInsets.symmetric(vertical: 24.h),
                  child: const Center(child: ZDots(color: ZaraiColors.sarson, size: 8)),
                )
              : message(context.tr(rates.hasError ? 'board_failed' : 'board_empty')),
      footer: InkWell(
        onTap: onAll,
        child: Padding(
          padding: EdgeInsetsDirectional.fromSTEB(18.w, 12.h, 12.w, 12.h),
          child: Row(
            children: [
              Expanded(child: Text(context.tr('board_all'), style: ZType.label.copyWith(color: ZaraiColors.sarson))),
              Icon(ZIcons.chevronForward, color: ZaraiColors.sarson, size: 22.sp),
            ],
          ),
        ),
      ),
    );
  }
}

class _Recommended extends ConsumerWidget {
  const _Recommended();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final listings = ref.watch(marketListingsProvider);
    return ZAsyncView<MarketBrowseResponse>(
      value: listings,
      errorMessage: context.tr('listings_failed'),
      onRetry: () => ref.invalidate(marketListingsProvider),
      isEmpty: (r) => r.items.isEmpty,
      empty: ZEmptyState(icon: ZIcons.basket, title: context.tr('no_listings')),
      data: (r) => MarketListingList(listings: r.items.take(8).toList()),
    );
  }
}

/// Market listings as rows; tapping one opens it for the buyer.
class MarketListingList extends StatelessWidget {
  final List<MarketListing> listings;
  const MarketListingList({super.key, required this.listings});

  @override
  Widget build(BuildContext context) {
    return ZPanelList(
      children: [
        for (final l in listings)
          ListingRow(
            crop: l.cropType,
            variety: l.variety,
            imageUrl: l.imageUrl,
            quantityMaund: l.quantityAvailableMaund,
            pricePerMaund: l.unitPricePkr,
            grade: l.qualityGrade,
            place: l.pickupLocation,
            onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => BuyProductDetails(listing: l))),
          ),
      ],
    );
  }
}
