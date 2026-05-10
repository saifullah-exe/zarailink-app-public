import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import '../../../core/theme/app_theme.dart';

class DiseaseDetection extends StatefulWidget {
  const DiseaseDetection({Key? key}) : super(key: key);

  @override
  State<StatefulWidget> createState() => DiseaseState();
}

class DiseaseState extends State<DiseaseDetection> {
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.ivory,
      body: SafeArea(
        child: SingleChildScrollView(
          padding: EdgeInsets.symmetric(horizontal: 20.w, vertical: 20.h),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // ── Header ──────────────────────────────────────────────
              Text(
                "Crop Disease Detection",
                style: TextStyle(
                  fontSize: 28.sp,
                  fontWeight: FontWeight.w800,
                  color: AppColors.almostBlack,
                  letterSpacing: -0.5,
                ),
              ),
              SizedBox(height: 6.h),
              Text(
                "Identify threats and protect your yield in\nseconds.",
                style: TextStyle(
                  fontSize: 14.sp,
                  color: AppColors.matGrey600,
                  height: 1.4,
                ),
              ),
              SizedBox(height: 24.h),

              _buildDropDown(),
              SizedBox(height: 24.h),
              _buildScanNowCard(),
              SizedBox(height: 28.h),

              // ── How to take a good scan ─────────────────────────────
              Text(
                "How to take a good scan",
                style: TextStyle(
                  fontSize: 18.sp,
                  fontWeight: FontWeight.w700,
                  color: AppColors.almostBlack,
                ),
              ),
              SizedBox(height: 16.h),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  _buildInstructionCard(Icons.straighten, "15cm\nDistance"),
                  _buildInstructionCard(Icons.wb_sunny_outlined, "Clear\nLighting"),
                  _buildInstructionCard(Icons.center_focus_weak, "Center\nFocus"),
                ],
              ),
              SizedBox(height: 28.h),

