import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';

import 'package:zarailink_app/core/l10n/app_strings.dart';
import 'package:zarailink_app/features/marketplace/models/listing_model.dart';
import 'package:zarailink_app/shared/widgets/widgets.dart';

import '../services/listing_services.dart';
import '../widgets/market_widgets.dart';

class Acceptpage extends ConsumerWidget {
  final FarmerBidModel bid;
  final ListingModel listing;
  const Acceptpage({super.key, required this.bid, required this.listing});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final accept = ref.watch(acceptBidProvider(bid));
    final done = accept.valueOrNull ?? false;
    final busy = accept.isLoading;
    final total = bid.buyerOfferPrice * listing.quantityMaund;

    ref.listen(acceptBidProvider(bid), (_, next) {
      if (next.hasError && !next.isLoading) showZSnack(context, context.tr('accept_failed'), tone: ZTone.bad);
    });

    // No leaving while the request is in flight.
    return PopScope(
      canPop: !busy,
      child: ZScaffold(
        titleWidget: Text(context.tr('order_confirmation'), style: ZType.h2),
        showBack: !done,
        body: ZScrollBody(
          children: [
            if (done) ...[
              Gap(8.h),
              Icon(ZIcons.ok, size: 56.sp, color: ZaraiColors.healthy),
              Gap(10.h),
              Text(context.tr('bid_accepted').replaceAll('🎉', '').trim(), textAlign: TextAlign.center, style: ZType.h1),
              Text(context.tr('order_confirmed_body'), textAlign: TextAlign.center, style: ZType.body.copyWith(color: ZaraiColors.matti)),
              Gap(20.h),
            ] else ...[
              Text(context.tr('confirm_deal'), style: ZType.h1),
              Gap(4.h),
              Text(
                context.tr('accept_review_hint', {'name': bid.buyerName}),
                style: ZType.body.copyWith(color: ZaraiColors.matti),
              ),
              Gap(16.h),
            ],
            ZPanel(
              padding: EdgeInsets.all(16.w),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text(context.tr('total_value'), style: ZType.caption),
                  Text(
                    '${context.tr('rs')} ${rs(total)}',
                    textDirection: TextDirection.ltr,
                    textAlign: TextAlign.start,
                    style: ZType.figure(44, color: ZaraiColors.nehar),
                  ),
                  Gap(10.h),
                  const Divider(height: 1),
                  ZInfoRow(icon: ZIcons.crop, label: context.tr('crop'), value: context.trValue(listing.cropType)),
                  ZInfoRow(icon: ZIcons.user, label: context.tr('buyer'), value: bid.buyerName),
                  ZInfoRow(
                    icon: ZIcons.price,
                    label: context.tr('agreed_price'),
                    value: context.tr('price_per_maund', {'price': rs(bid.buyerOfferPrice)}),
                  ),
                  ZInfoRow(
                    icon: ZIcons.weight,
                    label: context.tr('quantity'),
                    value: context.tr('qty_maunds', {'qty': qty(listing.quantityMaund)}),
                  ),
                  ZInfoRow(icon: ZIcons.location, label: context.tr('pickup'), value: listing.pickupLocation ?? '—'),
                ],
              ),
            ),
          ],
        ),
        bottomBar: done
            ? ZBottomBar(children: [
                ZButton.secondary(label: context.tr('back_to_listing'), onPressed: () => Navigator.pop(context, true)),
                ZButton(
                  label: context.tr('back_to_home'),
                  onPressed: () => Navigator.popUntil(context, (r) => r.isFirst),
                ),
              ])
            : ZBottomBar(children: [
                ZButton.secondary(label: context.tr('cancel'), onPressed: busy ? null : () => Navigator.pop(context, false)),
                ZButton(
                  label: context.tr(busy ? 'confirming' : 'confirm_deal'),
                  loading: busy,
                  onPressed: () => ref.read(acceptBidProvider(bid).notifier).accept(),
                ),
              ]),
      ),
    );
  }
}

/// Accept state for one bid: data(false) until accepted, data(true) after.
class AcceptBidNotifier extends AutoDisposeFamilyAsyncNotifier<bool, FarmerBidModel> {
  @override
  Future<bool> build(FarmerBidModel bid) async => false;

  Future<void> accept() async {
    state = const AsyncLoading();
    state = await AsyncValue.guard(() async {
      // Negotiation offers have their own endpoint; older bids use the legacy one.
      if (arg.offerId != null) {
        await ListingService.acceptOffer(arg.offerId!);
      } else {
        await ListingService.respondToBid(bidId: arg.id, action: 'accept');
      }
      return true;
    });
  }
}

final acceptBidProvider =
    AsyncNotifierProvider.autoDispose.family<AcceptBidNotifier, bool, FarmerBidModel>(AcceptBidNotifier.new);
