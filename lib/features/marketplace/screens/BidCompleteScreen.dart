import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:zarailink_app/features/marketplace/screens/MarketPlacePage.dart';
import '../../../core/theme/app_theme.dart';



class BidPlacedScreen extends StatefulWidget {
  final Map<String, String> data;
  final String bidPrice;
  final String quantity;
  final String unit;
  final String note;

  const BidPlacedScreen({
    Key? key,
    required this.data,
    required this.bidPrice,
    required this.quantity,
    required this.unit,
    required this.note,
  }) : super(key: key);

  @override
  State<StatefulWidget> createState() => BidPlacedState();
}

class BidPlacedState extends State<BidPlacedScreen>
    with SingleTickerProviderStateMixin {
  late AnimationController animationController;
  late Animation<double> scaleAnimation;

  @override
  void initState() {
    super.initState();
    animationController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 700),
    )..repeat(reverse: true);

    scaleAnimation = Tween<double>(begin: 1.0, end: 1.08).animate(
      CurvedAnimation(parent: animationController, curve: Curves.easeInOut),
    );
  }

  @override
  void dispose() {
    animationController.dispose();
    super.dispose();
  }

  int get estimatedTotal {
    final bid = int.tryParse(widget.bidPrice.replaceAll(',', '')) ?? 0;
    final qty = int.tryParse(widget.quantity) ?? 0;
    return bid * qty;
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.matWhite,
      appBar: AppBar(
        backgroundColor: AppColors.matTransparent,
        surfaceTintColor: AppColors.matTransparent,
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.close, color: AppColors.matBlack),
          onPressed: () => Navigator.pop(context),
        ),
        title: Text(
          'Bid Submitted',
          style: TextStyle(
            fontSize: 18.sp,
            fontWeight: FontWeight.w700,
            color: AppColors.matBlack,
          ),
        ),
        centerTitle: true,
      ),
      body: SingleChildScrollView(
        child: Padding(
          padding: EdgeInsets.symmetric(horizontal: 24.w, vertical: 20.h),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              ScaleTransition(
                scale: scaleAnimation,
                child: Icon(
                  Icons.check_circle_rounded,
                  size: 100.sp,
                  color: AppColors.forestGreen,
                ),
              ),
              SizedBox(height: 8.h),
              Text(
                'Bid Placed Successfully!',
                style: TextStyle(
                  fontSize: 20.sp,
                  fontWeight: FontWeight.w800,
                  color: AppColors.almostBlack,
                ),
              ),
              SizedBox(height: 6.h),
              Text(
                'Your bid has been sent to the seller.\nThey will respond shortly.',
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: 13.sp,
                  color: AppColors.matGrey500,
                  height: 1.5,
                ),
              ),
              SizedBox(height: 28.h),
              Container(
                width: double.infinity,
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
                    _buildDetailRow('Seller', widget.data['name'] ?? '—'),
                    Divider(
                      height: 28.h,
                      color: AppColors.matGrey200,
                      thickness: 1,
                    ),
                    _buildDetailRow('Crop', widget.data['name'] ?? '—'),
                    Divider(
                      height: 28.h,
                      color: AppColors.matGrey200,
                      thickness: 1,
                    ),
                    _buildDetailRow(
                      'Bid Price',
                      'Rs. ${widget.bidPrice} / ${widget.data['unit'] ?? 'unit'}',
                    ),
                    Divider(
                      height: 28.h,
                      color: AppColors.matGrey200,
                      thickness: 1,
                    ),
                    _buildDetailRow(
                      'Quantity',
                      '${widget.quantity} ${widget.unit}',
                    ),
                    Divider(
                      height: 28.h,
                      color: AppColors.matGrey200,
                      thickness: 1,
                    ),
                    _buildDetailRow(
                      'Est. Total',
                      estimatedTotal > 0 ? 'Rs. $estimatedTotal' : '—',
                      valueColor: AppColors.forestGreen,
                      valueBold: true,
                    ),
                    if (widget.note.isNotEmpty) ...[
                      Divider(
                        height: 28.h,
                        color: AppColors.matGrey200,
                        thickness: 1,
                      ),
                      Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Text(
                            'Note',
                            style: TextStyle(
                              fontSize: 15.sp,
                              fontWeight: FontWeight.w500,
                              color: AppColors.matGrey600,
                            ),
                          ),
                          SizedBox(width: 16.w),
                          Flexible(
                            child: Text(
                              widget.note,
                              textAlign: TextAlign.right,
                              style: TextStyle(
                                fontSize: 15.sp,
                                fontWeight: FontWeight.w600,
                                color: AppColors.matBlack87,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ],
                ),
              ),
              SizedBox(height: 36.h),
              SizedBox(
                width: double.infinity,
                height: 55.h,
                child: ElevatedButton(
                  onPressed: () {
                    Navigator.pushReplacement(
                      context,
                      MaterialPageRoute(
                        builder: (context) => Marketplacepage(),
                      ),
                    );
                  },
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppColors.forestGreen,
                    elevation: 0,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(50.r),
                    ),
                  ),
                  child: Text(
                    'Back to Home',
                    style: TextStyle(
                      fontSize: 16.sp,
                      fontWeight: FontWeight.w700,
                      color: AppColors.matWhite,
                    ),
                  ),
                ),
              ),
              SizedBox(height: 30.h),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildDetailRow(
    String label,
    String value, {
    Color? valueColor,
    bool valueBold = false,
  }) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(
          label,
          style: TextStyle(
            fontSize: 15.sp,
            fontWeight: FontWeight.w500,
            color: AppColors.matGrey600,
          ),
        ),
        Text(
          value,
          style: TextStyle(
            fontSize: 15.sp,
            fontWeight: valueBold ? FontWeight.w800 : FontWeight.w600,
            color: valueColor ?? AppColors.matBlack87,
          ),
        ),
      ],
    );
  }
}