              // ── Recent Scans ────────────────────────────────────────
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    "Recent Scans",
                    style: TextStyle(
                      fontSize: 18.sp,
                      fontWeight: FontWeight.w700,
                      color: AppColors.almostBlack,
                    ),
                  ),
                  Text(
                    "View All",
                    style: TextStyle(
                      fontSize: 13.sp,
                      fontWeight: FontWeight.w600,
                      color: AppColors.forestGreen,
                    ),
                  ),
                ],
              ),
              SizedBox(height: 16.h),

              // Recent Scans List
              _buildRecentScanCard(
                imagePath: 'assets/images/wheatcrop.jpg',
                title: "Wheat",
                date: "Oct 12",
                diseaseText: "Leaf Rust - 87%",
                diseaseColor: AppColors.errorColor,
                suggestionText: "Immediate treatment recommended",
                suggestionIcon: Icons.info,
              ),
              _buildRecentScanCard(
                imagePath: 'assets/images/tomato.jpg', // Placeholder image name
                title: "Tomato",
                date: "Oct 10",
                diseaseText: "Healthy - 94%",
                diseaseColor: AppColors.almostBlack,
                suggestionText: "Optimal growth conditions",
                suggestionIcon: Icons.check_circle,
              ),
              _buildRecentScanCard(
                imagePath: 'assets/images/cotton.jpg', // Placeholder image name
                title: "Cotton",
                date: "Oct 05",
                diseaseText: "Blight - 62%",
                diseaseColor: const Color(0xFF8D6E63), // Brown/Orange
                suggestionText: "Monitor spread over next 48h",
                suggestionIcon: Icons.warning_rounded,
              ),
              SizedBox(height: 40.h),
            ],
          ),
        ),
      ),
    );
  }

  // ─────────────────────────────────────────────────────────────────────────────
  // Scan Now Card
  // ─────────────────────────────────────────────────────────────────────────────
  Widget _buildScanNowCard() {
    return Container(
      width: double.infinity,
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: [
            AppColors.pineGreen,
            AppColors.veryDarkGreen,
          ],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(16.r),
        boxShadow: [
          BoxShadow(
            color: AppColors.pineGreen.withOpacity(0.3),
            blurRadius: 12,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Stack(
        children: [
          // Optional: Decorative icon/pattern on the right
          Positioned(
            right: -20.w,
            bottom: -20.h,
            child: Icon(
              Icons.eco,
              size: 150.sp,
              color: AppColors.matWhite.withOpacity(0.05),
            ),
          ),
          Padding(
            padding: EdgeInsets.all(24.w),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  "Scan Now",
                  style: TextStyle(
                    fontSize: 22.sp,
                    fontWeight: FontWeight.w700,
                    color: AppColors.matWhite,
                  ),
                ),
                SizedBox(height: 12.h),
                Text(
                  "AI-powered\ndiagnosis for 30+\ncrop varieties",
                  style: TextStyle(
                    fontSize: 13.sp,
                    fontWeight: FontWeight.w500,
                    color: AppColors.matWhite.withOpacity(0.85),
                    height: 1.4,
                  ),
                ),
                SizedBox(height: 24.h),
                ElevatedButton.icon(
                  onPressed: () {

                  },
                  icon: Icon(Icons.camera_alt, color: AppColors.almostBlack, size: 20.sp),
                  label: Text(
                    "Open Camera",
                    style: TextStyle(
                      fontSize: 14.sp,
                      fontWeight: FontWeight.w600,
                      color: AppColors.almostBlack,
                    ),
                  ),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppColors.matWhite,
                    foregroundColor: AppColors.almostBlack,
                    elevation: 0,
                    padding: EdgeInsets.symmetric(horizontal: 20.w, vertical: 12.h),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(30.r),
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

  // ─────────────────────────────────────────────────────────────────────────────
  // Instruction Card
  // ─────────────────────────────────────────────────────────────────────────────
  Widget _buildInstructionCard(IconData icon, String text) {
    return Container(
      width: 100.w,
      padding: EdgeInsets.symmetric(vertical: 16.h),
      decoration: BoxDecoration(
        color: AppColors.floralWhite,
        borderRadius: BorderRadius.circular(12.r),
        border: Border.all(color: AppColors.slate200),
      ),
      child: Column(
        children: [
          Container(
            padding: EdgeInsets.all(10.w),
            decoration: BoxDecoration(
              color: AppColors.wheat, // Light orange/peach
              shape: BoxShape.circle,
            ),
            child: Icon(
              icon,
              color: AppColors.orange800,
              size: 24.sp,
            ),
          ),
          SizedBox(height: 12.h),
          Text(
            text,
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: 11.sp,
              fontWeight: FontWeight.w600,
              color: AppColors.almostBlack,
              height: 1.3,
            ),
          ),
        ],
      ),
    );
  }

  // ─────────────────────────────────────────────────────────────────────────────
  // Recent Scan Card
  // ─────────────────────────────────────────────────────────────────────────────
  Widget _buildRecentScanCard({
    required String imagePath,
    required String title,
    required String date,
    required String diseaseText,
    required Color diseaseColor,
    required String suggestionText,
    required IconData suggestionIcon,
  }) {
    return Container(
      margin: EdgeInsets.only(bottom: 16.h),
      padding: EdgeInsets.all(12.w),
      decoration: BoxDecoration(
        color: AppColors.matWhite,
        borderRadius: BorderRadius.circular(16.r),
        border: Border.all(color: AppColors.slate200),
        boxShadow: [
          BoxShadow(
            color: AppColors.matBlack.withOpacity(0.03),
            blurRadius: 8,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Image
          ClipRRect(
            borderRadius: BorderRadius.circular(12.r),
            child: Image.asset(
              imagePath,
              width: 80.w,
              height: 80.w,
              fit: BoxFit.cover,
              errorBuilder: (_, __, ___) => Container(
                width: 80.w,
                height: 80.w,
                color: AppColors.matGrey100,
                child: Icon(Icons.image_outlined, color: AppColors.matGrey400, size: 30.sp),
              ),
            ),
          ),
          SizedBox(width: 16.w),
          // Details
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      title,
                      style: TextStyle(
                        fontSize: 16.sp,
                        fontWeight: FontWeight.w700,
                        color: AppColors.almostBlack,
                      ),
                    ),
                    Container(
                      padding: EdgeInsets.symmetric(horizontal: 8.w, vertical: 4.h),
                      decoration: BoxDecoration(
                        color: AppColors.slate100,
                        borderRadius: BorderRadius.circular(8.r),
                      ),
                      child: Text(
                        date,
                        style: TextStyle(
                          fontSize: 10.sp,
                          fontWeight: FontWeight.w600,
                          color: AppColors.matGrey600,
                        ),
                      ),
                    ),
                  ],
                ),
                SizedBox(height: 6.h),
                Text(
                  diseaseText,
                  style: TextStyle(
                    fontSize: 13.sp,
                    fontWeight: FontWeight.w700,
                    color: diseaseColor,
                  ),
                ),
                SizedBox(height: 6.h),
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Icon(
                      suggestionIcon,
                      size: 14.sp,
                      color: AppColors.matGrey600,
                    ),
                    SizedBox(width: 6.w),
                    Expanded(
                      child: Text(
                        suggestionText,
                        style: TextStyle(
                          fontSize: 11.sp,
                          color: AppColors.matGrey600,
                          height: 1.2,
                        ),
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
  Widget _buildDropDown() {
    List<String> cropTypes = [
      "Corn",
      "Rice",
      "Wheat",
      "Potato",
      "Tomato"
    ];

    String? selectedCrop;

    return StatefulBuilder(
      builder: (context, setState) {
        return Container(
          padding: const EdgeInsets.symmetric(horizontal: 12),
          decoration: BoxDecoration(
            border: Border.all(color: Colors.grey),
            borderRadius: BorderRadius.circular(10),
          ),
          child: DropdownButton<String>(
            value: selectedCrop,
            hint: const Text("Select Crop"),
            isExpanded: true,
            underline: const SizedBox(),
            items: cropTypes.map((String crop) {
              return DropdownMenuItem<String>(
                value: crop,
                child: Text(crop),
              );
            }).toList(),
            onChanged: (String? newValue) {
              setState(() {
                selectedCrop = newValue;
              });
            },
          ),
        );
      },
    );
  }
}
