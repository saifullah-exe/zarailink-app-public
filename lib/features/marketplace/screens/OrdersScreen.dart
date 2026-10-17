import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';

import 'package:zarailink_app/core/l10n/app_strings.dart';
import 'package:zarailink_app/features/marketplace/models/listing_model.dart';
import 'package:zarailink_app/features/marketplace/models/order_models.dart';
import 'package:zarailink_app/features/profile/providers/account_provider.dart';
import 'package:zarailink_app/shared/widgets/widgets.dart';

import '../providers/marketplace_providers.dart';
import '../widgets/market_widgets.dart';
import 'ConfirmedOrder.dart';

export '../widgets/market_widgets.dart' show fmt, shortId;

class OrderScreen extends ConsumerWidget {
  const OrderScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final isFarmer = ref.watch(accountProvider).valueOrNull?.isFarmer ?? false;
    final tabs = [context.tr('tab_active_bids'), context.tr('tab_confirmed'), context.tr('tab_completed')];
    return DefaultTabController(
      length: 3,
      child: Material(
        color: ZaraiColors.chuna,
        child: Column(
          children: [
            ZPage(
              child: TabBar(
                isScrollable: true,
                tabAlignment: TabAlignment.start,
                labelStyle: ZType.label,
                unselectedLabelStyle: ZType.label.copyWith(fontWeight: FontWeight.w500),
                tabs: [for (final t in tabs) Tab(text: t)],
              ),
            ),
            Expanded(child: isFarmer ? const _FarmerOrders() : const _BuyerOrders()),
          ],
        ),
      ),
    );
  }
}

class _FarmerOrders extends ConsumerWidget {
  const _FarmerOrders();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final bids = ref.watch(incomingBidsProvider);
    return ZAsyncView<List<FarmerBidModel>>(
      value: bids,
      onRetry: () => ref.invalidate(incomingBidsProvider),
      data: (all) {
        final pending = all.where((b) => b.status == 'pending' || b.status == 'countered').toList();
        final accepted = all.where((b) => b.status == 'accepted').toList();
        final rest = all.where((b) => !{'pending', 'countered', 'accepted'}.contains(b.status)).toList();
        Widget list(List<FarmerBidModel> items, String empty) => _TabList(
              onRefresh: () => ref.refresh(incomingBidsProvider.future),
              emptyText: context.tr(empty),
              children: [for (final b in items) FarmerIncomingBidCard(bid: b)],
            );
        return TabBarView(children: [
          list(pending, 'no_pending_bids'),
          list(accepted, 'no_confirmed_orders'),
          list(rest, 'no_completed_orders'),
        ]);
      },
    );
  }
}

class _BuyerOrders extends ConsumerWidget {
  const _BuyerOrders();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final orders = ref.watch(myOrdersProvider);
    return ZAsyncView<MyOrdersResponse>(
      value: orders,
      onRetry: () => ref.invalidate(myOrdersProvider),
      data: (d) {
        Future<void> refresh() => ref.refresh(myOrdersProvider.future);
        return TabBarView(children: [
          _TabList(
            onRefresh: refresh,
            emptyText: context.tr('no_active_bids'),
            children: [for (final b in d.activeBids) ActiveBidCard(bid: b)],
          ),
          _TabList(
            onRefresh: refresh,
            emptyText: context.tr('nothing_yet'),
            children: [for (final o in d.confirmedOrders) ConfirmedOrderCard(order: o)],
          ),
          _TabList(
            onRefresh: refresh,
            emptyText: context.tr('nothing_yet'),
            children: [for (final o in d.completedOrders) ConfirmedOrderCard(order: o)],
          ),
        ]);
      },
    );
  }
}

class _TabList extends StatelessWidget {
  final List<Widget> children;
  final String emptyText;
  final Future<void> Function() onRefresh;
  const _TabList({required this.children, required this.emptyText, required this.onRefresh});

  @override
  Widget build(BuildContext context) {
    return ZScrollBody(
      onRefresh: onRefresh,
      padding: EdgeInsets.only(top: 14.h, bottom: 32.h),
      children: children.isEmpty
          ? [ZEmptyState(icon: ZIcons.orders, title: emptyText)]
          : [
              for (var i = 0; i < children.length; i++) ...[
                if (i > 0) Gap(12.h),
                children[i],
              ],
            ],
    );
  }
}

/// A buyer's bid on one of this farmer's listings.
class FarmerIncomingBidCard extends StatelessWidget {
  final FarmerBidModel bid;
  const FarmerIncomingBidCard({super.key, required this.bid});

  @override
  Widget build(BuildContext context) {
    return BidCard(
      name: bid.buyerName,
      subtitle: '${context.tr('round_n', {'n': '${bid.roundNumber}'})}${listSep(context)}${shortId(bid.id)}',
      status: bid.status,
      prices: [
        PriceCell(label: context.tr('buyers_offer'), value: bid.buyerOfferPrice),
        if (bid.agentCounterPrice != null)
          PriceCell(label: context.tr('your_counter'), value: bid.agentCounterPrice!, highlight: true),
      ],
      message: bid.buyerMessage,
      steps: StepTrack(
        labels: [context.tr('step_bid_placed'), context.tr('step_reviewed'), context.tr('step_resolved')],
        done: switch (bid.status) { 'pending' => 1, 'countered' => 2, _ => 3 },
        failed: bid.status == 'rejected',
      ),
    );
  }
}

/// The buyer's own bid.
class ActiveBidCard extends StatelessWidget {
  final ActiveBid bid;
  const ActiveBidCard({super.key, required this.bid});

  @override
  Widget build(BuildContext context) {
    return BidCard(
      name: context.tr('bid_round', {'n': '${bid.roundNumber}'}),
      subtitle: shortId(bid.id),
      status: bid.status,
      prices: [
        PriceCell(label: context.tr('your_offer'), value: bid.buyerOfferPrice),
        if (bid.agentCounterPrice != null)
          PriceCell(label: context.tr('agent_counter'), value: bid.agentCounterPrice!, highlight: true),
      ],
      message: bid.agentMessage,
      steps: StepTrack(
        labels: [context.tr('step_placed'), context.tr('step_countered'), context.tr('step_resolved')],
        done: switch (bid.status) { 'countered' => 2, 'accepted' || 'rejected' => 3, _ => 1 },
        failed: bid.status == 'rejected',
      ),
    );
  }
}
