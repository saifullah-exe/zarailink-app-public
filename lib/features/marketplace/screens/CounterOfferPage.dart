import 'package:zarailink_app/core/l10n/app_strings.dart';
import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';

import 'package:zarailink_app/features/marketplace/models/listing_model.dart';
import '../../../core/theme/app_theme.dart';
import '../services/listing_services.dart';


class CounterOffer extends StatefulWidget {
  final FarmerBidModel bid;
  final double listedPrice;
  final String? threadId; // negotiation thread ID — used for sendOffer API

  const CounterOffer({
    Key? key,
    required this.bid,
    required this.listedPrice,
    this.threadId,
  }) : super(key: key);

  @override
  State<CounterOffer> createState() => CounterState();
}

class CounterState extends State<CounterOffer> {
  final TextEditingController _priceController    = TextEditingController();
  final TextEditingController _messageController  = TextEditingController();
  bool _isSubmitting = false;

  static const Color _green    = AppColors.seaGreen;
  static const Color _amber    = AppColors.amber500;
  static const Color _textDark = AppColors.almostBlack;
  static const Color _textGrey = AppColors.slate500;
  static const Color _border   = AppColors.slate200;
  static const Color _bg       = AppColors.snow;

  @override
  void initState() {
    super.initState();
    // Pre-fill with the listing price as a suggested counter
    _priceController.text = widget.listedPrice.toStringAsFixed(0);
  }

  @override
  void dispose() {
    _priceController.dispose();
    _messageController.dispose();
    super.dispose();
  }

