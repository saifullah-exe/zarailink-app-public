import 'package:zarailink_app/core/l10n/app_strings.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:url_launcher/url_launcher.dart';
import '../../../core/theme/app_theme.dart';
import '../models/order_models.dart';
import 'OrdersScreen.dart';
import 'StepTracker.dart';


class ConfirmedOrderCard extends StatelessWidget {
  final ConfirmedOrder order;

  const ConfirmedOrderCard({required this.order});

  static const _green = AppColors.forestGreen;
  static const _stepKeys = ['step_confirmed', 'step_ready', 'step_picked_up', 'step_completed'];

  int get _stepsDone => order.status == 'completed' ? 4 : 1;

  Future<void> _callFarmer(BuildContext context) async {
    final uri = Uri(scheme: 'tel', path: order.farmerContact);
    if (await canLaunchUrl(uri)) {
      await launchUrl(uri);
    } else {
      await Clipboard.setData(ClipboardData(text: order.farmerContact));
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(context.tr('number_copied', {'phone': order.farmerContact})),
            duration: const Duration(seconds: 2),
          ),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: EdgeInsets.only(bottom: 16.h),
      decoration: BoxDecoration(
        color: AppColors.matWhite,
        borderRadius: BorderRadius.circular(16.r),
        boxShadow: [
          BoxShadow(
            color: AppColors.matBlack.withOpacity(0.05),
            blurRadius: 10,
            offset: const Offset(0, 3),
          ),
        ],
      ),
      child: Padding(
        padding: EdgeInsets.all(16.w),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // ── Header row ──────────────────────────────────────────
            Row(
              children: [
                LetterAvatar(
                  letter: order.farmerName.isNotEmpty
                      ? order.farmerName[0].toUpperCase()
                      : 'F',
                  color: _green,
                ),
                SizedBox(width: 12.w),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        order.farmerName,
                        style: TextStyle(
                          fontSize: 15.sp,
                          fontWeight: FontWeight.w800,
                          color: AppColors.almostBlack,
                        ),
                      ),
                      SizedBox(height: 2.h),
                      Text(
                        shortId(order.id),
                        style: TextStyle(
                          fontSize: 11.sp,
                          color: AppColors.matGrey500,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                    ],
                  ),
                ),
                // Crop tag
                Container(
                  padding: EdgeInsets.symmetric(
                    horizontal: 12.w,
                    vertical: 5.h,
                  ),
                  decoration: BoxDecoration(
                    color: AppColors.orange50,
                    borderRadius: BorderRadius.circular(20.r),
                  ),
                  child: Text(
                    order.cropType,
                    style: TextStyle(
                      fontSize: 12.sp,
                      fontWeight: FontWeight.w600,
                      color: AppColors.orange800,
                    ),
                  ),
                ),
              ],
            ),
            SizedBox(height: 14.h),

            // ── Quantity / price row ─────────────────────────────────
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      context.tr('quantity'),
                      style: TextStyle(
                        fontSize: 11.sp,
                        color: AppColors.matGrey500,
                      ),
                    ),
                    SizedBox(height: 2.h),
                    Text(
                      context.tr('qty_maunds', {'qty': order.agreedQuantity.toStringAsFixed(0)}),
                      style: TextStyle(
                        fontSize: 15.sp,
                        fontWeight: FontWeight.w700,
                        color: AppColors.almostBlack,
                      ),
                    ),
                  ],
                ),
                Column(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    Text(
                      context.tr('total_price'),
                      style: TextStyle(
                        fontSize: 11.sp,
                        color: AppColors.matGrey500,
                      ),
                    ),
                    SizedBox(height: 2.h),
                    Text(
                      fmt(order.totalPrice),
                      style: TextStyle(
                        fontSize: 18.sp,
                        fontWeight: FontWeight.w800,
                        color: AppColors.almostBlack,
                      ),
                    ),
                  ],
                ),
              ],
            ),

            SizedBox(height: 14.h),
            Divider(color: AppColors.matGrey100, thickness: 1),
            SizedBox(height: 14.h),

            // ── Step tracker ─────────────────────────────────────────
            StepTracker(stepLabels: [for (final k in _stepKeys) context.tr(k)], stepsDone: _stepsDone),

            SizedBox(height: 14.h),

            // ── Call button ──────────────────────────────────────────
            SizedBox(
              width: double.infinity,
              child: ElevatedButton.icon(
                onPressed: () => _callFarmer(context),
                icon: Icon(
                  Icons.phone_rounded,
                  size: 16.sp,
                  color: AppColors.matWhite,
                ),
                label: Text(
                  context.tr('call_farmer', {'phone': order.farmerContact}),
                  style: TextStyle(
                    fontSize: 13.sp,
                    fontWeight: FontWeight.w600,
                    color: AppColors.matWhite,
                  ),
                ),
                style: ElevatedButton.styleFrom(
                  backgroundColor: _green,
                  elevation: 0,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(10.r),
                  ),
                  padding: EdgeInsets.symmetric(vertical: 12.h),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
