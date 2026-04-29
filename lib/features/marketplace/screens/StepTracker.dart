import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import '../../../core/theme/app_theme.dart';

class StepTracker extends StatelessWidget {
  final List<String> stepLabels;
  final int stepsDone;
  final bool isRejected;

  const StepTracker({
    required this.stepLabels,
    required this.stepsDone,
    this.isRejected = false,
  });

  static const _green = AppColors.forestGreen;
  static const _red = AppColors.red800;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: List.generate(stepLabels.length, (i) {
        final stepNumber = i + 1;
        final isDone = stepsDone >= stepNumber;
        final isLast = i == stepLabels.length - 1;
        // On a rejected bid, the last done step turns red
        final isRejectedStep =
            isRejected &&
            stepNumber == stepsDone &&
            stepsDone == stepLabels.length;
        final dotColor = isRejectedStep ? _red : _green;

        return Expanded(
          child: Row(
            children: [
              Expanded(
                child: Column(
                  children: [
                    Container(
                      width: 26.w,
                      height: 26.w,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: isDone ? dotColor : AppColors.matWhite,
                        border: Border.all(
                          color: isDone ? dotColor : AppColors.matGrey300,
                          width: 1.5,
                        ),
                      ),
                      child: isDone
                          ? Icon(
                              isRejectedStep
                                  ? Icons.close_rounded
                                  : Icons.check_rounded,
                              color: AppColors.matWhite,
                              size: 14.sp,
                            )
                          : null,
                    ),
                    SizedBox(height: 5.h),
                    Text(
                      stepLabels[i],
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        fontSize: 9.5.sp,
                        color: isDone
                            ? (isRejectedStep ? _red : _green)
                            : AppColors.matGrey400,
                        fontWeight: isDone ? FontWeight.w600 : FontWeight.w400,
                      ),
                    ),
                  ],
                ),
              ),
              if (!isLast)
                Padding(
                  padding: EdgeInsets.only(bottom: 18.h),
                  child: Container(
                    width: 14.w,
                    height: 1.5,
                    color: stepsDone >= stepNumber + 1
                        ? _green
                        : AppColors.matGrey300,
                  ),
                ),
            ],
          ),
        );
      }),
    );
  }
}
