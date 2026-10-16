import 'package:zarailink_app/core/l10n/app_strings.dart';
import 'package:flutter/material.dart';
import 'package:zarailink_app/features/marketplace/screens/InsightsScreen.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:zarailink_app/features/disease_detection/screens/disease_scan_screen.dart';
import 'package:zarailink_app/features/soil_analysis/screens/soilanalysis.dart';
import 'package:zarailink_app/features/zarai_bot/screens/askAiScreen.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:zarailink_app/features/marketplace/models/listing_model.dart';
import 'package:zarailink_app/features/marketplace/services/listing_services.dart';
import 'package:zarailink_app/features/marketplace/screens/MarketPlacePage.dart';
import '../../../core/theme/app_theme.dart';
class HomeScreen extends StatefulWidget {
  const HomeScreen({Key? key}) : super(key: key);

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  static const Color _bg = AppColors.floralWhite;
  static const Color _green = AppColors.pineGreen;
  static const Color _textDark = AppColors.almostBlack;
  static const Color _textGrey = AppColors.slate500;
  static const Color _border = AppColors.slate200;
  static const Color _alertBg = AppColors.red50;
  static const Color _alertText = AppColors.red800;
  static const Color _orangeLight = AppColors.orange50;
  static const Color _orangeDark = AppColors.orange800;

  String _userName = '';
  List<ListingModel> _listings = [];
  bool _listingsLoading = true;

  @override
  void initState() {
    super.initState();
    _loadData();
  }

