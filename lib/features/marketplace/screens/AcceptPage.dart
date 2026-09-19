import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';

import 'package:zarailink_app/features/marketplace/models/listing_model.dart';
import 'package:zarailink_app/features/marketplace/screens/MarketPlacePage.dart';

import '../../../core/theme/app_theme.dart';
import '../services/listing_services.dart';


class Acceptpage extends StatefulWidget {
  final FarmerBidModel bid;
  final ListingModel listing;

  const Acceptpage({
    Key? key,
    required this.bid,
    required this.listing,
  }) : super(key: key);

  @override
  State<Acceptpage> createState() => AcceptState();
}

class AcceptState extends State<Acceptpage>
    with SingleTickerProviderStateMixin {
  late AnimationController _animationController;
  late Animation<double> _scaleAnimation;

  bool _isAccepting  = false;
  bool _isAccepted   = false; // true once API call succeeds

  @override
  void initState() {
    super.initState();
    _animationController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 400),
    )..repeat(reverse: true);

    _scaleAnimation = Tween<double>(begin: 1.0, end: 1.1).animate(
      CurvedAnimation(
          parent: _animationController, curve: Curves.easeInOut),
    );

    // Auto-call accept on open — this screen IS the confirmation step
    WidgetsBinding.instance.addPostFrameCallback((_) => _accept());
  }

  @override
  void dispose() {
    _animationController.dispose();
    super.dispose();
  }

  // ── Accept via negotiation offer API, with legacy fallback ───────────
  Future<void> _accept() async {
    setState(() => _isAccepting = true);
    try {
      if (widget.bid.offerId != null) {
        // Primary: use negotiation offer endpoint
        await ListingService.acceptOffer(widget.bid.offerId!);
      } else {
        // Fallback: legacy bid respond endpoint
        await ListingService.respondToBid(
          bidId:  widget.bid.id,
          action: 'accept',
        );
      }
      if (!mounted) return;
      setState(() {
        _isAccepting = false;
        _isAccepted  = true;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() => _isAccepting = false);
      await showDialog(
        context: context,
        builder: (_) => AlertDialog(
          title: const Text('Failed to Accept'),
          content: Text(e.toString()),
          actions: [
            TextButton(
              onPressed: () {
                Navigator.pop(context);
                Navigator.pop(context, false);
              },
              child: const Text('Go Back'),
            ),
            TextButton(
              onPressed: () {
                Navigator.pop(context);
                _accept();
              },
              child: const Text('Retry'),
            ),
          ],
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final bid     = widget.bid;
    final listing = widget.listing;
    final totalPrice =
        bid.buyerOfferPrice * listing.quantityMaund;

    return Scaffold(
      backgroundColor: AppColors.matWhite,
      appBar: AppBar(
        backgroundColor: AppColors.matTransparent,
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.close, color: AppColors.matBlack),
          onPressed: () => Navigator.pop(context, _isAccepted),
        ),
        title: Text(
          'Order Confirmation',
          style: TextStyle(
            fontSize: 18.sp,
            fontWeight: FontWeight.w600,
            color: AppColors.matBlack,
          ),
        ),
        centerTitle: true,
      ),
      body: _isAccepting
      // ── Loading state while API call is in flight ──────────────
          ? Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const CircularProgressIndicator(
                color: Color(0xFF1B4332)),
            SizedBox(height: 16.h),
            Text('Confirming bid...',
                style: TextStyle(
                    fontSize: 14.sp,
                    color: Colors.grey.shade500)),
          ],
        ),
      )
      // ── Success state ──────────────────────────────────────────
          : SingleChildScrollView(
        child: Padding(
          padding: EdgeInsets.symmetric(
              horizontal: 24.w, vertical: 20.h),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              // Animated illustration
              ScaleTransition(
                scale: _scaleAnimation,
                child: Image.asset(
                    'assets/images/img.png', width: 220.w),
              ),
              SizedBox(height: 16.h),

              // Success label
              Text(
                _isAccepted ? '🎉 Bid Accepted!' : 'Confirming...',
                style: TextStyle(
                  fontSize: 22.sp,
                  fontWeight: FontWeight.w800,
                  color: const Color(0xFF1B4332),
                ),
              ),
              SizedBox(height: 6.h),
              Text(
                'The order has been confirmed and the buyer has been notified.',
                textAlign: TextAlign.center,
                style: TextStyle(
                    fontSize: 13.sp,
                    color: Colors.grey.shade500,
                    height: 1.5),
              ),
              SizedBox(height: 28.h),

              // ── Order detail card ──────────────────────────
              Container(
                padding: EdgeInsets.all(20.w),
                decoration: BoxDecoration(
                  color: AppColors.matWhite,
                  borderRadius: BorderRadius.circular(16.r),
                  border: Border.all(color: AppColors.matGrey200),
                  boxShadow: [
                    BoxShadow(
                      color: AppColors.matGrey.withOpacity(0.08),
                      spreadRadius: 2,
                      blurRadius: 15,
                      offset: const Offset(0, 5),
                    ),
                  ],
                ),
                child: Column(
                  children: [
                    _detailRow('Crop',
                        listing.variety != null
                            ? '${listing.cropType} (${listing.variety})'
                            : listing.cropType),
                    _divider(),
                    _detailRow('Buyer', bid.buyerName),
                    _divider(),
                    _detailRow(
                      'Agreed Price',
                      'Rs. ${_fmt(bid.buyerOfferPrice)} / maund',
                    ),
                    _divider(),
                    _detailRow(
                      'Quantity',
                      '${listing.quantityMaund.toStringAsFixed(0)} maunds',
                    ),
                    _divider(),
                    _detailRow(
                      'Total Value',
                      'Rs. ${_fmt(totalPrice)}',
                      highlight: true,
                    ),
                    _divider(),
                    _detailRow(
                        'Pickup', listing.pickupLocation ?? '—'),
                  ],
                ),
              ),

              SizedBox(height: 36.h),

              // ── Back to home ────────────────────────────────
              SizedBox(
                width: double.infinity,
                height: 55.h,
                child: ElevatedButton(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppColors.deepGreen,
                    shape: RoundedRectangleBorder(
                        borderRadius:
                        BorderRadius.circular(12.r)),
                    elevation: 0,
                  ),
                  onPressed: () {
                    Navigator.pushReplacement(
                      context,
                      MaterialPageRoute(
                          builder: (_) => Marketplacepage()),
                    );
                  },
                  child: Text(
                    'Back to Home',
                    style: TextStyle(
                      fontSize: 16.sp,
                      fontWeight: FontWeight.bold,
                      color: AppColors.matWhite,
                    ),
                  ),
                ),
              ),
              SizedBox(height: 16.h),

              // ── Back to listing (stay and manage other bids) ─
              SizedBox(
                width: double.infinity,
                height: 48.h,
                child: OutlinedButton(
                  onPressed: () => Navigator.pop(context, true),
                  style: OutlinedButton.styleFrom(
                    shape: RoundedRectangleBorder(
                        borderRadius:
                        BorderRadius.circular(12.r)),
                  ),
                  child: Text(
                    'Back to Listing',
                    style: TextStyle(
                      fontSize: 15.sp,
                      fontWeight: FontWeight.w600,
                      color: const Color(0xFF1B4332),
                    ),
                  ),
                ),
              ),
              SizedBox(height: 24.h),
            ],
          ),
        ),
      ),
    );
  }

  Widget _detailRow(String label, String value, {bool highlight = false}) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(label,
            style: TextStyle(
                fontSize: 15.sp,
                fontWeight: FontWeight.w500,
                color: AppColors.matGrey600)),
        Text(value,
            style: TextStyle(
                fontSize: 15.sp,
                fontWeight: FontWeight.bold,
                color: highlight
                    ? const Color(0xFF1B4332)
                    : AppColors.matBlack87)),
      ],
    );
  }

  Widget _divider() => Divider(
      height: 28.h, color: AppColors.matGrey200, thickness: 1);
}

String _fmt(double price) => price
    .toStringAsFixed(0)
    .replaceAllMapped(RegExp(r'(\d)(?=(\d{3})+$)'), (m) => '${m[1]},');