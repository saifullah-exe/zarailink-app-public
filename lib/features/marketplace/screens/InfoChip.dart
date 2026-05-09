import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';

import '../../../core/theme/app_theme.dart';

class InfoChip extends StatelessWidget {
  final IconData icon;
  final String label;

  const InfoChip({required this.icon, required this.label});

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Icon(icon, size: 15.sp, color: AppColors.matGrey500),
        SizedBox(width: 4.w),
        Text(
          label,
          style: TextStyle(
            fontSize: 13.sp,
            color: AppColors.matGrey700,
            fontWeight: FontWeight.w500,
          ),
        ),
      ],
    );
  }
}
