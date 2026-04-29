import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:zarailink_app/features/marketplace/screens/FarmerBidScreen.dart';
import '../../../core/theme/app_theme.dart';

class BuyProductDetails extends StatefulWidget {
  final Map<String, String> item;
  const BuyProductDetails({Key? key, required this.item}) : super(key: key);

  @override
  State<BuyProductDetails> createState() => _BuyProductDetailsState();
}

class _BuyProductDetailsState extends State<BuyProductDetails> {
  static const Color _green = AppColors.pineGreen;
  static const Color _greenLight = AppColors.green50;
  static const Color _textDark = AppColors.almostBlack;
  static const Color _textGrey = AppColors.slate500;
  static const Color _border = AppColors.slate200;
  static const Color _bg = AppColors.floralWhite;
  static const Color _tan = AppColors.wheat;

  @override
  Widget build(BuildContext context) {
    final item = widget.item;
    final name = item['name'] ?? 'Product';
    final price = item['price'] ?? '0';
    final quantity = item['quantity'] ?? '';
    final photo = item['photo'] ?? '';

    return Scaffold(
      backgroundColor: _bg,
      body: Stack(
        children: [
          SingleChildScrollView(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Stack(
                  children: [
                    Container(
                      height: 280.h,
                      width: double.infinity,
                      child: photo.isNotEmpty
                          ? Image.asset(
                              photo,
                              fit: BoxFit.cover,
                              errorBuilder: (_, __, ___) => _imagePlaceholder(),
                            )
                          : _imagePlaceholder(),
                    ),
                    Positioned(
                      top: 44.h,
                      left: 16.w,
                      child: GestureDetector(
                        onTap: () => Navigator.pop(context),
                        child: Container(
                          width: 38.w,
                          height: 38.w,
                          decoration: BoxDecoration(
                            color: AppColors.matWhite.withOpacity(0.92),
                            shape: BoxShape.circle,
                            boxShadow: [
                              BoxShadow(
                                color: AppColors.matBlack.withOpacity(0.12),
                                blurRadius: 8,
                                offset: const Offset(0, 2),
                              ),
                            ],
                          ),
                          child: Icon(
                            Icons.arrow_back_ios_new_rounded,
                            size: 16.sp,
                            color: _textDark,
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
                Container(
                  decoration: BoxDecoration(
                    color: AppColors.matWhite,
                    borderRadius: BorderRadius.vertical(
                      top: Radius.circular(24.r),
                    ),
                  ),
                  padding: EdgeInsets.fromLTRB(20.w, 24.h, 20.w, 120.h),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Expanded(
                            child: Text(
                              name,
                              style: TextStyle(
                                fontSize: 22.sp,
                                fontWeight: FontWeight.w800,
                                color: _textDark,
                              ),
                            ),
                          ),
                          SizedBox(width: 8.w),
                          Container(
                            padding: EdgeInsets.symmetric(
                              horizontal: 10.w,
                              vertical: 4.h,
                            ),
                            decoration: BoxDecoration(
                              color: _greenLight,
                              borderRadius: BorderRadius.circular(20.r),
                            ),
                            child: Text(
                              'Available',
                              style: TextStyle(
                                fontSize: 11.sp,
                                fontWeight: FontWeight.w600,
                                color: _green,
                              ),
                            ),
                          ),
                        ],
                      ),
                      SizedBox(height: 8.h),
                      Text(
                        'Rs. $price / 40 kg',
                        style: TextStyle(
                          fontSize: 18.sp,
                          fontWeight: FontWeight.w700,
                          color: _green,
                        ),
                      ),
                      SizedBox(height: 20.h),
                      Row(
                        children: [
                          _infoChip(
                            Icons.inventory_2_outlined,
                            'Stock',
                            quantity,
                          ),
                          SizedBox(width: 10.w),
                          _infoChip(
                            Icons.location_on_outlined,
                            'Location',
                            'Punjab, PK',
                          ),
                          SizedBox(width: 10.w),
                          _infoChip(Icons.star_rounded, 'Rating', '4.8 ★'),
                        ],
                      ),
                      SizedBox(height: 24.h),
                      Divider(color: _border, thickness: 1),
                      SizedBox(height: 20.h),
                      Text(
                        'Product Description',
                        style: TextStyle(
                          fontSize: 15.sp,
                          fontWeight: FontWeight.w700,
                          color: _textDark,
                        ),
                      ),
                      SizedBox(height: 8.h),
                      Text(
                        'This is a premium quality $name, freshly harvested and '
                        'carefully processed. Ideal for wholesale buyers looking '
                        'for consistent supply. Packaged in standard 40 kg bags. '
                        'Minimum order: 5 bags.',
                        style: TextStyle(
                          fontSize: 13.sp,
                          color: _textGrey,
                          height: 1.6,
                        ),
                      ),
                      SizedBox(height: 24.h),
                      Divider(color: _border, thickness: 1),
                      SizedBox(height: 20.h),
                      Text(
                        'Seller Information',
                        style: TextStyle(
                          fontSize: 15.sp,
                          fontWeight: FontWeight.w700,
                          color: _textDark,
                        ),
                      ),
                      SizedBox(height: 12.h),
                      Card(
                        elevation: 0,
                        color: _bg,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(14.r),
                          side: BorderSide(color: _border),
                        ),
                        child: Padding(
                          padding: EdgeInsets.all(14.w),
                          child: Row(
                            children: [
                              CircleAvatar(
                                radius: 22.r,
                                backgroundColor: _tan,
                                child: Icon(
                                  Icons.person_rounded,
                                  color: _green,
                                  size: 22.sp,
                                ),
                              ),
                              SizedBox(width: 12.w),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      'Muhammad Aslam',
                                      style: TextStyle(
                                        fontSize: 14.sp,
                                        fontWeight: FontWeight.w700,
                                        color: _textDark,
                                      ),
                                    ),
                                    Text(
                                      'Verified Farmer · Lahore, Punjab',
                                      style: TextStyle(
                                        fontSize: 12.sp,
                                        color: _textGrey,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              Icon(
                                Icons.verified_rounded,
                                color: _green,
                                size: 20.sp,
                              ),
                            ],
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          Positioned(
            left: 0,
            right: 0,
            bottom: 0,
            child: Container(
              padding: EdgeInsets.fromLTRB(20.w, 14.h, 20.w, 28.h),
              decoration: BoxDecoration(
                color: AppColors.matWhite,
                boxShadow: [
                  BoxShadow(
                    color: AppColors.matBlack.withOpacity(0.07),
                    blurRadius: 16,
                    offset: const Offset(0, -4),
                  ),
                ],
              ),
              child: SizedBox(
                width: double.infinity,
                height: 50.h,
                child: ElevatedButton(
                  onPressed: () {
                    Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (context) => FarmerBidScreen(data: item),
                      ),
                    );
                  },
                  style: ElevatedButton.styleFrom(
                    backgroundColor: _green,
                    foregroundColor: AppColors.matWhite,
                    elevation: 0,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14.r),
                    ),
                  ),
                  child: Text(
                    'Place Bid',
                    style: TextStyle(
                      fontSize: 16.sp,
                      fontWeight: FontWeight.w700,
                      letterSpacing: 0.4,
                    ),
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _imagePlaceholder() {
    return Container(
      color: AppColors.bone,
      child: Center(
        child: Icon(Icons.image_rounded, color: _textGrey, size: 48.sp),
      ),
    );
  }

  Widget _infoChip(IconData icon, String label, String value) {
    return Expanded(
      child: Container(
        padding: EdgeInsets.symmetric(horizontal: 10.w, vertical: 10.h),
        decoration: BoxDecoration(
          color: _bg,
          borderRadius: BorderRadius.circular(12.r),
          border: Border.all(color: _border),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Icon(icon, size: 14.sp, color: _green),
            SizedBox(height: 4.h),
            Text(
              label,
              style: TextStyle(fontSize: 10.sp, color: _textGrey),
            ),
            SizedBox(height: 2.h),
            Text(
              value,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontSize: 11.sp,
                fontWeight: FontWeight.w700,
                color: _textDark,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