  // ── Send Counter via Negotiation API ─────────────────────────────────
  // If a threadId is available (from negotiation-based bids), calls
  // POST /negotiations/{thread_id}/offers to place a formal counter-offer.
  // Otherwise falls back to legacy rejectOffer / respondToBid.
  Future<void> _sendCounter() async {
    final raw          = _priceController.text.trim().replaceAll(',', '');
    final counterPrice = double.tryParse(raw);

    if (counterPrice == null || counterPrice <= 0) {
      _showSnack(context.tr('err_counter_valid'));
      return;
    }
    if (counterPrice > widget.listedPrice) {
      _showSnack(context.tr('err_counter_gt_list'));
      return;
    }
    if (counterPrice <= widget.bid.buyerOfferPrice) {
      _showSnack(context.tr('err_counter_le_offer'));
      return;
    }

    setState(() => _isSubmitting = true);
    try {
      final threadId = widget.threadId ?? widget.bid.threadId;

      if (threadId != null) {
        // ── Primary: send a formal counter-offer on the negotiation thread
        await ListingService.sendOffer(
          threadId:              threadId,
          offeredPricePkr:       counterPrice,
          offeredQuantityMaund:  widget.bid.buyerOfferPrice, // quantity context
          messageToOtherParty:   _messageController.text.trim().isNotEmpty
              ? _messageController.text.trim()
              : null,
        );
      } else if (widget.bid.offerId != null) {
        // ── Fallback: reject existing offer (signals buyer to re-bid)
        await ListingService.rejectOffer(widget.bid.offerId!);
      } else {
        // ── Legacy fallback
        await ListingService.respondToBid(
          bidId:  widget.bid.id,
          action: 'reject',
        );
      }

      if (!mounted) return;
      _showSnack(context.tr('counter_sent'));
      Navigator.pop(context, true);
    } catch (e) {
      if (mounted) _showSnack(context.tr('error_detail', {'error': '$e'}));
    } finally {
      if (mounted) setState(() => _isSubmitting = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: _bg,
      appBar: AppBar(
        backgroundColor: AppColors.matWhite,
        surfaceTintColor: AppColors.matTransparent,
        elevation: 0,
        leading: IconButton(
          icon: Icon(Icons.arrow_back, color: _textDark, size: 22.sp),
          onPressed: () => Navigator.pop(context, false),
        ),
        title: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text('🤝', style: TextStyle(fontSize: 18.sp)),
            SizedBox(width: 6.w),
            Text(
              context.tr('bid_negotiation'),
              style: TextStyle(
                fontSize: 17.sp,
                fontWeight: FontWeight.w700,
                color: _textDark,
              ),
            ),
          ],
        ),
        centerTitle: true,
      ),
      body: SingleChildScrollView(
        padding: EdgeInsets.symmetric(horizontal: 20.w, vertical: 16.h),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // ── Buyer card ───────────────────────────────────────────
            _buildBuyerCard(),
            SizedBox(height: 14.h),

            // ── Price comparison card ────────────────────────────────
            _buildPriceCard(),
            SizedBox(height: 20.h),

            // ── Counter input fields ─────────────────────────────────
            _buildCounterFields(),
            SizedBox(height: 32.h),

            // ── Send button ──────────────────────────────────────────
            _buildSendButton(),
            SizedBox(height: 24.h),
          ],
        ),
      ),
    );
  }

  // ── Buyer Card ────────────────────────────────────────────────────────
  Widget _buildBuyerCard() {
    return Container(
      width: double.infinity,
      padding: EdgeInsets.all(16.w),
      decoration: BoxDecoration(
        color: AppColors.matWhite,
        borderRadius: BorderRadius.circular(14.r),
        border: Border.all(color: _border),
        boxShadow: [
          BoxShadow(
            color: AppColors.matBlack.withOpacity(0.04),
            blurRadius: 8,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Row(
        children: [
          // Letter avatar
          CircleAvatar(
            radius: 28.r,
            backgroundColor: const Color(0xFF1B4332),
            child: Text(
              widget.bid.buyerName.isNotEmpty
                  ? widget.bid.buyerName[0].toUpperCase()
                  : 'B',
              style: TextStyle(
                fontSize: 20.sp,
                fontWeight: FontWeight.w700,
                color: Colors.white,
              ),
            ),
          ),
          SizedBox(width: 14.w),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  widget.bid.buyerName,
                  style: TextStyle(
                    fontSize: 15.sp,
                    fontWeight: FontWeight.w700,
                    color: _textDark,
                  ),
                ),
                SizedBox(height: 4.h),
                Row(children: [
                  Icon(Icons.star_rounded, color: _amber, size: 14.sp),
                  SizedBox(width: 3.w),
                  Text(
                    '${widget.bid.buyerRating.toStringAsFixed(1)} '
                        '${context.tr('reviews_count', {'n': '${widget.bid.buyerReviewCount}'})}',
                    style: TextStyle(
                      fontSize: 12.sp,
                      color: _textGrey,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                ]),
                SizedBox(height: 4.h),
                Text(
                  context.tr('round_n', {'n': '${widget.bid.roundNumber}'}),
                  style: TextStyle(fontSize: 11.sp, color: _textGrey),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  // ── Price Comparison Card ─────────────────────────────────────────────
  Widget _buildPriceCard() {
    return Container(
      width: double.infinity,
      padding: EdgeInsets.all(16.w),
      decoration: BoxDecoration(
        color: AppColors.matWhite,
        borderRadius: BorderRadius.circular(14.r),
        border: Border.all(color: _border),
        boxShadow: [
          BoxShadow(
            color: AppColors.matBlack.withOpacity(0.04),
            blurRadius: 8,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Column(
        children: [
          _priceRow(
            label: context.tr('your_listing_price'),
            value: context.tr('rs_amount', {'amount': _fmt(widget.listedPrice)}),
            valueColor: _textDark,
          ),
          SizedBox(height: 10.h),
          _priceRow(
            label: context.tr('buyers_offer'),
            value: context.tr('rs_amount', {'amount': _fmt(widget.bid.buyerOfferPrice)}),
            valueColor: _amber,
          ),
          // Previous agent counter (if any)
          if (widget.bid.agentCounterPrice != null) ...[
            SizedBox(height: 10.h),
            _priceRow(
              label: context.tr('previous_counter'),
              value: context.tr('rs_amount', {'amount': _fmt(widget.bid.agentCounterPrice!)}),
              valueColor: _green,
            ),
          ],
          // Buyer message (if any)
          if (widget.bid.buyerMessage != null &&
              widget.bid.buyerMessage!.isNotEmpty) ...[
            SizedBox(height: 12.h),
            Divider(color: _border, height: 1),
            SizedBox(height: 12.h),
            Align(
              alignment: Alignment.centerLeft,
              child: Text(
                '"${widget.bid.buyerMessage}"',
                style: TextStyle(
                  fontSize: 12.5.sp,
                  color: _textGrey,
                  fontStyle: FontStyle.italic,
                  height: 1.4,
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _priceRow({
    required String label,
    required String value,
    required Color valueColor,
  }) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(label,
            style: TextStyle(
                fontSize: 13.sp,
                color: _textGrey,
                fontWeight: FontWeight.w500)),
        Text(value,
            style: TextStyle(
                fontSize: 14.sp,
                fontWeight: FontWeight.w700,
                color: valueColor)),
      ],
    );
  }

  // ── Counter Input Fields ──────────────────────────────────────────────
  Widget _buildCounterFields() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(children: [
          Text('💬', style: TextStyle(fontSize: 14.sp)),
          SizedBox(width: 6.w),
          Text(
            context.tr('your_counter_price'),
            style: TextStyle(
              fontSize: 13.5.sp,
              fontWeight: FontWeight.w600,
              color: _textDark,
            ),
          ),
        ]),
        SizedBox(height: 8.h),
        Container(
          decoration: BoxDecoration(
            color: AppColors.matWhite,
            borderRadius: BorderRadius.circular(12.r),
            border: Border.all(color: _border),
          ),
          child: Row(
            children: [
              Padding(
                padding: EdgeInsets.only(left: 14.w),
                child: Text(context.tr('rs_dot'),
                    style: TextStyle(
                        fontSize: 14.sp,
                        fontWeight: FontWeight.w600,
                        color: _textDark)),
              ),
              Expanded(
                child: TextField(
                  controller: _priceController,
                  keyboardType: TextInputType.number,
                  style: TextStyle(
                      fontSize: 14.sp,
                      fontWeight: FontWeight.w600,
                      color: _textDark),
                  decoration: InputDecoration(
                    contentPadding: EdgeInsets.symmetric(
                        horizontal: 10.w, vertical: 14.h),
                    border: InputBorder.none,
                    hintText: '0',
                    hintStyle:
                    TextStyle(fontSize: 14.sp, color: _textGrey),
                  ),
                ),
              ),
            ],
          ),
        ),
        SizedBox(height: 6.h),
        // Range hint
        Text(
          context.tr('counter_range', {
            'min': _fmt(widget.bid.buyerOfferPrice),
            'max': _fmt(widget.listedPrice),
          }),
          style: TextStyle(fontSize: 11.sp, color: _textGrey),
        ),
        SizedBox(height: 16.h),

        Row(children: [
          Text('📋', style: TextStyle(fontSize: 14.sp)),
          SizedBox(width: 6.w),
          Text(
            context.tr('message_optional'),
            style: TextStyle(
              fontSize: 13.5.sp,
              fontWeight: FontWeight.w600,
              color: _textDark,
            ),
          ),
        ]),
        SizedBox(height: 8.h),
        Container(
          decoration: BoxDecoration(
            color: AppColors.matWhite,
            borderRadius: BorderRadius.circular(12.r),
            border: Border.all(color: _border),
          ),
          child: TextField(
            controller: _messageController,
            maxLines: 4,
            style: TextStyle(fontSize: 13.5.sp, color: _textDark),
            decoration: InputDecoration(
              contentPadding: EdgeInsets.symmetric(
                  horizontal: 14.w, vertical: 14.h),
              border: InputBorder.none,
              hintText: context.tr('counter_terms_hint'),
              hintStyle:
              TextStyle(fontSize: 13.5.sp, color: _textGrey),
            ),
          ),
        ),
      ],
    );
  }

  // ── Send Button ───────────────────────────────────────────────────────
  Widget _buildSendButton() {
    return SizedBox(
      width: double.infinity,
      height: 52.h,
      child: ElevatedButton(
        onPressed: _isSubmitting ? null : _sendCounter,
        style: ElevatedButton.styleFrom(
          backgroundColor: _amber,
          disabledBackgroundColor: _amber.withOpacity(0.6),
          foregroundColor: AppColors.matWhite,
          elevation: 0,
          shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(14.r)),
        ),
        child: _isSubmitting
            ? const CircularProgressIndicator(color: Colors.white)
            : Text(
          context.tr('send_counter_btn'),
          style: TextStyle(
            fontSize: 15.sp,
            fontWeight: FontWeight.w700,
            letterSpacing: 0.2,
          ),
        ),
      ),
    );
  }

  void _showSnack(String msg) => ScaffoldMessenger.of(context)
      .showSnackBar(SnackBar(content: Text(msg)));
}

String _fmt(double price) => price
    .toStringAsFixed(0)
    .replaceAllMapped(RegExp(r'(\d)(?=(\d{3})+$)'), (m) => '${m[1]},');