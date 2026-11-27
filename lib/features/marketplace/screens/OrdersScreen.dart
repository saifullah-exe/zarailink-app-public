import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';

import 'package:zarailink_app/core/l10n/app_strings.dart';
import 'package:zarailink_app/shared/widgets/widgets.dart';

import '../models/negotiation_models.dart';
import '../providers/marketplace_providers.dart';
import '../widgets/negotiation_card.dart';

export '../widgets/market_widgets.dart' show fmt, shortId;

/// The farmer's sales:
///  - Active bids: open negotiations on my listings.
///  - In progress: accepted offers (first, with "Confirm deal": pickup and
///    payment still to fill in), then confirmed deals being picked up/paid.
///  - Completed: finished and cancelled deals.
class OrderScreen extends ConsumerWidget {
  const OrderScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final active = ref.watch(activeNegotiationsProvider('farmer'));
    final deals = ref.watch(myDealViewsProvider('farmer'));
    final accepted = [
      for (final v in active.valueOrNull ?? const <NegotiationView>[])
        if (v.stage == NegotiationStage.accepted) v,
    ];
    final tabs = [context.tr('tab_active_bids'), context.tr('tab_in_progress'), context.tr('tab_completed')];
    final activeList = active.valueOrNull;
    final dealList0 = deals.valueOrNull;
    final counts = <int?>[
      activeList?.where((v) => v.stage != NegotiationStage.accepted).length,
      dealList0 == null ? null : accepted.length + dealList0.where((v) => !v.deal.isFinished).length,
      null, // finished deals need no badge
    ];
    Future<void> refresh() async {
      refreshMarketActivity(ref.invalidate);
      await ref.read(myDealViewsProvider('farmer').future).then((_) {}, onError: (_) {});
    }

    Widget dealList(bool finished, String empty) => ZAsyncView<List<DealView>>(
          value: deals,
          onRetry: () => refreshMarketActivity(ref.invalidate),
          data: (all) => ActivityList(
            onRefresh: refresh,
            emptyText: context.tr(empty),
            children: [
              if (!finished)
                for (final v in accepted) NegotiationCard(view: v),
              for (final v in all.where((v) => v.deal.isFinished == finished))
                DealCard(
                  dealId: v.deal.id,
                  crop: v.cropType,
                  otherName: v.otherName,
                  status: v.deal.status,
                  price: v.deal.agreedPrice,
                  quantity: v.deal.agreedQuantity,
                  stepsDone: v.deal.stepsDone,
                ),
            ],
          ),
        );

    return DefaultTabController(
      length: 3,
      child: Material(
        color: ZaraiColors.chuna,
        child: Column(
          children: [
            ZPage(
              padding: EdgeInsets.only(top: 10.h, bottom: 2.h),
              child: ZSegmentTabs(labels: tabs, counts: counts),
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
                      emptyText: context.tr('no_pending_bids'),
                      children: [
                        for (final v in list)
                          if (v.stage != NegotiationStage.accepted) NegotiationCard(view: v),
                      ],
                    ),
                  ),
                  dealList(false, 'no_confirmed_orders'),
                  dealList(true, 'no_completed_orders'),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
