import 'package:zarailink_app/core/l10n/app_strings.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';

import 'package:zarailink_app/features/marketplace/models/listing_model.dart';
import 'package:zarailink_app/features/marketplace/screens/AcceptPage.dart';
import 'package:zarailink_app/features/marketplace/screens/CounterOfferPage.dart';
import '../providers/marketplace_providers.dart';
import '../services/listing_services.dart';
import '../../../core/theme/app_theme.dart';

class Productdetails extends ConsumerStatefulWidget {
  final ListingModel listing;
  const Productdetails({required this.listing});

  @override
  ConsumerState<Productdetails> createState() => ProductState();
}

class ProductState extends ConsumerState<Productdetails> {
  void _refresh() {
    ref.invalidate(listingBidsProvider(widget.listing.id));
  }

  // ── Accept ────────────────────────────────────────────────────────────
  Future<void> _accept(FarmerBidModel bid) async {
    final confirmed = await Navigator.push<bool>(
      context,
      MaterialPageRoute(
        builder: (_) => Acceptpage(
          bid:      bid,
          listing:  widget.listing,
        ),
      ),
    );
    if (confirmed == true) _refresh();
  }

  // ── Reject ────────────────────────────────────────────────────────────
  Future<void> _reject(FarmerBidModel bid) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (_) => AlertDialog(
        title: Text(context.tr('reject_bid')),
        content: Text(
          context.tr('reject_bid_q', {'price': _fmt(bid.buyerOfferPrice), 'name': bid.buyerName}),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: Text(context.tr('cancel')),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            child: Text(context.tr('reject'),
                style: TextStyle(color: Colors.red)),
          ),
        ],
      ),
    );
    if (confirmed != true) return;

    try {
      // Use the negotiation offer ID if available, otherwise fall back to legacy
      if (bid.offerId != null) {
        await ListingService.rejectOffer(bid.offerId!);
      } else {
        await ListingService.respondToBid(bidId: bid.id, action: 'reject');
      }
      _showSnack(context.tr('bid_rejected'));
      _refresh();
    } catch (e) {
      _showSnack('${context.tr('error')}: $e');
    }
  }

  // ── Counter ───────────────────────────────────────────────────────────
  Future<void> _counter(FarmerBidModel bid) async {
    final confirmed = await Navigator.push<bool>(
      context,
      MaterialPageRoute(
        builder: (_) => CounterOffer(
          bid:         bid,
          listedPrice: widget.listing.unitPricePkr,
          threadId:    bid.threadId,
        ),
      ),
    );
    if (confirmed == true) _refresh();
  }

  @override
  Widget build(BuildContext context) {
    final listing = widget.listing;
    final priceLabel =
        context.tr('price_per_maund', {'price': _fmt(listing.unitPricePkr)});
    final agentLabel =
    context.tr(listing.zaraiAgentActive ? 'mode_agent' : 'mode_manual');
    final agentColor =
    listing.zaraiAgentActive ? AppColors.matDeeppurple : AppColors.matGreen;

    return Scaffold(
      backgroundColor: AppColors.matWhite,
      appBar: AppBar(
        backgroundColor: AppColors.matWhite,
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.close, color: AppColors.matBlack),
          onPressed: () => Navigator.pop(context),
        ),
        title: Text(
          context.tr('product_details'),
          style: TextStyle(
              fontSize: 17.sp,
              fontWeight: FontWeight.w600,
              color: AppColors.matBlack),
        ),
        centerTitle: true,
      ),
      body: RefreshIndicator(
        color: AppColors.deepGreen,
        onRefresh: () async => _refresh(),
        child: SingleChildScrollView(
          physics: const AlwaysScrollableScrollPhysics(),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [

              // ── Agent mode banner ──────────────────────────────────
              Padding(
                padding: EdgeInsets.fromLTRB(8.w, 8.h, 8.w, 0),
                child: Container(
                  decoration: BoxDecoration(
                    border: Border.all(color: AppColors.matGrey),
                    borderRadius: BorderRadius.circular(12.r),
                  ),
                  child: Padding(
                    padding:
                    EdgeInsets.symmetric(horizontal: 12.w, vertical: 10.h),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Row(children: [
                          Icon(
                            listing.zaraiAgentActive
                                ? Icons.smart_toy_outlined
                                : Icons.person_outline,
                            color: agentColor,
                            size: 18.sp,
                          ),
                          SizedBox(width: 6.w),
                          Text(agentLabel,
                              style: TextStyle(
                                  color: agentColor,
                                  fontWeight: FontWeight.bold,
                                  fontSize: 14.sp)),
                        ]),
                        Text(
                          listing.zaraiAgentActive
                              ? context.tr('bids_auto')
                              : context.tr('bids_manual'),
                          style: TextStyle(
                              fontSize: 12.sp,
                              color: Colors.grey.shade500),
                        ),
                      ],
                    ),
                  ),
                ),
              ),

              // ── Listing card ───────────────────────────────────────
              Container(
                margin: EdgeInsets.all(8.w),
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
                    // Crop image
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
                        errorBuilder: (_, __, ___) => _imgPlaceholder(),
                      )
                          : _imgPlaceholder(),
                    ),

                    Padding(
                      padding: EdgeInsets.fromLTRB(14.w, 12.h, 14.w, 0),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          // Name
                          Text(
                            listing.variety != null
                                ? '${listing.cropType} (${listing.variety})'
                                : listing.cropType,
                            style: TextStyle(
                                fontSize: 26.sp,
                                fontWeight: FontWeight.w800,
                                color: AppColors.almostBlack),
                          ),
                          SizedBox(height: 8.h),
                          // Price
                          Text(
                            priceLabel,
                            style: TextStyle(
                                fontWeight: FontWeight.bold, fontSize: 18.sp),
                          ),
                          SizedBox(height: 10.h),
                        ],
                      ),
                    ),

                    // Qty / location tiles
                    Padding(
                      padding: EdgeInsets.fromLTRB(8.w, 0, 8.w, 12.h),
                      child: Row(
                        children: [
                          Expanded(
                            child: _InfoTile(
                              icon: 'assets/images/weight.png',
                              label: context.tr('available_qty_short'),
                              value:
                              context.tr('qty_maunds', {'qty': listing.quantityMaund.toStringAsFixed(0)}),
                            ),
                          ),
                          SizedBox(width: 10.w),
                          Expanded(
                            child: _InfoTile(
                              icon: 'assets/images/pin.png',
                              label: context.tr('location'),
                              value: listing.pickupLocation ?? '—',
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),

              // ── Bids header ────────────────────────────────────────
              Padding(
                padding: EdgeInsets.fromLTRB(12.w, 8.h, 12.w, 4.h),
                child: ref.watch(listingBidsProvider(widget.listing.id)).when(
                  data: (bids) {
                    final count = bids.length;
                    return Row(children: [
                      Text(
                        context.tr('bids_received'),
                        style: TextStyle(
                            fontSize: 22.sp, fontWeight: FontWeight.w700),
                      ),
                      SizedBox(width: 8.w),
                      Container(
                        padding: EdgeInsets.symmetric(
                            horizontal: 10.w, vertical: 3.h),
                        decoration: BoxDecoration(
                          color: const Color(0xFF1B4332),
                          borderRadius: BorderRadius.circular(20.r),
                        ),
                        child: Text(
                          '$count',
                          style: TextStyle(
                              fontSize: 13.sp,
                              fontWeight: FontWeight.w700,
                              color: Colors.white),
                        ),
                      ),
                    ]);
                  },
                  loading: () => Text(
                    context.tr('bids_received'),
                    style: TextStyle(fontSize: 22.sp, fontWeight: FontWeight.w700),
                  ),
                  error: (_, __) => Text(
                    context.tr('bids_received'),
                    style: TextStyle(fontSize: 22.sp, fontWeight: FontWeight.w700),
                  ),
                ),
              ),
              Divider(color: AppColors.matGrey300, thickness: 2),

              // ── Bids list ──────────────────────────────────────────
              ref.watch(listingBidsProvider(widget.listing.id)).when(
                  data: (bids) {
                    if (bids.isEmpty) {
                      return Padding(
                        padding: EdgeInsets.symmetric(vertical: 40.h),
                        child: Center(
                          child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(Icons.gavel_rounded,
                                size: 48.sp, color: Colors.grey.shade300),
                            SizedBox(height: 10.h),
                            Text(context.tr('no_bids'),
                                style: TextStyle(
                                    fontSize: 16.sp,
                                    fontWeight: FontWeight.w600,
                                    color: Colors.grey.shade400)),
                            SizedBox(height: 4.h),
                            Text(context.tr('no_bids_sub'),
                                style: TextStyle(
                                    fontSize: 13.sp,
                                    color: Colors.grey.shade400)),
                          ],
                        ),
                      ),
                    );
                  }

                  // Bid cards
                  return ListView.builder(
                    shrinkWrap: true,
                    physics: const NeverScrollableScrollPhysics(),
                    padding: EdgeInsets.fromLTRB(8.w, 8.h, 8.w, 24.h),
                    itemCount: bids.length,
                    itemBuilder: (context, index) {
                      return _BidCard(
                        bid: bids[index],
                        // In ZaraiAgent mode farmer can only view, not act
                        isManual: !listing.zaraiAgentActive,
                        onAccept:  () => _accept(bids[index]),
                        onCounter: () => _counter(bids[index]),
                        onReject:  () => _reject(bids[index]),
                      );
                    },
                  );
                },
                loading: () => Padding(
                  padding: EdgeInsets.symmetric(vertical: 40.h),
                  child: const Center(
                    child: CircularProgressIndicator(
                        color: Color(0xFF1B4332)),
                  ),
                ),
                error: (err, stack) => Padding(
                  padding: EdgeInsets.all(24.w),
                  child: Center(
                    child: Column(
                      children: [
                        Icon(Icons.error_outline,
                            size: 40.sp, color: Colors.grey.shade400),
                        SizedBox(height: 8.h),
                        Text(err.toString(),
                            textAlign: TextAlign.center,
                            style: TextStyle(
                                fontSize: 13.sp,
                                color: Colors.grey.shade600)),
                        SizedBox(height: 12.h),
                        TextButton(
                            onPressed: _refresh,
                            child: Text(context.tr('retry'))),
                      ],
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _imgPlaceholder() => Container(
    width: double.infinity,
    height: 170.h,
    color: Colors.grey.shade100,
    child: Icon(Icons.image_outlined,
        size: 40.sp, color: Colors.grey.shade300),
  );

  void _showSnack(String msg) => ScaffoldMessenger.of(context)
      .showSnackBar(SnackBar(content: Text(msg)));
}

// ─────────────────────────────────────────────────────────────────────────────
// Bid Card
// ─────────────────────────────────────────────────────────────────────────────

class _BidCard extends StatelessWidget {
  final FarmerBidModel bid;
  final bool isManual;
  final VoidCallback onAccept;
  final VoidCallback onCounter;
  final VoidCallback onReject;

  const _BidCard({
    required this.bid,
    required this.isManual,
    required this.onAccept,
    required this.onCounter,
    required this.onReject,
  });

  Color get _statusColor {
    switch (bid.status) {
      case 'accepted':  return const Color(0xFF1B4332);
      case 'rejected':  return const Color(0xFFC62828);
      case 'countered': return const Color(0xFFE65100);
      default:          return const Color(0xFF9CA3AF);
    }
  }

  Color get _statusBg {
    switch (bid.status) {
      case 'accepted':  return const Color(0xFFE8F5E9);
      case 'rejected':  return const Color(0xFFFFEBEE);
      case 'countered': return const Color(0xFFFFF3E0);
      default:          return const Color(0xFFF3F4F6);
    }
  }

  String get _statusLabel =>
      bid.status[0].toUpperCase() + bid.status.substring(1);

  @override
  Widget build(BuildContext context) {
    final isPending = bid.status == 'pending';

    return Container(
      margin: EdgeInsets.only(bottom: 12.h),
      decoration: BoxDecoration(
        color: AppColors.matWhite,
        borderRadius: BorderRadius.circular(12.r),
        border: Border.all(color: AppColors.slate200),
        boxShadow: [
          BoxShadow(
            color: AppColors.veryDarkGreen.withOpacity(0.06),
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Row(
        children: [
          // Left accent bar
          Container(
            width: 4.w,
            height: double.infinity,
            decoration: BoxDecoration(
              color: AppColors.veryDarkGreen,
              borderRadius: BorderRadius.only(
                topLeft: Radius.circular(12.r),
                bottomLeft: Radius.circular(12.r),
              ),
            ),
          ),

          Expanded(
            child: Column(
              children: [
                // ── Buyer info row ─────────────────────────────────
                Padding(
                  padding: EdgeInsets.all(12.w),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      // Letter avatar
                      CircleAvatar(
                        radius: 24.r,
                        backgroundColor: const Color(0xFF1B4332),
                        child: Text(
                          bid.buyerName.isNotEmpty
                              ? bid.buyerName[0].toUpperCase()
                              : 'B',
                          style: TextStyle(
                              fontSize: 18.sp,
                              fontWeight: FontWeight.w700,
                              color: Colors.white),
                        ),
                      ),
                      SizedBox(width: 12.w),

                      // Name + rating
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              bid.buyerName,
                              style: TextStyle(
                                  fontSize: 15.sp,
                                  fontWeight: FontWeight.w700),
                            ),
                            SizedBox(height: 4.h),
                            Row(children: [
                              Icon(Icons.star,
                                  color: AppColors.matOrange700,
                                  size: 13.sp),
                              SizedBox(width: 4.w),
                              Text(
                                '${bid.buyerRating.toStringAsFixed(1)} '
                                '${context.tr('reviews_count', {'n': '${bid.buyerReviewCount}'})}',
                                style: TextStyle(
                                    fontSize: 12.sp,
                                    color: AppColors.matGrey600),
                              ),
                            ]),
                          ],
                        ),
                      ),

                      // Prices column
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.end,
                        children: [
                          Text(context.tr('offered'),
                              style: TextStyle(
                                  fontSize: 11.sp,
                                  color: AppColors.matGrey600)),
                          Text(
                            'Rs. ${_fmt(bid.buyerOfferPrice)}',
                            style: TextStyle(
                                fontSize: 17.sp,
                                fontWeight: FontWeight.bold),
                          ),
                          // Agent counter (if any)
                          if (bid.agentCounterPrice != null) ...[
                            SizedBox(height: 4.h),
                            Text(context.tr('counter'),
                                style: TextStyle(
                                    fontSize: 11.sp,
                                    color: AppColors.matGrey600)),
                            Text(
                              'Rs. ${_fmt(bid.agentCounterPrice!)}',
                              style: TextStyle(
                                  fontSize: 14.sp,
                                  fontWeight: FontWeight.w600,
                                  color: const Color(0xFF1B4332)),
                            ),
                          ],
                          SizedBox(height: 4.h),
                          // Status badge
                          Container(
                            padding: EdgeInsets.symmetric(
                                horizontal: 8.w, vertical: 3.h),
                            decoration: BoxDecoration(
                              color: _statusBg,
                              borderRadius: BorderRadius.circular(20.r),
                            ),
                            child: Text(
                              context.trValue(_statusLabel),
                              style: TextStyle(
                                  fontSize: 11.sp,
                                  fontWeight: FontWeight.w600,
                                  color: _statusColor),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),

                // ── Agent message ────────────────────────────────────
                if (bid.agentMessage != null &&
                    bid.agentMessage!.isNotEmpty)
                  Padding(
                    padding:
                    EdgeInsets.fromLTRB(12.w, 0, 12.w, 8.h),
                    child: Container(
                      width: double.infinity,
                      padding: EdgeInsets.all(10.w),
                      decoration: BoxDecoration(
                        color: const Color(0xFFF0F7F3),
                        borderRadius: BorderRadius.circular(8.r),
                        border:
                        Border.all(color: const Color(0xFFB2D8C4)),
                      ),
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Icon(Icons.smart_toy_outlined,
                              size: 13.sp,
                              color: const Color(0xFF1B4332)),
                          SizedBox(width: 6.w),
                          Expanded(
                            child: Text(
                              bid.agentMessage!,
                              style: TextStyle(
                                  fontSize: 12.sp,
                                  color: const Color(0xFF1B4332),
                                  height: 1.4),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),

                // ── Action buttons — only in manual mode + pending ───
                if (isManual && isPending)
                  Padding(
                    padding: EdgeInsets.fromLTRB(12.w, 0, 12.w, 12.h),
                    child: Row(children: [
                      Expanded(
                        flex: 3,
                        child: ElevatedButton(
                          onPressed: onAccept,
                          style: ElevatedButton.styleFrom(
                            backgroundColor: AppColors.deepGreen,
                            foregroundColor: AppColors.matWhite,
                            shape: RoundedRectangleBorder(
                                borderRadius:
                                BorderRadius.circular(10.r)),
                            elevation: 0,
                          ),
                          child: Text(context.tr('accept')),
                        ),
                      ),
                      SizedBox(width: 8.w),
                      Expanded(
                        flex: 3,
                        child: OutlinedButton(
                          onPressed: onCounter,
                          style: OutlinedButton.styleFrom(
                            foregroundColor: AppColors.matBlue,
                            shape: RoundedRectangleBorder(
                                borderRadius:
                                BorderRadius.circular(10.r)),
                          ),
                          child: Text(context.tr('counter')),
                        ),
                      ),
                      SizedBox(width: 7.w),
                      OutlinedButton(
                        onPressed: onReject,
                        style: OutlinedButton.styleFrom(
                          shape: RoundedRectangleBorder(
                              borderRadius:
                              BorderRadius.circular(10.r)),
                        ),
                        child: Icon(Icons.close,
                            color: AppColors.matRed, size: 22.sp),
                      ),
                    ]),
                  ),

                // ── ZaraiAgent active — read-only notice ────────────
                if (!isManual && isPending)
                  Padding(
                    padding: EdgeInsets.fromLTRB(12.w, 0, 12.w, 12.h),
                    child: Container(
                      width: double.infinity,
                      padding: EdgeInsets.symmetric(
                          horizontal: 12.w, vertical: 8.h),
                      decoration: BoxDecoration(
                        color: const Color(0xFFF3F4F6),
                        borderRadius: BorderRadius.circular(8.r),
                      ),
                      child: Text(
                        context.tr('agent_handling'),
                        textAlign: TextAlign.center,
                        style: TextStyle(
                            fontSize: 12.sp,
                            color: Colors.grey.shade500),
                      ),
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

// ─────────────────────────────────────────────────────────────────────────────
// Info Tile (replaces the Image.asset icon tiles)
// ─────────────────────────────────────────────────────────────────────────────

class _InfoTile extends StatelessWidget {
  final String icon;
  final String label;
  final String value;

  const _InfoTile({
    required this.icon,
    required this.label,
    required this.value,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(12.r),
        border: Border.all(color: AppColors.matGrey, width: 2.sp),
      ),
      child: Padding(
        padding: EdgeInsets.all(10.w),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Image.asset(icon, width: 26.w, color: AppColors.matBrown),
            SizedBox(height: 6.h),
            Text(label, style: TextStyle(fontSize: 13.sp)),
            Text(
              value,
              style: TextStyle(
                  fontSize: 16.sp, fontWeight: FontWeight.bold),
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
            ),
          ],
        ),
      ),
    );
  }
}

String _fmt(double price) {
  return price
      .toStringAsFixed(0)
      .replaceAllMapped(RegExp(r'(\d)(?=(\d{3})+$)'), (m) => '${m[1]},');
}