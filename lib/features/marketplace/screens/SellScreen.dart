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

/// Marketplace → Sell: a summary of what the farmer has on sale, the button
/// to post a listing, and the listings themselves.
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
        padding: EdgeInsets.only(top: 8.h, bottom: 32.h),
        children: [
          _SalesHero(listings: listings.valueOrNull, onCreate: () => _create(context, ref)),
          Gap(24.h),
          ZSectionHeader(
            title: context.tr('my_listings'),
            subtitle: listings.valueOrNull?.isNotEmpty == true
                ? context.tr('mk_listings_n', {'n': '${listings.valueOrNull!.length}'})
                : null,
          ),
          ZAsyncView<List<ListingModel>>(
            value: listings,
            onRetry: () => ref.invalidate(myListingsProvider),
            isEmpty: (l) => l.isEmpty,
            empty: ZPanel(
              child: ZEmptyState(
                icon: ZIcons.market,
                title: context.tr('no_listings'),
                message: context.tr('no_listings_sell'),
                actionLabel: context.tr('create_new_listing'),
                onAction: () => _create(context, ref),
              ),
            ),
            data: (list) => CardColumn(
              children: [
                // Live listings first, then drafts, then sold / expired.
                for (final l in [...list]..sort((a, b) => _rank(a.status).compareTo(_rank(b.status))))
                  ListingCard(
                    crop: l.cropType,
                    variety: l.variety,
                    imageUrl: l.imageUrl,
                    quantityMaund: l.quantityAvailableMaund,
                    pricePerMaund: l.unitPricePkr,
                    grade: l.qualityGrade,
                    status: l.status,
                    badges: Wrap(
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

  static int _rank(String status) => switch (status) {
        'active' => 0,
        'draft' => 1,
        'sold' => 2,
        _ => 3,
      };
}

/// What is on sale right now: live listings, open bids on them, and maunds
/// still available, with the create button underneath.
class _SalesHero extends ConsumerWidget {
  final List<ListingModel>? listings;
  final VoidCallback onCreate;
  const _SalesHero({required this.listings, required this.onCreate});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final bids = ref.watch(openNegotiationCountsProvider).valueOrNull;
    final live = listings?.where((l) => l.status == 'active').toList();
    final stock = live?.fold<double>(0, (s, l) => s + l.quantityAvailableMaund);
    final openBids = bids == null || live == null
        ? null
        : live.fold<int>(0, (s, l) => s + (bids[l.id] ?? 0));
    String n(num? v) => v == null ? '–' : qty(v);

    return ZGradientCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                width: 46.w,
                height: 46.w,
                decoration: BoxDecoration(color: Colors.white.withValues(alpha: 0.16), shape: BoxShape.circle),
                child: Icon(ZIcons.market, color: Colors.white, size: 22.sp),
              ),
              Gap(12.w),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(context.tr('mk_hero_title'), style: ZType.h2.copyWith(color: ZGradientCard.onCard, height: 1.4)),
                    Text(
                      context.tr('my_listings_sub').replaceAll('\n', ' '),
                      style: ZType.caption.copyWith(color: ZGradientCard.onCardMuted, height: 1.5),
                    ),
                  ],
                ),
              ),
            ],
          ),
          Gap(16.h),
          ZHeroStats(
            stats: [
              (n(live?.length), context.tr('mk_live_listings')),
              (n(openBids), context.tr('active_bids')),
              (n(stock), context.tr('mk_maund_available')),
            ],
          ),
          Gap(14.h),
          SizedBox(
            height: 50.h,
            child: TextButton.icon(
              onPressed: onCreate,
              style: TextButton.styleFrom(
                backgroundColor: ZaraiColors.sarson,
                foregroundColor: ZaraiColors.sarsonInk,
                shape: const StadiumBorder(),
              ),
              icon: Icon(ZIcons.add, size: 20.sp),
              label: Text(
                context.tr('create_new_listing'),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: ZType.label.copyWith(fontSize: 16.sp, height: 1.5, color: ZaraiColors.sarsonInk, fontWeight: FontWeight.w700),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
