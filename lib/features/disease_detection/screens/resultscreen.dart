import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import '../../../core/theme/app_theme.dart';
import '../services/disease_service.dart';

class DiseaseResultScreen extends StatelessWidget {
  final File imageFile;
  final DiseaseResult result;

  const DiseaseResultScreen({
    super.key,
    required this.imageFile,
    required this.result,
  });

  @override
  Widget build(BuildContext context) {
    final bool isHealthy =
        result.diseaseDetected.toLowerCase() == 'healthy' ||
        !result.requiresTreatment;

    final Color statusColor =
        result.requiresTreatment ? AppColors.errorColor : AppColors.successColor;

    final Color statusBg =
        result.requiresTreatment ? AppColors.red50 : AppColors.green50;

    final IconData statusIcon =
        result.requiresTreatment ? Icons.warning_rounded : Icons.check_circle_rounded;

    return Scaffold(
      backgroundColor: AppColors.ivory,
      body: CustomScrollView(
        slivers: [
          // ── Collapsible image header ────────────────────────────────
          SliverAppBar(
            expandedHeight: 280.h,
            pinned: true,
            backgroundColor: AppColors.forestGreen,
            iconTheme: const IconThemeData(color: AppColors.matWhite),
            flexibleSpace: FlexibleSpaceBar(
              background: Stack(
                fit: StackFit.expand,
                children: [
                  // Crop image
                  Image.file(
                    imageFile,
                    fit: BoxFit.cover,
                  ),
                  // Gradient overlay
                  Container(
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        begin: Alignment.topCenter,
                        end: Alignment.bottomCenter,
                        colors: [
                          Colors.transparent,
                          AppColors.almostBlack.withOpacity(0.7),
                        ],
                        stops: const [0.5, 1.0],
                      ),
                    ),
                  ),
                  // Crop name label at bottom of image
                  Positioned(
                    bottom: 20.h,
                    left: 20.w,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Container(
                          padding: EdgeInsets.symmetric(
                              horizontal: 10.w, vertical: 4.h),
                          decoration: BoxDecoration(
                            color: AppColors.forestGreen.withOpacity(0.85),
                            borderRadius: BorderRadius.circular(20.r),
                          ),
                          child: Text(
                            result.cropVerified,
                            style: TextStyle(
                              fontSize: 12.sp,
                              fontWeight: FontWeight.w600,
                              color: AppColors.matWhite,
                            ),
                          ),
                        ),
                        SizedBox(height: 6.h),
                        Text(
                          'Scan Result',
                          style: TextStyle(
                            fontSize: 22.sp,
                            fontWeight: FontWeight.w800,
                            color: AppColors.matWhite,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),

          // ── Content ─────────────────────────────────────────────────
          SliverToBoxAdapter(
            child: Padding(
              padding:
                  EdgeInsets.symmetric(horizontal: 20.w, vertical: 20.h),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // ── Status banner ──────────────────────────────────
                  _StatusBanner(
                    label: result.requiresTreatment
                        ? 'Treatment Required'
                        : 'No Treatment Needed',
                    icon: statusIcon,
                    color: statusColor,
                    bg: statusBg,
                  ),
                  SizedBox(height: 20.h),

                  // ── Detection card ─────────────────────────────────
                  _InfoCard(
                    children: [
                      _InfoRow(
                        icon: Icons.bug_report_outlined,
                        label: 'Disease Detected',
                        value: result.diseaseDetected,
                        valueColor: result.requiresTreatment
                            ? AppColors.errorColor
                            : AppColors.successColor,
                      ),
                      Divider(height: 24.h, color: AppColors.slate200),
                      _InfoRow(
                        icon: Icons.eco_outlined,
                        label: 'Crop Verified',
                        value: result.cropVerified,
                        valueColor: AppColors.almostBlack,
                      ),
                      Divider(height: 24.h, color: AppColors.slate200),
                      _ConfidenceRow(confidence: result.confidence),
                    ],
                  ),
                  SizedBox(height: 20.h),

                  // ── Recommendation card ────────────────────────────
                  _RecommendationCard(
                    isHealthy: isHealthy,
                    disease: result.diseaseDetected,
                    requiresTreatment: result.requiresTreatment,
                  ),
                  SizedBox(height: 28.h),

                  // ── Actions ────────────────────────────────────────
                  SizedBox(
                    width: double.infinity,
                    child: ElevatedButton.icon(
                      onPressed: () => Navigator.of(context).pop(),
                      icon: Icon(Icons.camera_alt_outlined,
                          size: 18.sp, color: AppColors.matWhite),
                      label: Text(
                        'Scan Another Crop',
                        style: TextStyle(
                          fontSize: 15.sp,
                          fontWeight: FontWeight.w700,
                          color: AppColors.matWhite,
                        ),
                      ),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: AppColors.forestGreen,
                        padding: EdgeInsets.symmetric(vertical: 16.h),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(14.r),
                        ),
                        elevation: 0,
                      ),
                    ),
                  ),
                  SizedBox(height: 40.h),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// Status Banner
// ─────────────────────────────────────────────────────────────────────────────
class _StatusBanner extends StatelessWidget {
  final String label;
  final IconData icon;
  final Color color;
  final Color bg;

  const _StatusBanner({
    required this.label,
    required this.icon,
    required this.color,
    required this.bg,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: EdgeInsets.symmetric(horizontal: 16.w, vertical: 14.h),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(12.r),
        border: Border.all(color: color.withOpacity(0.3)),
      ),
      child: Row(
        children: [
          Icon(icon, color: color, size: 24.sp),
          SizedBox(width: 12.w),
          Text(
            label,
            style: TextStyle(
              fontSize: 15.sp,
              fontWeight: FontWeight.w700,
              color: color,
            ),
          ),
        ],
      ),
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// Generic Info Card wrapper
// ─────────────────────────────────────────────────────────────────────────────
class _InfoCard extends StatelessWidget {
  final List<Widget> children;

  const _InfoCard({required this.children});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: EdgeInsets.all(16.w),
      decoration: BoxDecoration(
        color: AppColors.matWhite,
        borderRadius: BorderRadius.circular(16.r),
        border: Border.all(color: AppColors.slate200),
        boxShadow: [
          BoxShadow(
            color: AppColors.matBlack.withOpacity(0.04),
            blurRadius: 12,
            offset: const Offset(0, 3),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: children,
      ),
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// Info Row
// ─────────────────────────────────────────────────────────────────────────────
class _InfoRow extends StatelessWidget {
  final IconData icon;
  final String label;
  final String value;
  final Color valueColor;

  const _InfoRow({
    required this.icon,
    required this.label,
    required this.value,
    required this.valueColor,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Container(
          padding: EdgeInsets.all(8.w),
          decoration: BoxDecoration(
            color: AppColors.slate100,
            borderRadius: BorderRadius.circular(8.r),
          ),
          child: Icon(icon, color: AppColors.slate700, size: 18.sp),
        ),
        SizedBox(width: 12.w),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                label,
                style: TextStyle(
                  fontSize: 11.sp,
                  color: AppColors.matGrey600,
                  fontWeight: FontWeight.w500,
                ),
              ),
              SizedBox(height: 2.h),
              Text(
                value,
                style: TextStyle(
                  fontSize: 15.sp,
                  fontWeight: FontWeight.w700,
                  color: valueColor,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// Confidence Row with progress bar
// ─────────────────────────────────────────────────────────────────────────────
class _ConfidenceRow extends StatelessWidget {
  final double confidence;

  const _ConfidenceRow({required this.confidence});

  Color get _barColor {
    if (confidence >= 80) return AppColors.successColor;
    if (confidence >= 50) return AppColors.warningColor;
    return AppColors.errorColor;
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Container(
              padding: EdgeInsets.all(8.w),
              decoration: BoxDecoration(
                color: AppColors.slate100,
                borderRadius: BorderRadius.circular(8.r),
              ),
              child: Icon(Icons.analytics_outlined,
                  color: AppColors.slate700, size: 18.sp),
            ),
            SizedBox(width: 12.w),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        'AI Confidence',
                        style: TextStyle(
                          fontSize: 11.sp,
                          color: AppColors.matGrey600,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                      Text(
                        '${confidence.toStringAsFixed(1)}%',
                        style: TextStyle(
                          fontSize: 15.sp,
                          fontWeight: FontWeight.w700,
                          color: _barColor,
                        ),
                      ),
                    ],
                  ),
                  SizedBox(height: 8.h),
                  ClipRRect(
                    borderRadius: BorderRadius.circular(4.r),
                    child: LinearProgressIndicator(
                      value: confidence / 100,
                      minHeight: 6.h,
                      backgroundColor: AppColors.slate200,
                      valueColor: AlwaysStoppedAnimation<Color>(_barColor),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ],
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// Recommendation Card
// ─────────────────────────────────────────────────────────────────────────────
class _RecommendationCard extends StatelessWidget {
  final bool isHealthy;
  final String disease;
  final bool requiresTreatment;

  const _RecommendationCard({
    required this.isHealthy,
    required this.disease,
    required this.requiresTreatment,
  });

  @override
  Widget build(BuildContext context) {
    final List<String> tips = requiresTreatment
        ? [
            'Isolate affected plants immediately to prevent spread.',
            'Apply appropriate fungicide or pesticide treatment.',
            'Remove and destroy heavily infected plant parts.',
            'Monitor closely and recheck within 48–72 hours.',
          ]
        : [
            'Your crop looks healthy — keep up the good work!',
            'Continue your current irrigation and fertilization schedule.',
            'Perform routine scans every 2 weeks for early detection.',
          ];

    return Container(
      padding: EdgeInsets.all(16.w),
      decoration: BoxDecoration(
        color: requiresTreatment
            ? AppColors.orange50
            : AppColors.mintCream,
        borderRadius: BorderRadius.circular(16.r),
        border: Border.all(
          color: requiresTreatment
              ? AppColors.orange800.withOpacity(0.2)
              : AppColors.seaGreen.withOpacity(0.25),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(
                requiresTreatment
                    ? Icons.medical_services_outlined
                    : Icons.tips_and_updates_outlined,
                size: 20.sp,
                color: requiresTreatment
                    ? AppColors.orange800
                    : AppColors.seaGreen,
              ),
              SizedBox(width: 8.w),
              Text(
                requiresTreatment
                    ? 'Treatment Recommendations'
                    : 'Healthy Crop Tips',
                style: TextStyle(
                  fontSize: 15.sp,
                  fontWeight: FontWeight.w700,
                  color: requiresTreatment
                      ? AppColors.orange800
                      : AppColors.seaGreen,
                ),
              ),
            ],
          ),
          SizedBox(height: 14.h),
          ...tips.asMap().entries.map(
            (e) => Padding(
              padding: EdgeInsets.only(bottom: 10.h),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Container(
                    margin: EdgeInsets.only(top: 4.h),
                    width: 6.w,
                    height: 6.h,
                    decoration: BoxDecoration(
                      color: requiresTreatment
                          ? AppColors.orange800
                          : AppColors.seaGreen,
                      shape: BoxShape.circle,
                    ),
                  ),
                  SizedBox(width: 10.w),
                  Expanded(
                    child: Text(
                      e.value,
                      style: TextStyle(
                        fontSize: 13.sp,
                        color: AppColors.almostBlack,
                        height: 1.4,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
