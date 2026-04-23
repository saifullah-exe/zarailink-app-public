import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';

class CounterOffer extends StatefulWidget {
  final Map<String, String> data;
  final String listedPrice;

  const CounterOffer({
    Key? key,
    required this.data,
    required this.listedPrice,
  }) : super(key: key);

  @override
  State<CounterOffer> createState() => CounterState();
}

class CounterState extends State<CounterOffer> {

  final TextEditingController _priceController = TextEditingController();
  final TextEditingController _messageController = TextEditingController();

  // ── Design tokens (matching product details screen) ──
  static const Color _green = Color(0xFF2D6A4F);
  static const Color _amber = Color(0xFFF59E0B);
  static const Color _textDark = Color(0xFF1A1A1A);
  static const Color _textGrey = Color(0xFF6B7280);
  static const Color _border = Color(0xFFE5E7EB);
  static const Color _bg = Color(0xFFF9FAF8);

  @override
  void initState() {
    super.initState();
    // Pre-fill counter price as midpoint suggestion
    _priceController.text = 'Rs. ${widget.listedPrice}';
  }

  @override
  void dispose() {
    _priceController.dispose();
    _messageController.dispose();
    super.dispose();
  }

  /// Returns initials from buyer name for the avatar
  String _getInitials(String name) {
    final parts = name.trim().split(' ');
    if (parts.length >= 2) {
      return '${parts[0][0]}${parts[1][0]}'.toUpperCase();
    }
    return name.isNotEmpty ? name[0].toUpperCase() : '?';
  }