  Future<void> _loadData() async {
    final prefs = await SharedPreferences.getInstance();
    // Guard against empty string — only use the value if it's non-blank
    final rawName = prefs.getString('user_name')?.trim() ??
                    prefs.getString('full_name')?.trim() ?? '';
    setState(() => _userName = rawName.isNotEmpty ? rawName : 'Farmer');

    try {
      final listings = await ListingService.getMyListings();
      if (mounted) setState(() {
        _listings = listings;
        _listingsLoading = false;
      });
    } catch (_) {
      if (mounted) setState(() => _listingsLoading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
        backgroundColor: _bg,
        floatingActionButton: FloatingActionButton(
          onPressed: () {},
          backgroundColor: _green,
          child: Icon(Icons.mic, color: Colors.white, size: 28.sp),
        ),
        body: SafeArea(
            child: SingleChildScrollView(
              padding: EdgeInsets.symmetric(horizontal: 16.w, vertical: 12.h),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _buildHeader(),
                  SizedBox(height: 24.h),
                  _buildWeatherCard(),
                  SizedBox(height: 16.h),
                  _buildAlertBanner(),
                  SizedBox(height: 24.h),
                  _buildQuickActions(),
                  SizedBox(height: 24.h),
                  _buildMyCropsHeader(),
                  SizedBox(height: 12.h),
                  _buildDynamicCrops(),
                  SizedBox(height: 24.h),
                  _buildMarketSnapshot(),
                  SizedBox(height: 80.h), // Spacing for FAB/BottomNav
                ],
              ),
            )
        )
    );
  }

  // ─────────────────────────────────────────────
  // Header
  // ─────────────────────────────────────────────
  Widget _buildHeader() {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Row(
          children: [
            Container(
              padding: EdgeInsets.all(2.w),
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                border: Border.all(color: _green.withOpacity(0.3), width: 2),
              ),
              child: CircleAvatar(
                radius: 22.r,
                backgroundColor: AppColors.matGreenaccent100 ?? Colors.green.shade50,
                child: Icon(Icons.person, color: _green, size: 24.sp),
              ),
            ),
            SizedBox(width: 12.w),
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  context.tr('welcome_back'),
                  style: TextStyle(
                    fontSize: 13.sp,
                    color: _textGrey,
                    fontWeight: FontWeight.w500,
                  ),
                ),
                Text(
                  _userName.isNotEmpty ? _userName : context.tr('farmer'),
                  style: TextStyle(
                    fontSize: 20.sp,
                    color: _textDark,
                    fontWeight: FontWeight.w800,
                    letterSpacing: -0.5,
                  ),
                ),
              ],
            ),
          ],
        ),
        Container(
          padding: EdgeInsets.all(10.w),
          decoration: BoxDecoration(
            color: Colors.white,
            shape: BoxShape.circle,
            boxShadow: [
              BoxShadow(
                color: Colors.black.withOpacity(0.04),
                blurRadius: 8,
                offset: const Offset(0, 4),
              ),
            ],
            border: Border.all(color: _border.withOpacity(0.5)),
          ),
          child: Icon(Icons.notifications_none_rounded, color: _textDark, size: 22.sp),
        ),
      ],
    );
  }

  // ─────────────────────────────────────────────
  // Weather Card
  // ─────────────────────────────────────────────
  Widget _buildWeatherCard() {
    return Container(
      padding: EdgeInsets.all(16.w),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: [AppColors.pineGreen, AppColors.forestGreen],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(16.r),
        boxShadow: [
          BoxShadow(
            color: AppColors.pineGreen.withValues(alpha: 0.3),
            blurRadius: 12,
            offset: Offset(0, 6),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Location & Icon
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Row(
                children: [
                  Icon(Icons.location_on, color: Colors.white70, size: 16.sp),
                  SizedBox(width: 4.w),
                  Text(
                    context.tr('demo_city'),
                    style: TextStyle(
                      color: Colors.white70,
                      fontSize: 13.sp,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                ],
              ),
              Icon(Icons.cloud_queue, color: Colors.white, size: 36.sp),
            ],
          ),
          SizedBox(height: 8.h),
          // Temp
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                '28',
                style: TextStyle(
                  color: Colors.white,
                  fontSize: 48.sp,
                  fontWeight: FontWeight.w600,
                  height: 1.0,
                ),
              ),
              Text(
                '°',
                style: TextStyle(
                  color: Colors.white,
                  fontSize: 40.sp,
                  fontWeight: FontWeight.w300,
                  height: 1.0,
                ),
              ),
              Padding(
                padding: EdgeInsets.only(top: 8.h, left: 4.w),
                child: Text(
                  'C',
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 16.sp,
                  ),
                ),
              ),
            ],
          ),
          SizedBox(height: 4.h),
          Text(
            context.tr('demo_weather'),
            style: TextStyle(
              color: Colors.white,
              fontSize: 14.sp,
              fontWeight: FontWeight.w400,
            ),
          ),
          SizedBox(height: 16.h),
          Divider(color: Colors.white24, thickness: 1),
          SizedBox(height: 12.h),
          // Weekly Forecast
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              _buildForecastDay(context.tr('day_mon'), Icons.wb_sunny, '30°'),
              _buildForecastDay(context.tr('day_tue'), Icons.grain, '26°'),
              _buildForecastDay(context.tr('day_wed'), Icons.cloud, '28°'),
              _buildForecastDay(context.tr('day_thu'), Icons.wb_sunny, '31°'),
              _buildForecastDay(context.tr('day_fri'), Icons.wb_sunny, '32°'),
            ],
          )
        ],
      ),
    );
  }

  Widget _buildForecastDay(String day, IconData icon, String temp) {
    return Column(
      children: [
        Text(
          day,
          style: TextStyle(color: Colors.white70, fontSize: 12.sp),
        ),
        SizedBox(height: 8.h),
        Icon(icon, color: Colors.white, size: 20.sp),
        SizedBox(height: 8.h),
        Text(
          temp,
          style: TextStyle(color: Colors.white, fontSize: 13.sp, fontWeight: FontWeight.w600),
        ),
      ],
    );
  }

  // ─────────────────────────────────────────────
  // Alert Banner
  // ─────────────────────────────────────────────
  Widget _buildAlertBanner() {
    return Container(
      padding: EdgeInsets.symmetric(horizontal: 16.w, vertical: 14.h),
      decoration: BoxDecoration(
        color: _alertBg,
        borderRadius: BorderRadius.circular(12.r),
        border: Border.all(color: _alertText.withOpacity(0.2), width: 1),
      ),
      child: Row(
        children: [
          Icon(Icons.warning_amber_rounded, color: _alertText, size: 24.sp),
          SizedBox(width: 12.w),
          Expanded(
            child: Text(
              context.tr('demo_alert'),
              style: TextStyle(
                color: _alertText,
                fontSize: 13.sp,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        ],
      ),
    );
  }

  // ─────────────────────────────────────────────
  // Quick Actions
  // ─────────────────────────────────────────────
  Widget _buildQuickActions() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          context.tr('quick_actions'),
          style: TextStyle(
            fontSize: 18.sp,
            fontWeight: FontWeight.w700,
            color: _textDark,
          ),
        ),
        SizedBox(height: 16.h),
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _buildActionItem(
              context.tr('scan_soil'),
              Icons.qr_code_scanner,
              AppColors.platinum,
              _textDark,
                  () {
                Navigator.push(
                  context,
                  MaterialPageRoute(builder: (_) => SoilAnalysis()),
                );
              },
            ),
            _buildActionItem(
              context.tr('detect_disease'),
              Icons.eco,
              AppColors.platinum,
              _textDark,
                  () {
                Navigator.push(
                  context,
                  MaterialPageRoute(builder: (_) => const DiseaseScanScreen()),
                );
              },
            ),
            _buildActionItem(
              context.tr('ask_ai'),
              Icons.smart_toy,
              AppColors.platinum,
              _textDark,
                  () {
                Navigator.push(
                  context,
                  MaterialPageRoute(builder: (_) => Askaiscreen()),
                );
              },
            ),
            _buildActionItem(
              context.tr('market'),
              Icons.storefront_outlined,
              AppColors.platinum,
              _textDark,
                  () {
                Navigator.push(
                  context,
                  MaterialPageRoute(builder: (_) => Marketplacepage()),
                );
              },
            ),

          ],
        ),
      ],
    );
  }

  Widget _buildActionItem(
      String title,
      IconData icon,
      Color bgColor,
      Color iconColor,
      VoidCallback onTap,
      ) {
    return InkWell(
      onTap: onTap,
      child: SizedBox(
        width: 72.w,
        child: Column(
          children: [
              Container(
                height: 60.w,
                width: 60.w,
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(16.r),
                  boxShadow: [
                    BoxShadow(
                      color: AppColors.matBlack.withOpacity(0.04),
                      blurRadius: 8,
                      offset: const Offset(0, 4),
                    ),
                  ],
                  border: Border.all(color: _border.withOpacity(0.5)),
                ),
                child: Center(
                  child: Icon(icon, color: iconColor, size: 28.sp),
                ),
              ),
              SizedBox(height: 8.h),
              Text(
                title,
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: 12.sp,
                color: _textDark,
                fontWeight: FontWeight.w500,
                height: 1.2,
              ),
            ),
          ],
        ),
      ),
    );
  }
  // ─────────────────────────────────────────────
  // My Crops Header
  // ─────────────────────────────────────────────
  Widget _buildMyCropsHeader() {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(
          context.tr('my_crops'),
          style: TextStyle(
            fontSize: 18.sp,
            fontWeight: FontWeight.w700,
            color: _textDark,
          ),
        ),
        Text(
          context.tr('view_all'),
          style: TextStyle(
            fontSize: 13.sp,
            fontWeight: FontWeight.w600,
            color: AppColors.soilBrown,
          ),
        ),
      ],
    );
  }

  // ─────────────────────────────────────────────
  // Dynamic Crop Listings from API
  // ─────────────────────────────────────────────
  Widget _buildDynamicCrops() {
    if (_listingsLoading) {
      return Center(
        child: Padding(
          padding: EdgeInsets.symmetric(vertical: 24.h),
          child: CircularProgressIndicator(color: _green, strokeWidth: 2),
        ),
      );
    }

    if (_listings.isEmpty) {
      return Container(
        padding: EdgeInsets.symmetric(vertical: 24.h, horizontal: 16.w),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(12.r),
          border: Border.all(color: _border),
        ),
        child: Column(
          children: [
            Icon(Icons.eco_outlined, size: 36.sp, color: _textGrey),
            SizedBox(height: 8.h),
            Text(
              context.tr('no_listings'),
              style: TextStyle(fontSize: 14.sp, color: _textGrey, fontWeight: FontWeight.w600),
            ),
            SizedBox(height: 4.h),
            Text(
              context.tr('no_listings_home'),
              textAlign: TextAlign.center,
              style: TextStyle(fontSize: 12.sp, color: _textGrey),
            ),
          ],
        ),
      );
    }

    return Column(
      children: _listings.map((l) => Padding(
        padding: EdgeInsets.only(bottom: 12.h),
        child: _buildListingCard(l),
      )).toList(),
    );
  }

  Widget _buildListingCard(ListingModel listing) {
    final isActive = listing.status == 'active';
    final statusLabel = listing.status.toUpperCase();
    final statusColor = isActive ? AppColors.matGreenaccent100 : AppColors.orange50;
    final statusTextColor = isActive ? AppColors.green800 : AppColors.orange800;

    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12.r),
        border: Border.all(color: _border),
      ),
      child: Row(
        children: [
          // Thumbnail
          ClipRRect(
            borderRadius: BorderRadius.horizontal(left: Radius.circular(12.r)),
            child: listing.imageUrl != null
                ? Image.network(
                    listing.imageUrl!,
                    width: 96.w,
                    height: 96.h,
                    fit: BoxFit.cover,
                    errorBuilder: (_, __, ___) => _cropFallback(),
                  )
                : _cropFallback(),
          ),
          Expanded(
            child: Padding(
              padding: EdgeInsets.all(12.w),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Expanded(
                        child: Text(
                          listing.variety != null
                              ? '${context.trValue(listing.cropType)} (${listing.variety})'
                              : context.trValue(listing.cropType),
                          style: TextStyle(
                            fontSize: 15.sp,
                            fontWeight: FontWeight.w700,
                            color: _textDark,
                          ),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                      SizedBox(width: 6.w),
                      Container(
                        padding: EdgeInsets.symmetric(horizontal: 7.w, vertical: 3.h),
                        decoration: BoxDecoration(
                          color: statusColor,
                          borderRadius: BorderRadius.circular(20.r),
                        ),
                        child: Text(
                          statusLabel,
                          style: TextStyle(
                            fontSize: 8.sp,
                            fontWeight: FontWeight.w700,
                            color: statusTextColor,
                          ),
                        ),
                      ),
                    ],
                  ),
                  SizedBox(height: 4.h),
                  Text(
                    context.tr('price_per_maund', {'price': listing.unitPricePkr.toStringAsFixed(0)}),
                    style: TextStyle(
                      fontSize: 13.sp,
                      color: _green,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  SizedBox(height: 2.h),
                  Text(
                    '${context.tr('qty_maunds', {'qty': listing.quantityMaund.toStringAsFixed(0)})} • ${context.trValue(listing.qualityGrade)}',
                    style: TextStyle(fontSize: 11.sp, color: _textGrey),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _cropFallback() => Container(
    width: 96.w,
    height: 96.h,
    color: AppColors.green50,
    child: Icon(Icons.eco_rounded, color: _green, size: 32.sp),
  );



  // ─────────────────────────────────────────────
  // Crop Card
  // ─────────────────────────────────────────────
  Widget _buildCropCard({
    required String name,
    required String stage,
    required String imagePath,
    required String status,
    required Color statusColor,
    required Color statusTextColor,
    required double progress,
    required Color progressColor,
  }) {
    return Container(
      height: 96.h,
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12.r),
        border: Border.all(color: _border),
      ),
      child: Row(
        children: [
          ClipRRect(
            borderRadius: BorderRadius.horizontal(left: Radius.circular(12.r)),
            child: Image.asset(
              imagePath,
              width: 96.w,
              height: 96.h,
              fit: BoxFit.cover,
              errorBuilder: (_, __, ___) => Container(
                width: 96.w,
                height: 96.h,
                color: AppColors.bone,
                child: Icon(Icons.image, color: _textGrey),
              ),
            ),
          ),
          Expanded(
            child: Padding(
              padding: EdgeInsets.all(12.w),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        name,
                        style: TextStyle(
                          fontSize: 16.sp,
                          fontWeight: FontWeight.w600,
                          color: _textDark,
                        ),
                      ),
                      Container(
                        padding: EdgeInsets.symmetric(horizontal: 8.w, vertical: 4.h),
                        decoration: BoxDecoration(
                          color: statusColor,
                          borderRadius: BorderRadius.circular(20.r),
                        ),
                        child: Text(
                          status,
                          style: TextStyle(
                            fontSize: 9.sp,
                            fontWeight: FontWeight.w700,
                            color: statusTextColor,
                          ),
                        ),
                      ),
                    ],
                  ),
                  SizedBox(height: 4.h),
                  Text(
                    stage,
                    style: TextStyle(
                      fontSize: 12.sp,
                      color: _textGrey,
                    ),
                  ),
                  Spacer(),
                  Row(
                    children: [
                      Expanded(
                        child: ClipRRect(
                          borderRadius: BorderRadius.circular(4.r),
                          child: LinearProgressIndicator(
                            value: progress,
                            backgroundColor: AppColors.borderColor,
                            valueColor: AlwaysStoppedAnimation<Color>(progressColor),
                            minHeight: 6.h,
                          ),
                        ),
                      ),
                      SizedBox(width: 8.w),
                      Text(
                        '${(progress * 100).toInt()}%',
                        style: TextStyle(
                          fontSize: 11.sp,
                          color: _textDark,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  // ─────────────────────────────────────────────
  // Market Insights
  // ─────────────────────────────────────────────
  Widget _buildMarketSnapshot() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Expanded(
              child: Row(
                children: [
                  Container(
                    padding: EdgeInsets.all(8.w),
                    decoration: BoxDecoration(
                      color: AppColors.green50,
                      borderRadius: BorderRadius.circular(8.r),
                    ),
                    child: Icon(Icons.insights_rounded, color: _green, size: 20.sp),
                  ),
                  SizedBox(width: 12.w),
                  Flexible(
                    child: Text(
                      context.tr('market_insights'),
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 18.sp,
                        fontWeight: FontWeight.w700,
                        color: _textDark,
                      ),
                    ),
                  ),
                ],
              ),
            ),
            GestureDetector(
              onTap: () => Navigator.push(
                  context, MaterialPageRoute(builder: (_) => const Insightscreen())),
              child: Text(
                context.tr('see_all'),
                style: TextStyle(
                  fontSize: 13.sp,
                  fontWeight: FontWeight.w600,
                  color: _green,
                ),
              ),
            ),
          ],
        ),
        SizedBox(height: 16.h),
        SizedBox(
          height: 150.h, // room for the card text on short screens
          child: ListView(
            scrollDirection: Axis.horizontal,
            clipBehavior: Clip.none,
            children: [
              _buildEnhancedMarketCard('Wheat', 'Rs. 4,200', '+2.5%', true, 'maund', Icons.grass),
              SizedBox(width: 16.w),
              _buildEnhancedMarketCard('Rice (Basmati)', 'Rs. 8,500', '-1.2%', false, 'maund', Icons.eco),
              SizedBox(width: 16.w),
              _buildEnhancedMarketCard('Cotton', 'Rs. 9,000', '+5.0%', true, 'maund', Icons.cloud),
              SizedBox(width: 16.w),
              _buildEnhancedMarketCard('Sugarcane', 'Rs. 450', '+0.5%', true, '40kg', Icons.spa),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildEnhancedMarketCard(String cropName, String price, String trend, bool isUp, String unit, IconData icon) {
    final title = context.trValue(cropName);
    return Container(
      width: 160.w,
      padding: EdgeInsets.all(16.w),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16.r),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.04),
            blurRadius: 10,
            offset: Offset(0, 4),
          ),
        ],
        border: Border.all(color: _border, width: 0.5),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Container(
                padding: EdgeInsets.all(8.w),
                decoration: BoxDecoration(
                  color: AppColors.floralWhite,
                  shape: BoxShape.circle,
                ),
                child: Icon(icon, color: AppColors.soilBrown, size: 16.sp),
              ),
              Container(
                padding: EdgeInsets.symmetric(horizontal: 8.w, vertical: 4.h),
                decoration: BoxDecoration(
                  color: isUp ? AppColors.matGreenaccent100.withValues(alpha: 0.3) : AppColors.red50,
                  borderRadius: BorderRadius.circular(20.r),
                ),
                child: Row(
                  children: [
                    Icon(
                      isUp ? Icons.arrow_upward_rounded : Icons.arrow_downward_rounded,
                      color: isUp ? AppColors.green800 : AppColors.red800,
                      size: 12.sp,
                    ),
                    SizedBox(width: 2.w),
                    Text(
                      trend,
                      style: TextStyle(
                        fontSize: 10.sp,
                        fontWeight: FontWeight.w700,
                        color: isUp ? AppColors.green800 : AppColors.red800,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                title,
                style: TextStyle(
                  fontSize: 14.sp,
                  color: _textGrey,
                  fontWeight: FontWeight.w500,
                ),
              ),
              SizedBox(height: 4.h),
              Row(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Flexible(
                    child: Text(
                      price,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 18.sp,
                        fontWeight: FontWeight.w700,
                        color: _textDark,
                      ),
                    ),
                  ),
                  Text(
                    ' / $unit',
                    style: TextStyle(
                      fontSize: 11.sp,
                      fontWeight: FontWeight.w500,
                      color: _textGrey,
                    ),
                  ),
                ],
              ),
            ],
          ),
        ],
      ),
    );
  }
}
