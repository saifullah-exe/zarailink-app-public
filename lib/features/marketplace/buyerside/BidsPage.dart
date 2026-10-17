import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:zarailink_app/core/l10n/app_strings.dart';
import 'package:zarailink_app/shared/widgets/widgets.dart';

import '../models/order_models.dart';
import '../providers/marketplace_providers.dart';
import '../screens/ConfirmedOrder.dart';
import '../widgets/negotiation_card.dart';

/// Buyer dashboard → My bids:
///  - Active: open negotiations (GET /negotiations/mine/ + each thread), with
///    the offer on the table and whose turn it is. Accepted offers stay here
///    until the farmer confirms the deal.
///  - In progress: deals being picked up / paid (GET /market/my-orders).
///  - Completed: finished and cancelled deals.
class BidsPage extends ConsumerWidget {
  const BidsPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final active = ref.watch(activeNegotiationsProvider('buyer'));
    final orders = ref.watch(myOrdersProvider);
    final tabs = [context.tr('active_bids'), context.tr('tab_in_progress'), context.tr('tab_completed')];
    Future<void> refresh() async {
      refreshMarketActivity(ref.invalidate);
      await ref.read(myOrdersProvider.future).then((_) {}, onError: (_) {});
    }

    Widget orderList(List<ConfirmedOrder> list, String empty) => ActivityList(
          onRefresh: refresh,
          emptyText: context.tr(empty),
          children: [for (final o in list) ConfirmedOrderCard(order: o)],
        );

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
                      children: [for (final v in list) NegotiationCard(view: v)],
                    ),
                  ),
                  ZAsyncView<MyOrdersResponse>(
                    value: orders,
                    onRetry: () => ref.invalidate(myOrdersProvider),
                    data: (d) => orderList(d.confirmedOrders, 'no_confirmed_orders'),
                  ),
                  ZAsyncView<MyOrdersResponse>(
                    value: orders,
                    onRetry: () => ref.invalidate(myOrdersProvider),
                    data: (d) => orderList([...d.completedOrders, ...d.cancelledOrders], 'no_completed_orders'),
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
