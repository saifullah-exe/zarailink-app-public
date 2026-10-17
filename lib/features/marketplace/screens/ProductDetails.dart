import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';

import 'package:zarailink_app/core/l10n/app_strings.dart';
import 'package:zarailink_app/features/marketplace/models/listing_model.dart';
import 'package:zarailink_app/features/marketplace/screens/AcceptPage.dart';
import 'package:zarailink_app/features/marketplace/screens/CounterOfferPage.dart';
import 'package:zarailink_app/shared/widgets/widgets.dart';

import '../providers/bid_actions_provider.dart';
import '../providers/marketplace_providers.dart';
import '../widgets/market_widgets.dart';

class Productdetails extends ConsumerWidget {
  final ListingModel listing;
  const Productdetails({super.key, required this.listing});

  Future<void> _open(BuildContext context, WidgetRef ref, Widget page) async {
    final changed = await Navigator.push<bool>(context, MaterialPageRoute(builder: (_) => page));
    if (changed == true) ref.read(bidActionsProvider.notifier).refresh(listing.id);
  }

  Future<void> _reject(BuildContext context, WidgetRef ref, FarmerBidModel bid) async {
    final ok = await showZConfirm(
      context,
      title: context.tr('reject_bid'),
      message: context.tr('reject_bid_q', {'price': rs(bid.buyerOfferPrice), 'name': bid.buyerName}),
      confirmLabel: context.tr('reject'),
      destructive: true,
    );
    if (!ok || !context.mounted) return;
    final done = await ref.read(bidActionsProvider.notifier).reject(bid, listingId: listing.id);
    if (!context.mounted) return;
    showZSnack(context, context.tr(done ? 'bid_rejected' : 'load_failed'), tone: done ? ZTone.neutral : ZTone.bad);
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final bids = ref.watch(listingBidsProvider(listing.id));
    final busy = ref.watch(bidActionsProvider).isLoading;

    final summary = _ListingSummary(listing: listing);
    final bidList = Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        ZSectionHeader(
          title: context.tr('bids_received'),
          subtitle: context.tr(listing.zaraiAgentActive ? 'bids_auto' : 'bids_manual'),
        ),
        ZAsyncView<List<FarmerBidModel>>(
          value: bids,
          onRetry: () => ref.invalidate(listingBidsProvider(listing.id)),
          isEmpty: (b) => b.isEmpty,
          empty: ZEmptyState(icon: ZIcons.bids, title: context.tr('no_bids'), message: context.tr('no_bids_sub')),
          data: (list) => Column(
            children: [
              for (final bid in list) ...[
                _bidCard(context, ref, bid, busy),
                Gap(12.h),
              ],
            ],
          ),
        ),
      ],
    );

    return ZScaffold(
      title: context.tr('product_details'),
      body: LayoutBuilder(
        builder: (context, box) {
          Future<void> refresh() => ref.refresh(listingBidsProvider(listing.id).future);
          if (ZBreakpoints.of(box.maxWidth) != ZWidth.wide) {
            return ZScrollBody(onRefresh: refresh, children: [summary, Gap(24.h), bidList]);
          }
          return ZScrollBody(
            onRefresh: refresh,
            maxWidth: 1100,
            children: [
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [Expanded(child: summary), Gap(24.w), Expanded(child: bidList)],
              ),
            ],
          );
        },
      ),
    );
  }

  Widget _bidCard(BuildContext context, WidgetRef ref, FarmerBidModel bid, bool busy) {
    final pending = bid.status == 'pending';
    final manual = !listing.zaraiAgentActive;
    return BidCard(
      name: bid.buyerName,
      subtitle:
          '★ ${bid.buyerRating.toStringAsFixed(1)} ${context.tr('reviews_count', {'n': '${bid.buyerReviewCount}'})}',
      status: bid.status,
      prices: [
        PriceCell(label: context.tr('offered'), value: bid.buyerOfferPrice),
        if (bid.agentCounterPrice != null)
          PriceCell(label: context.tr('counter'), value: bid.agentCounterPrice!, highlight: true),
      ],
      message: bid.agentMessage ?? bid.buyerMessage,
      actions: [
        if (manual && pending) ...[
          ZButton(
            label: context.tr('accept'),
            height: 46,
            onPressed: busy ? null : () => _open(context, ref, Acceptpage(bid: bid, listing: listing)),
          ),
          ZButton.tonal(
            label: context.tr('counter'),
            height: 46,
            onPressed: busy
                ? null
                : () => _open(
                      context,
                      ref,
                      CounterOffer(
                        bid: bid,
                        listedPrice: listing.unitPricePkr,
                        threadId: bid.threadId,
                        quantityMaund: listing.quantityMaund,
                      ),
                    ),
          ),
          ZButton.secondary(
            label: context.tr('reject'),
            height: 46,
            onPressed: busy ? null : () => _reject(context, ref, bid),
          ),
        ],
        if (!manual && pending) ZBanner(tone: ZTone.brand, icon: ZIcons.bot, message: context.tr('agent_handling')),
      ],
    );
  }
}

class _ListingSummary extends StatelessWidget {
  final ListingModel listing;
  const _ListingSummary({required this.listing});

  @override
  Widget build(BuildContext context) {
    final name = context.trValue(listing.cropType);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        LayoutBuilder(
          builder: (context, box) => ZNetImage(
            url: listing.imageUrl,
            width: box.maxWidth,
            height: (box.maxWidth * 9 / 16).clamp(160.0, 300.0),
            radius: ZaraiRadius.card,
          ),
        ),
        Gap(14.h),
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(listing.variety == null ? name : '$name (${listing.variety})', style: ZType.h1),
                  Gap(4.h),
                  Wrap(
                    spacing: 6.w,
                    runSpacing: 6.h,
                    children: [
                      ListingStatusPill(status: listing.status),
                      ZStatusPill(
                        label: context.tr(listing.zaraiAgentActive ? 'mode_agent' : 'mode_manual'),
                        tone: listing.zaraiAgentActive ? ZTone.brand : ZTone.neutral,
                        icon: listing.zaraiAgentActive ? ZIcons.bot : ZIcons.user,
                      ),
                    ],
                  ),
                ],
              ),
            ),
            Gap(12.w),
            ZFigure(
              value: rs(listing.unitPricePkr),
              unit: context.tr('per_maund_short'),
              size: 34,
              color: ZaraiColors.nehar,
              align: CrossAxisAlignment.end,
            ),
          ],
        ),
        Gap(14.h),
        ZPanel(
          padding: EdgeInsets.symmetric(horizontal: 14.w, vertical: 4.h),
          child: Column(
            children: [
              ZInfoRow(
                icon: ZIcons.weight,
                label: context.tr('available_qty_short'),
                value: context.tr('qty_maunds', {'qty': qty(listing.quantityMaund)}),
              ),
              const Divider(height: 1),
              ZInfoRow(icon: ZIcons.grade, label: context.tr('quality_grade'), value: context.trValue(listing.qualityGrade)),
              const Divider(height: 1),
              ZInfoRow(icon: ZIcons.location, label: context.tr('location'), value: listing.pickupLocation ?? '—'),
              if (listing.expectedHarvestDt != null) ...[
                const Divider(height: 1),
                ZInfoRow(
                  icon: ZIcons.calendar,
                  label: context.tr('harvest_deadline'),
                  value: listing.expectedHarvestDt!,
                  valueDirection: TextDirection.ltr,
                ),
              ],
            ],
          ),
        ),
      ],
    );
  }
}
