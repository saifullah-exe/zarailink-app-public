import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';

import 'package:zarailink_app/core/l10n/app_strings.dart';
import 'package:zarailink_app/shared/widgets/widgets.dart';

import '../models/order_models.dart';
import '../providers/marketplace_providers.dart';
import '../screens/ConfirmedOrder.dart';
import '../screens/OrdersScreen.dart' show ActiveBidCard;

/// Buyer dashboard → My bids: open bids, confirmed orders, finished ones
/// (GET /market/my-orders).
class BidsPage extends ConsumerWidget {
  const BidsPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final orders = ref.watch(myOrdersProvider);
    final tabs = [context.tr('active_bids'), context.tr('confirmed'), context.tr('tab_completed')];
    Future<void> refresh() => ref.refresh(myOrdersProvider.future).then((_) {}, onError: (_) {});

    Widget list(List<Widget> cards, String empty) => ZScrollBody(
          onRefresh: refresh,
          padding: EdgeInsets.only(top: 14.h, bottom: 32.h),
          children: cards.isEmpty
              ? [ZEmptyState(icon: ZIcons.bids, title: empty)]
              : [
                  for (var i = 0; i < cards.length; i++) ...[
                    if (i > 0) Gap(12.h),
                    cards[i],
                  ],
                ],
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
              child: ZAsyncView<MyOrdersResponse>(
                value: orders,
                onRetry: () => ref.invalidate(myOrdersProvider),
                data: (d) => TabBarView(
                  children: [
                    list([for (final b in d.activeBids) ActiveBidCard(bid: b)], context.tr('no_active_bids')),
                    list([for (final o in d.confirmedOrders) ConfirmedOrderCard(order: o)], context.tr('no_confirmed_orders')),
                    list([for (final o in d.completedOrders) ConfirmedOrderCard(order: o)], context.tr('no_completed_orders')),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
