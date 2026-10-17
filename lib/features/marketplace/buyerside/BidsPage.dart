import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:zarailink_app/core/l10n/app_strings.dart';
import 'package:zarailink_app/shared/widgets/widgets.dart';

import '../models/negotiation_models.dart';
import '../models/order_models.dart';
import '../providers/marketplace_providers.dart';
import '../screens/ConfirmedOrder.dart';
import '../widgets/negotiation_card.dart';

/// Buyer dashboard → My bids:
///  - Active: open negotiations (GET /negotiations/mine/ + each thread), with
///    the offer on the table and whose turn it is.
///  - In progress: accepted offers waiting for the farmer to confirm, then
///    deals being picked up / paid (GET /market/my-orders).
///  - Completed: finished and cancelled deals.
class BidsPage extends ConsumerWidget {
  const BidsPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final active = ref.watch(activeNegotiationsProvider('buyer'));
    final orders = ref.watch(myOrdersProvider);
    final accepted = [
      for (final v in active.valueOrNull ?? const <NegotiationView>[])
        if (v.stage == NegotiationStage.accepted) v,
    ];
    final tabs = [context.tr('active_bids'), context.tr('tab_in_progress'), context.tr('tab_completed')];
    Future<void> refresh() async {
      refreshMarketActivity(ref.invalidate);
      await ref.read(myOrdersProvider.future).then((_) {}, onError: (_) {});
    }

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
            Expanded(
              child: TabBarView(
                children: [
                  ZAsyncView<List<NegotiationView>>(
                    value: active,
                    onRetry: () => refreshMarketActivity(ref.invalidate),
                    data: (list) => ActivityList(
                      onRefresh: refresh,
                      emptyIcon: ZIcons.bids,
                      emptyText: context.tr('no_active_bids'),
                      children: [
                        for (final v in list)
                          if (v.stage != NegotiationStage.accepted) NegotiationCard(view: v),
                      ],
                    ),
                  ),
                  ZAsyncView<MyOrdersResponse>(
                    value: orders,
                    onRetry: () => ref.invalidate(myOrdersProvider),
                    data: (d) => ActivityList(
                      onRefresh: refresh,
                      emptyText: context.tr('no_confirmed_orders'),
                      children: [
                        for (final v in accepted) NegotiationCard(view: v),
                        for (final o in d.confirmedOrders) ConfirmedOrderCard(order: o),
                      ],
                    ),
                  ),
                  ZAsyncView<MyOrdersResponse>(
                    value: orders,
                    onRetry: () => ref.invalidate(myOrdersProvider),
                    data: (d) => ActivityList(
                      onRefresh: refresh,
                      emptyText: context.tr('no_completed_orders'),
                      children: [for (final o in [...d.completedOrders, ...d.cancelledOrders]) ConfirmedOrderCard(order: o)],
                    ),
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
