import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:zarailink_app/features/disease_detection/screens/dieasedetection.dart';
import 'package:zarailink_app/features/soil_analysis/screens/soilanalysis.dart';
import 'package:zarailink_app/features/zarai_bot/screens/askAiScreen.dart';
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
                  _buildCropCard(
                    name: 'Wheat',
                    stage: 'Tillering stage',
                    imagePath: 'assets/images/wheatcrop.jpg',
                    status: 'HEALTHY',
                    statusColor: AppColors.matGreenaccent100,
                    statusTextColor: AppColors.green800,
                    progress: 0.45,
                    progressColor: _green,
                  ),
                  SizedBox(height: 12.h),
                  _buildCropCard(
                    name: 'Cotton',
                    stage: 'Sowing stage',
                    imagePath: 'assets/images/mazie.webp', // fallback if no cotton image
                    status: 'IRRIGATION NEEDED',
                    statusColor: AppColors.orange50,
                    statusTextColor: AppColors.orange800,
                    progress: 0.15,
                    progressColor: AppColors.soilBrown,
                  ),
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
            CircleAvatar(
              radius: 20.r,
              backgroundColor: _border,
              child: Icon(Icons.person, color: _textGrey),
            ),
            SizedBox(width: 12.w),
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Assalam o Alaikum,',
                  style: TextStyle(
                    fontSize: 12.sp,
                    color: _textGrey,
                    fontWeight: FontWeight.w500,
                  ),
                ),
                Text(
                  'Ahmad',
                  style: TextStyle(
                    fontSize: 18.sp,
                    color: _green,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ],
            ),
          ],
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
        color: _green,
        borderRadius: BorderRadius.circular(16.r),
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
                    'Multan, Pakistan',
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
            'Partly Cloudy • High 31°',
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
              _buildForecastDay('Mon', Icons.wb_sunny, '30°'),
              _buildForecastDay('Tue', Icons.grain, '26°'),
              _buildForecastDay('Wed', Icons.cloud, '28°'),
              _buildForecastDay('Thu', Icons.wb_sunny, '31°'),
              _buildForecastDay('Fri', Icons.wb_sunny, '32°'),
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
      padding: EdgeInsets.symmetric(horizontal: 16.w, vertical: 12.h),
      decoration: BoxDecoration(
        color: _alertBg,
        borderRadius: BorderRadius.circular(8.r),
      ),
      child: Row(
        children: [
          Icon(Icons.warning_amber_rounded, color: _alertText, size: 24.sp),
          SizedBox(width: 12.w),
          Expanded(
            child: Text(
              'Heavy rain expected tomorrow. Check irrigation.',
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
          'Quick Actions',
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
              'Scan Soil',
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
              'Detect Disease',
              Icons.eco,
              AppColors.platinum,
              _textDark,
                  () {
                Navigator.push(
                  context,
                  MaterialPageRoute(builder: (_) => DiseaseDetection()),
                );
              },
            ),
            _buildActionItem(
              'Ask AI',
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
                color: bgColor,
                borderRadius: BorderRadius.circular(12.r),
                border: Border.all(color: _border),
              ),
              child: Icon(icon, color: iconColor, size: 28.sp),
            ),
            SizedBox(height: 8.h),
            Text(
              title,
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 11.sp,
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
          'My Crops',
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
    );
  }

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
  // Market Snapshot
  // ─────────────────────────────────────────────
  Widget _buildMarketSnapshot() {
    return Container(
      padding: EdgeInsets.all(16.w),
      decoration: BoxDecoration(
        color: AppColors.ivory,
        borderRadius: BorderRadius.circular(16.r),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(Icons.trending_up, color: _textDark, size: 20.sp),
              SizedBox(width: 8.w),
              Text(
                'Market Snapshot',
                style: TextStyle(
                  fontSize: 16.sp,
                  fontWeight: FontWeight.w700,
                  color: _textDark,
                ),
              ),
            ],
          ),
          SizedBox(height: 16.h),
          Row(
            children: [
              Expanded(
                child: _buildMarketCard('Wheat (100kg)', 'Rs. 4,200', true, '2%'),
              ),
              SizedBox(width: 12.w),
              Expanded(
                child: _buildMarketCard('Rice (100kg)', 'Rs. 8,500', false, null),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildMarketCard(String title, String price, bool isUp, String? percentage) {
    return Container(
      padding: EdgeInsets.all(12.w),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12.r),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            title,
            style: TextStyle(
              fontSize: 12.sp,
              color: _textGrey,
              fontWeight: FontWeight.w500,
            ),
          ),
          SizedBox(height: 8.h),
          Row(
            children: [
              Text(
                price,
                style: TextStyle(
                  fontSize: 16.sp,
                  fontWeight: FontWeight.w700,
                  color: _textDark,
                ),
              ),
              SizedBox(width: 4.w),
              if (isUp)
                Icon(Icons.arrow_upward, color: AppColors.successColor, size: 14.sp)
              else
                Icon(Icons.arrow_downward, color: AppColors.errorColor, size: 14.sp),
              if (percentage != null)
                Text(
                  percentage,
                  style: TextStyle(
                    fontSize: 11.sp,
                    fontWeight: FontWeight.w600,
                    color: AppColors.successColor,
                  ),
                ),
            ],
          ),
        ],
      ),
    );
  }

}
