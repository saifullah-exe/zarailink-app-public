import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import '../../../core/theme/app_theme.dart';

class HomePage extends StatefulWidget {
  State<StatefulWidget> createState() => HomeState();
}

class HomeState extends State<HomePage> {
  // ── Color aliases (matching project style) ──
  static const Color _bg = AppColors.floralWhite;
  static const Color _green = AppColors.pineGreen;
  static const Color _textDark = AppColors.almostBlack;
  static const Color _textGrey = AppColors.slate500;
  static const Color _border = AppColors.slate200;



  final List<Map<String, dynamic>> _recommended = [
    {
      'image': 'assets/images/wheatcrop.jpg',
      'tag': 'WHEAT',
      'tagColor': Color(0xFFF5A623),
      'name': 'Premium Amber Wheat',
      'location': 'Faisalabad, Punjab',
      'price': '4,200',
      'unit': '/40kg',
    },
    {
      'image': 'assets/images/mazie.webp',
      'tag': 'COTTON',
      'tagColor': Color(0xFF6BAF92),
      'name': 'Raw Seed Cotton',
      'location': 'Multan, Punjab',
      'price': '8,500',
      'unit': '/40kg',
    },
  ];

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: _bg,
      body: SafeArea(
        child: SingleChildScrollView(
          padding: EdgeInsets.symmetric(horizontal: 16.w, vertical: 16.h),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _buildGreeting(),
              SizedBox(height: 20.h),
              _buildStatsRow(),
              SizedBox(height: 12.h),
              _buildTotalSpentCard(),
              SizedBox(height: 20.h),
              _buildRecommendedSection(),
              SizedBox(height: 80.h),
            ],
          ),
        ),
      ),
    );
  }

  // ─────────────────────────────────────────────
  // Greeting
  // ─────────────────────────────────────────────
  Widget _buildGreeting() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Good morning,',
          style: TextStyle(
            fontSize: 14.sp,
            color: _textGrey,
            fontWeight: FontWeight.w400,
          ),
        ),
        SizedBox(height: 2.h),
        Text(
          'Welcome back, Alex!',
          style: TextStyle(
            fontSize: 24.sp,
            color: _textDark,
            fontWeight: FontWeight.w700,
          ),
        ),
      ],
    );
  }

  // ─────────────────────────────────────────────
  // Stats Row (Active Bids + Pending Orders)
  // ─────────────────────────────────────────────
  Widget _buildStatsRow() {
    return Row(
      children: [
        Expanded(
          child: _buildStatCard(
            icon: Icons.gavel_rounded,
            iconBg: AppColors.mintCream,
            iconColor: _green,
            value: '12',
            label: 'Active Bids',
          ),
        ),
        SizedBox(width: 12.w),
        Expanded(
          child: _buildStatCard(
            icon: Icons.local_shipping_outlined,
            iconBg: AppColors.orange50,
            iconColor: AppColors.orange800,
            value: '4',
            label: 'Pending Orders',
          ),
        ),
      ],
    );
  }

  Widget _buildStatCard({
    required IconData icon,
    required Color iconBg,
    required Color iconColor,
    required String value,
    required String label,
  }) {
    return Container(
      padding: EdgeInsets.all(14.w),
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
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 38.w,
            height: 38.w,
            decoration: BoxDecoration(
              color: iconBg,
              borderRadius: BorderRadius.circular(10.r),
            ),
            child: Icon(icon, color: iconColor, size: 20.sp),
          ),
          SizedBox(height: 10.h),
          Text(
            value,
            style: TextStyle(
              fontSize: 28.sp,
              fontWeight: FontWeight.w700,
              color: _textDark,
              height: 1.0,
            ),
          ),
          SizedBox(height: 4.h),
          Text(
            label,
            style: TextStyle(fontSize: 12.sp, color: _textGrey),
          ),
        ],
      ),
    );
  }

  // ─────────────────────────────────────────────
  // Total Spent Card
  // ─────────────────────────────────────────────
  Widget _buildTotalSpentCard() {
    return Container(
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
          Container(
            width: 38.w,
            height: 38.w,
            decoration: BoxDecoration(
              color: AppColors.orange50,
              borderRadius: BorderRadius.circular(10.r),
            ),
            child: Icon(Icons.receipt_long_outlined, color: AppColors.orange800, size: 20.sp),
          ),
          SizedBox(width: 14.w),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Rs 4.2M',
                  style: TextStyle(
                    fontSize: 22.sp,
                    fontWeight: FontWeight.w700,
                    color: _textDark,
                  ),
                ),
                Text(
                  'Total Spent (YTD)',
                  style: TextStyle(fontSize: 12.sp, color: _textGrey),
                ),
              ],
            ),
          ),
          Container(
            padding: EdgeInsets.symmetric(horizontal: 8.w, vertical: 4.h),
            decoration: BoxDecoration(
              color: AppColors.green50,
              borderRadius: BorderRadius.circular(8.r),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(Icons.arrow_upward, color: AppColors.green800, size: 12.sp),
                SizedBox(width: 2.w),
                Text(
                  '8%',
                  style: TextStyle(
                    fontSize: 12.sp,
                    fontWeight: FontWeight.w700,
                    color: AppColors.green800,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }


  // ─────────────────────────────────────────────
  // Recommended for You
  // ─────────────────────────────────────────────
  Widget _buildRecommendedSection() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(
              'Recommended for You',
              style: TextStyle(
                fontSize: 18.sp,
                fontWeight: FontWeight.w700,
                color: _textDark,
              ),
            ),
            Text(
              'View All',
              style: TextStyle(
                fontSize: 13.sp,
                fontWeight: FontWeight.w600,
                color: AppColors.soilBrown,
              ),
            ),
          ],
        ),
        SizedBox(height: 14.h),
        SizedBox(
          height: 220.h,
          child: ListView.separated(
            scrollDirection: Axis.horizontal,
            itemCount: _recommended.length,
            separatorBuilder: (_, __) => SizedBox(width: 12.w),
            itemBuilder: (context, index) =>
                _buildRecommendedCard(_recommended[index]),
          ),
        ),
      ],
    );
  }

  Widget _buildRecommendedCard(Map<String, dynamic> item) {
    return Container(
      width: 170.w,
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
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Image with tag overlay
          Stack(
            children: [
              ClipRRect(
                borderRadius: BorderRadius.vertical(top: Radius.circular(14.r)),
                child: Image.asset(
                  item['image'] as String,
                  height: 110.h,
                  width: double.infinity,
                  fit: BoxFit.cover,
                  errorBuilder: (_, __, ___) => Container(
                    height: 110.h,
                    color: AppColors.bone,
                    child: Icon(Icons.image, color: _textGrey, size: 28.sp),
                  ),
                ),
              ),
              // Favourite button
              Positioned(
                top: 8.h,
                right: 8.w,
                child: Container(
                  width: 28.w,
                  height: 28.w,
                  decoration: BoxDecoration(
                    color: AppColors.matWhite.withOpacity(0.9),
                    shape: BoxShape.circle,
                  ),
                  child: Icon(Icons.favorite_border, size: 15.sp, color: _textGrey),
                ),
              ),
              // Crop tag
              Positioned(
                bottom: 8.h,
                left: 8.w,
                child: Container(
                  padding: EdgeInsets.symmetric(horizontal: 8.w, vertical: 3.h),
                  decoration: BoxDecoration(
                    color: (item['tagColor'] as Color).withOpacity(0.9),
                    borderRadius: BorderRadius.circular(6.r),
                  ),
                  child: Text(
                    item['tag'] as String,
                    style: TextStyle(
                      fontSize: 9.sp,
                      fontWeight: FontWeight.w700,
                      color: AppColors.matWhite,
                    ),
                  ),
                ),
              ),
            ],
          ),
          Padding(
            padding: EdgeInsets.symmetric(horizontal: 10.w, vertical: 8.h),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  item['name'] as String,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 13.sp,
                    fontWeight: FontWeight.w600,
                    color: _textDark,
                    height: 1.3,
                  ),
                ),
                SizedBox(height: 4.h),
                Row(
                  children: [
                    Icon(Icons.location_on_outlined, size: 11.sp, color: _textGrey),
                    SizedBox(width: 2.w),
                    Expanded(
                      child: Text(
                        item['location'] as String,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(fontSize: 10.sp, color: _textGrey),
                      ),
                    ),
                  ],
                ),
                SizedBox(height: 5.h),
                Text(
                  'Asking Price',
                  style: TextStyle(fontSize: 10.sp, color: _textGrey),
                ),
                Text(
                  'Rs ${item['price']} ${item['unit']}',
                  style: TextStyle(
                    fontSize: 13.sp,
                    fontWeight: FontWeight.w700,
                    color: _textDark,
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