  @override
  Widget build(BuildContext context) {
    final buyerName = widget.data['name'] ?? 'Unknown Buyer';
    final rating = widget.data['rating'] ?? '4.5';
    final reviews = widget.data['reviews'] ?? '0';
    final offeredPrice = widget.data['offeredPrice'] ?? '0';
    final buyerType = widget.data['buyerType'] ?? 'Wholesaler';
    final buyerMessage = widget.data['message'] ?? '';

    return Scaffold(
      backgroundColor: _bg,
      appBar: AppBar(
        backgroundColor: Colors.white,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        leading: IconButton(
          icon: Icon(Icons.arrow_back, color: _textDark, size: 22.sp),
          onPressed: () => Navigator.pop(context),
        ),
        title: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text('🤝', style: TextStyle(fontSize: 18.sp)),
            SizedBox(width: 6.w),
            Text(
              'Bid Negotiation',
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
            _buildBuyerCard(buyerName, rating, reviews, buyerType),

            SizedBox(height: 14.h),
            _buildPriceCard(offeredPrice, buyerMessage),

            SizedBox(height: 20.h),

            _buildCounterFields(),

            SizedBox(height: 32.h),
            _buildSendButton(buyerName),

            SizedBox(height: 24.h),
          ],
        ),
      ),
    );
  }

  Widget _buildBuyerCard(
      String name, String rating, String reviews, String type) {
    return Container(
      width: double.infinity,
      padding: EdgeInsets.all(16.w),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14.r),
        border: Border.all(color: _border),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.04),
            blurRadius: 8,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Row(
        children: [
          Image.asset("${widget.data['photo']}",width: 70,),
          SizedBox(width: 12.w),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  name,
                  style: TextStyle(
                    fontSize: 15.sp,
                    fontWeight: FontWeight.w700,
                    color: _textDark,
                  ),
                ),
                SizedBox(height: 4.h),
                Row(
                  children: [
                    Icon(Icons.star_rounded,
                        color: _amber, size: 14.sp),
                    SizedBox(width: 3.w),
                    Text(
                      '$rating ($reviews reviews)',
                      style: TextStyle(
                        fontSize: 12.sp,
                        color: _textGrey,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                    SizedBox(width: 6.w),
                    Text('•',
                        style: TextStyle(
                            color: _textGrey, fontSize: 12.sp)),
                    SizedBox(width: 6.w),
                    Text(
                      type,
                      style: TextStyle(
                        fontSize: 12.sp,
                        color: _textGrey,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  // ─────────────────────────────────────────────
  // Price Comparison Card
  // ─────────────────────────────────────────────
  Widget _buildPriceCard(String offeredPrice, String buyerMessage) {
    return Container(
      width: double.infinity,
      padding: EdgeInsets.all(16.w),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14.r),
        border: Border.all(color: _border),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.04),
            blurRadius: 8,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Column(
        children: [
          // Your Listing Price row
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                'Your Listing Price',
                style: TextStyle(
                  fontSize: 13.sp,
                  color: _textGrey,
                  fontWeight: FontWeight.w500,
                ),
              ),
              Text(
                'Rs. ${widget.listedPrice}',
                style: TextStyle(
                  fontSize: 14.sp,
                  fontWeight: FontWeight.w700,
                  color: _textDark,
                ),
              ),
            ],
          ),
          SizedBox(height: 10.h),
          // Buyer Bid row
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                'Buyer Bid',
                style: TextStyle(
                  fontSize: 13.sp,
                  color: _textGrey,
                  fontWeight: FontWeight.w500,
                ),
              ),
              Text(
                'Rs. $offeredPrice',
                style: TextStyle(
                  fontSize: 14.sp,
                  fontWeight: FontWeight.w700,
                  color: _amber,
                ),
              ),
            ],
          ),
          // Buyer message (if any)
          if (buyerMessage.isNotEmpty) ...[
            SizedBox(height: 12.h),
            Divider(color: _border, height: 1),
            SizedBox(height: 12.h),
            Align(
              alignment: Alignment.centerLeft,
              child: Text(
                '"$buyerMessage"',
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

  Widget _buildCounterFields() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // Counter Price label
        Row(
          children: [
            Text('💬', style: TextStyle(fontSize: 14.sp)),
            SizedBox(width: 6.w),
            Text(
              'Counter Price',
              style: TextStyle(
                fontSize: 13.5.sp,
                fontWeight: FontWeight.w600,
                color: _textDark,
              ),
            ),
          ],
        ),
        SizedBox(height: 8.h),
        Container(
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(12.r),
            border: Border.all(color: _border),
          ),
          child: TextField(
            controller: _priceController,
            keyboardType: TextInputType.number,
            style: TextStyle(
              fontSize: 14.sp,
              fontWeight: FontWeight.w600,
              color: _textDark,
            ),
            decoration: InputDecoration(
              contentPadding:
              EdgeInsets.symmetric(horizontal: 14.w, vertical: 14.h),
              border: InputBorder.none,
              hintText: 'Rs. 0',
              hintStyle: TextStyle(
                fontSize: 14.sp,
                color: _textGrey,
              ),
            ),
          ),
        ),
        SizedBox(height: 16.h),
        Row(
          children: [
            Text('📋', style: TextStyle(fontSize: 14.sp)),
            SizedBox(width: 6.w),
            Text(
              'Message (optional)',
              style: TextStyle(
                fontSize: 13.5.sp,
                fontWeight: FontWeight.w600,
                color: _textDark,
              ),
            ),
          ],
        ),
        SizedBox(height: 8.h),
        Container(
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(12.r),
            border: Border.all(color: _border),
          ),
          child: TextField(
            controller: _messageController,
            maxLines: 4,
            style: TextStyle(
              fontSize: 13.5.sp,
              color: _textDark,
            ),
            decoration: InputDecoration(
              contentPadding:
              EdgeInsets.symmetric(horizontal: 14.w, vertical: 14.h),
              border: InputBorder.none,
              hintText: 'Your terms...',
              hintStyle: TextStyle(
                fontSize: 13.5.sp,
                color: _textGrey,
              ),
            ),
          ),
        ),
      ],
    );
  }

  // ─────────────────────────────────────────────
  // Bottom Send Button
  // ─────────────────────────────────────────────
  Widget _buildSendButton(String buyerName) {
    return SizedBox(
      width: double.infinity,
      height: 52.h,
      child: ElevatedButton(
        onPressed: () {
          setState(() {

          });
          print('done');
        },
        style: ElevatedButton.styleFrom(
          backgroundColor: _amber,
          foregroundColor: Colors.white,
          elevation: 0,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(14.r),
          ),
        ),
        child: Text(
          '📨  Send Counter Offer',
          style: TextStyle(
            fontSize: 15.sp,
            fontWeight: FontWeight.w700,
            letterSpacing: 0.2,
          ),
        ),
      ),
    );
  }
}
