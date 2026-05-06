import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:zarailink_app/core/theme/app_theme.dart';

/// Animated pill-bar step progress indicator.
/// [currentStep] is 0-indexed. Completed steps show full color.
class StepProgressPills extends StatelessWidget {
  final int currentStep;
  final int totalSteps;

  const StepProgressPills({
    super.key,
    required this.currentStep,
    required this.totalSteps,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: List.generate(totalSteps, (i) {
        final isActive = i == currentStep;
        final isDone   = i < currentStep;
        return AnimatedContainer(
          duration: const Duration(milliseconds: 250),
          margin: EdgeInsets.only(left: i == 0 ? 0 : 5.w),
          width:  isActive ? 28.w : 20.w,
          height: 4.h,
          decoration: BoxDecoration(
            color: (isActive || isDone)
                ? AppColors.deepGreen
                : AppColors.dividerColor,
            borderRadius: BorderRadius.circular(10.r),
          ),
        );
      }),
    );
  }
}
