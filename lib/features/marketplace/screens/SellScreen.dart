import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';

import 'package:zarailink_app/core/l10n/app_strings.dart';
import 'package:zarailink_app/features/marketplace/models/listing_model.dart';
import 'package:zarailink_app/features/marketplace/screens/ListingDetails.dart';
import 'package:zarailink_app/features/marketplace/screens/ProductDetails.dart';
import 'package:zarailink_app/shared/widgets/widgets.dart';

import '../providers/marketplace_providers.dart';
import '../widgets/market_widgets.dart';
import '../widgets/negotiation_card.dart' show OpenBidsBadge;

/// Marketplace → Sell: the farmer's listings and the button to post one.
class Sellscreen extends ConsumerWidget {
  const Sellscreen({super.key});

  Future<void> _create(BuildContext context, WidgetRef ref) async {
    await Navigator.push(context, MaterialPageRoute(builder: (_) => const Listingdetails()));
    ref.invalidate(myListingsProvider);
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final listings = ref.watch(myListingsProvider);
    return Material(
      color: ZaraiColors.chuna,
      child: ZScrollBody(
        onRefresh: () {
          ref.invalidate(myThreadsProvider);
          return ref.refresh(myListingsProvider.future);
        },
        children: [
          Text(context.tr('my_listings_sub').replaceAll('\n', ' '), style: ZType.bodySm.copyWith(color: ZaraiColors.matti)),
          Gap(12.h),
          ZButton(label: context.tr('create_new_listing'), icon: ZIcons.add, onPressed: () => _create(context, ref)),
          Gap(20.h),
          ZAsyncView<List<ListingModel>>(
            value: listings,
            onRetry: () => ref.invalidate(myListingsProvider),
            isEmpty: (l) => l.isEmpty,
            empty: ZEmptyState(
              icon: ZIcons.market,
              title: context.tr('no_listings'),
              message: context.tr('no_listings_sell'),
            ),
            data: (list) => ZPanelList(
              children: [
                for (final l in list)
                  ListingRow(
                    crop: l.cropType,
                    variety: l.variety,
                    imageUrl: l.imageUrl,
                    quantityMaund: l.quantityMaund,
                    pricePerMaund: l.unitPricePkr,
                    grade: l.qualityGrade,
                    status: l.status,
                    trailingBadge: Wrap(
                      spacing: 6.w,
                      runSpacing: 4.h,
                      children: [
                        ZStatusPill(
                          label: context.trValue(l.zaraiAgentActive ? 'ZaraiAgent' : 'Manual'),
                          tone: l.zaraiAgentActive ? ZTone.brand : ZTone.neutral,
                          icon: l.zaraiAgentActive ? ZIcons.bot : ZIcons.user,
                        ),
                        OpenBidsBadge(listingId: l.id),
                      ],
                    ),
                    onTap: () => Navigator.push(
                      context,
                      MaterialPageRoute(builder: (_) => Productdetails(listing: l)),
                    ),
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
