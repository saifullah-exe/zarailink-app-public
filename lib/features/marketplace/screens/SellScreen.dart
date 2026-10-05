import 'package:zarailink_app/core/l10n/app_strings.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:zarailink_app/features/marketplace/models/listing_model.dart';
import 'package:zarailink_app/features/marketplace/screens/ListingDetails.dart';
import 'package:zarailink_app/features/marketplace/screens/ProductDetails.dart';
import '../../../core/theme/app_theme.dart';
import '../providers/marketplace_providers.dart';
import 'InfoChip.dart';

class Sellscreen extends ConsumerStatefulWidget {
  @override
  ConsumerState<Sellscreen> createState() => SellState();
}

class SellState extends ConsumerState<Sellscreen> {
  Future<void> _refresh() async {
    ref.invalidate(myListingsProvider);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.ivory,
      body: SafeArea(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // ── Header ──────────────────────────────────────────────
            Padding(
              padding: EdgeInsets.fromLTRB(20.w, 20.h, 20.w, 4.h),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    context.tr('my_listings'),
                    style: TextStyle(
                      fontSize: 28.sp,
                      fontWeight: FontWeight.w800,
                      color: AppColors.almostBlack,
                      letterSpacing: -0.5,
                    ),
                  ),
                  SizedBox(height: 4.h),
                  Text(
                    "Manage your marketplace offerings and\ntrack active bids.",
                    style: TextStyle(
                      fontSize: 13.sp,
                      color: AppColors.matGrey600,
                      height: 1.4,
                    ),
                  ),
                ],
              ),
            ),

            // ── Create Button ────────────────────────────────────────
            Padding(
              padding: EdgeInsets.symmetric(horizontal: 20.w, vertical: 14.h),
              child: SizedBox(
                width: double.infinity,
                child: ElevatedButton.icon(
                  onPressed: () async {
                    await Navigator.push(
                      context,
                      MaterialPageRoute(builder: (context) => Listingdetails()),
                    );
                    _refresh(); // Reload after returning from create screen
                  },
                  icon: Icon(Icons.add, color: AppColors.matWhite, size: 20.sp),
                  label: Text(
                    context.tr('create_new_listing'),
                    style: TextStyle(
                      fontSize: 16.sp,
                      fontWeight: FontWeight.w700,
                      color: AppColors.matWhite,
                      letterSpacing: 0.2,
                    ),
                  ),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppColors.forestGreen,
                    elevation: 0,
                    padding: EdgeInsets.symmetric(vertical: 16.h),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(50.r),
                    ),
                  ),
                ),
              ),
            ),

            // ── Listings List ────────────────────────────────────────
            Expanded(
              child: ref.watch(myListingsProvider).when(
                data: (listings) {
                  // Empty state
                  if (listings.isEmpty) {
                    return RefreshIndicator(
                      color: AppColors.forestGreen,
                      onRefresh: _refresh,
                      child: CustomScrollView(
                        physics: const AlwaysScrollableScrollPhysics(),
                        slivers: [
                          SliverFillRemaining(
                            hasScrollBody: false,
                            child: Center(
                              child: Padding(
                                padding: EdgeInsets.all(24.w),
                                child: Column(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    Icon(
                                      Icons.storefront_outlined,
                                      size: 56.sp,
                                      color: AppColors.matGrey300,
                                    ),
                                    SizedBox(height: 12.h),
                                    Text(
                                      context.tr('no_listings'),
                                      style: TextStyle(
                                        fontSize: 18.sp,
                                        fontWeight: FontWeight.w700,
                                        color: AppColors.matGrey500,
                                      ),
                                    ),
                                    SizedBox(height: 4.h),
                                    Text(
                                      context.tr('no_listings_sell'),
                                      style: TextStyle(
                                        fontSize: 13.sp,
                                        color: AppColors.matGrey400,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          ),
                        ],
                      ),
                    );
                  }

                  // Data state
                  return RefreshIndicator(
                    color: AppColors.forestGreen,
                    onRefresh: _refresh,
                    child: ListView.builder(
                      physics: const AlwaysScrollableScrollPhysics(),
                      padding: EdgeInsets.symmetric(horizontal: 20.w),
                      itemCount: listings.length,
                      itemBuilder: (context, index) {
                        return _ListingCard(listing: listings[index]);
                      },
                    ),
                  );
                },
                loading: () => const Center(
                  child: CircularProgressIndicator(
                    color: AppColors.forestGreen,
                  ),
                ),
                error: (err, stack) => Center(
                  child: Padding(
                    padding: EdgeInsets.all(24.w),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(
                          Icons.error_outline,
                          size: 48.sp,
                          color: AppColors.matGrey400,
                        ),
                        SizedBox(height: 12.h),
                        Text(
                          err.toString(),
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            fontSize: 14.sp,
                            color: AppColors.matGrey600,
                          ),
                        ),
                        SizedBox(height: 16.h),
                        TextButton(
                          onPressed: _refresh,
                          child: Text(context.tr('try_again')),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// Listing Card
// ─────────────────────────────────────────────────────────────────────────────

class _ListingCard extends StatelessWidget {
  final ListingModel listing;

  const _ListingCard({required this.listing});

  // Maps listing status → display label & color
  _StatusStyle _statusStyle(String status) {
    switch (status) {
      case 'active':
        return _StatusStyle('Active', AppColors.forestGreen);
      case 'sold':
        return _StatusStyle('Sold', AppColors.blue800);
      case 'expired':
        return _StatusStyle('Expired', AppColors.red800);
      case 'draft':
      default:
        return _StatusStyle('Draft', AppColors.textSecondary);
    }
  }

  @override
  Widget build(BuildContext context) {
    final displayName = listing.variety != null
        ? '${context.trValue(listing.cropType)} (${listing.variety})'
        : context.trValue(listing.cropType);

    final priceFormatted = listing.unitPricePkr
        .toStringAsFixed(0)
        .replaceAllMapped(RegExp(r'(\d)(?=(\d{3})+$)'), (m) => '${m[1]},');

    final agentLabel = listing.zaraiAgentActive ? 'ZaraiAgent' : 'Manual';
    final statusStyle = _statusStyle(listing.status);

    return InkWell(
      onTap: () {
        Navigator.push(
          context,
          MaterialPageRoute(
            builder: (context) => Productdetails(listing: listing),
          ),
        );
      },
      child: Container(
        margin: EdgeInsets.only(bottom: 16.h),
        decoration: BoxDecoration(
          color: AppColors.matWhite,
          borderRadius: BorderRadius.circular(16.r),
          boxShadow: [
            BoxShadow(
              color: AppColors.matBlack.withOpacity(0.06),
              blurRadius: 10,
              offset: const Offset(0, 3),
            ),
          ],
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // ── Crop Image ─────────────────────────────────────────
            ClipRRect(
              borderRadius: BorderRadius.only(
                topLeft: Radius.circular(16.r),
                topRight: Radius.circular(16.r),
              ),
              child: listing.imageUrl != null
                  ? Image.network(
                      listing.imageUrl!,
                      width: double.infinity,
                      height: 170.h,
                      fit: BoxFit.cover,
                      errorBuilder: (_, __, ___) => _imagePlaceholder(),
                      loadingBuilder: (_, child, progress) {
                        if (progress == null) return child;
                        return _imagePlaceholder();
                      },
                    )
                  : _imagePlaceholder(),
            ),

            // ── Card Body ──────────────────────────────────────────
            Padding(
              padding: EdgeInsets.fromLTRB(14.w, 12.h, 14.w, 0),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    displayName,
                    style: TextStyle(
                      fontSize: 18.sp,
                      fontWeight: FontWeight.w800,
                      color: AppColors.almostBlack,
                    ),
                  ),
                  SizedBox(height: 8.h),
                  Row(
                    children: [
                      InfoChip(
                        icon: Icons.hourglass_empty_rounded,
                        label: context.tr('qty_maunds',
                            {'qty': listing.quantityMaund.toStringAsFixed(0)}),
                      ),
                      SizedBox(width: 16.w),
                      InfoChip(
                        icon: Icons.credit_card_rounded,
                        label: context.tr('price_per_maund', {'price': priceFormatted}),
                      ),
                    ],
                  ),
                  SizedBox(height: 10.h),
                  Divider(color: AppColors.matGrey100, thickness: 1),
                  Padding(
                    padding: EdgeInsets.only(bottom: 12.h, top: 2.h),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        // Listing status badge
                        Container(
                          padding: EdgeInsets.symmetric(
                            horizontal: 10.w,
                            vertical: 4.h,
                          ),
                          decoration: BoxDecoration(
                            color: statusStyle.color.withOpacity(0.1),
                            borderRadius: BorderRadius.circular(20.r),
                          ),
                          child: Text(
                            context.trValue(statusStyle.label),
                            style: TextStyle(
                              fontSize: 12.sp,
                              fontWeight: FontWeight.w600,
                              color: statusStyle.color,
                            ),
                          ),
                        ),

                        // Agent mode label
                        Text(
                          context.trValue(agentLabel),
                          style: TextStyle(
                            fontSize: 13.sp,
                            fontWeight: FontWeight.w600,
                            color: AppColors.matGrey700,
                          ),
                        ),
                      ],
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

  Widget _imagePlaceholder() {
    return Container(
      width: double.infinity,
      height: 170.h,
      color: AppColors.matGrey100,
      child: Icon(
        Icons.image_outlined,
        size: 40.sp,
        color: AppColors.matGrey300,
      ),
    );
  }
}

class _StatusStyle {
  final String label;
  final Color color;
  _StatusStyle(this.label, this.color);
}
