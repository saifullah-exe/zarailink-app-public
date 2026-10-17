import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';

import 'package:zarailink_app/core/l10n/app_strings.dart';
import 'package:zarailink_app/shared/widgets/widgets.dart';

import '../models/negotiation_models.dart';
import '../widgets/market_widgets.dart';
import 'NegotiationThreadScreen.dart';

/// Shown after a bid was sent: what was offered, and the way into the
/// conversation where the farmer answers.
class BidPlacedScreen extends StatelessWidget {
  final MarketListing listing;
  final double price;
  final double quantityMaund;
  final String note;
  final String threadId;

  const BidPlacedScreen({
    super.key,
    required this.listing,
    required this.price,
    required this.quantityMaund,
    required this.threadId,
    this.note = '',
  });

  @override
  Widget build(BuildContext context) {
    return ZScaffold(
      title: '',
      showBack: false,
      body: ZScrollBody(
        children: [
          Gap(12.h),
          Icon(ZIcons.ok, size: 56.sp, color: ZaraiColors.healthy),
          Gap(10.h),
          Text(context.tr('bid_placed_title'), textAlign: TextAlign.center, style: ZType.h1),
          Text(context.tr('bid_sent'), textAlign: TextAlign.center, style: ZType.body.copyWith(color: ZaraiColors.matti)),
          Gap(20.h),
          ZPanel(
            padding: EdgeInsets.all(16.w),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(context.tr('total_bid_value'), style: ZType.caption),
                Text(
                  '${context.tr('rs')} ${rs(price * quantityMaund)}',
                  textDirection: TextDirection.ltr,
                  textAlign: TextAlign.start,
                  style: ZType.figure(40, color: ZaraiColors.nehar),
                ),
                Gap(8.h),
                const Divider(height: 1),
                ZInfoRow(icon: ZIcons.crop, label: context.tr('crop'), value: context.trValue(listing.cropType)),
                ZInfoRow(icon: ZIcons.user, label: context.tr('seller_info'), value: listing.farmerName ?? '—'),
                ZInfoRow(
                  icon: ZIcons.price,
                  label: context.tr('your_offer'),
                  value: context.tr('price_per_maund', {'price': rs(price)}),
                ),
                ZInfoRow(
                  icon: ZIcons.weight,
                  label: context.tr('quantity'),
                  value: context.tr('qty_maunds', {'qty': qty(quantityMaund)}),
                ),
                if (note.isNotEmpty) ...[
                  Gap(6.h),
                  ZBanner(tone: ZTone.neutral, icon: ZIcons.notes, message: note),
                ],
              ],
            ),
          ),
        ],
      ),
      bottomBar: ZBottomBar(
        children: [
          ZButton.secondary(label: context.tr('done'), onPressed: () => Navigator.pop(context)),
          ZButton(
            label: context.tr('view_thread'),
            icon: ZIcons.chat,
            onPressed: () => Navigator.pushReplacement(
              context,
              MaterialPageRoute(builder: (_) => NegotiationThreadScreen(threadId: threadId, role: 'buyer')),
            ),
          ),
        ],
      ),
    );
  }
}
