import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';

import '../../../core/l10n/app_strings.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/voice/voice_service.dart';
import '../mandi_rates.dart';

/// Mandi Rates: average / lowest / highest asking price per crop on ZaraiLink.
/// Opened by voice with [spokenCrop] ('wheat'), it reads that crop's rate aloud.
class Insightscreen extends ConsumerStatefulWidget {
  final String? spokenCrop;
  const Insightscreen({super.key, this.spokenCrop});

  @override
  ConsumerState<Insightscreen> createState() => InsightState();
}

class InsightState extends ConsumerState<Insightscreen> {
  bool _spoken = false;

  String _rs(double v) => v.toStringAsFixed(0);

  void _speakRate(List<CropRate> rates) {
    final crop = widget.spokenCrop;
    if (_spoken || crop == null) return;
    _spoken = true;
    final name = context.trValue(crop[0].toUpperCase() + crop.substring(1));
    final r = rateFor(rates, crop);
    final text = r == null
        ? context.tr('rate_none', {'crop': name})
        : context.tr('rate_spoken', {'crop': name, 'avg': _rs(r.avg), 'n': '${r.listings}'});
    unawaited(speakAloud(ref.read(voiceServiceProvider), text));
  }

  @override
  Widget build(BuildContext context) {
    final rates = ref.watch(mandiRatesProvider);
    return Scaffold(
      backgroundColor: AppColors.backgroundColor,
      appBar: AppBar(
        backgroundColor: AppColors.backgroundColor,
        elevation: 0,
        title: Text(context.tr('screen_insights'),
            style: TextStyle(fontSize: 18.sp, color: AppColors.textPrimary, fontWeight: FontWeight.w600)),
      ),
      body: RefreshIndicator(
        onRefresh: () => ref.refresh(mandiRatesProvider.future),
        child: rates.when(
          loading: () => const Center(child: CircularProgressIndicator()),
          error: (e, _) => ListView(children: [
            SizedBox(height: 120.h),
            Center(child: Text(context.tr('listings_failed'))),
            Center(
              child: TextButton(
                  onPressed: () => ref.invalidate(mandiRatesProvider), child: Text(context.tr('retry'))),
            ),
          ]),
          data: (list) {
            WidgetsBinding.instance.addPostFrameCallback((_) {
              if (mounted) _speakRate(list);
            });
            return ListView(
              padding: EdgeInsets.all(16.w),
              children: [
                Text(context.tr('rates_sub'),
                    style: TextStyle(fontSize: 13.sp, color: AppColors.textSecondary, height: 1.5)),
                SizedBox(height: 12.h),
                if (list.isEmpty)
                  Padding(
                    padding: EdgeInsets.only(top: 80.h),
                    child: Center(child: Text(context.tr('no_listings_found'))),
                  ),
                for (final r in list)
                  Card(
                    elevation: 0,
                    margin: EdgeInsets.only(bottom: 10.h),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12.r),
                      side: BorderSide(color: AppColors.lightMint),
                    ),
                    child: Padding(
                      padding: EdgeInsets.all(14.w),
                      child: Row(
                        children: [
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(context.trValue(r.crop),
                                    style: TextStyle(fontSize: 16.sp, fontWeight: FontWeight.w700)),
                                SizedBox(height: 4.h),
                                Text(
                                  context.tr('rate_range', {'min': _rs(r.min), 'max': _rs(r.max)}),
                                  style: TextStyle(fontSize: 12.sp, color: AppColors.textSecondary),
                                ),
                                Text(
                                  context.tr('rate_count', {
                                    'n': '${r.listings}',
                                    'qty': r.availableMaund.toStringAsFixed(0),
                                  }),
                                  style: TextStyle(fontSize: 12.sp, color: AppColors.textSecondary),
                                ),
                              ],
                            ),
                          ),
                          Text(context.tr('price_per_maund', {'price': _rs(r.avg)}),
                              style: TextStyle(
                                  fontSize: 16.sp, fontWeight: FontWeight.w800, color: AppColors.forestGreen)),
                        ],
                      ),
                    ),
                  ),
              ],
            );
          },
        ),
      ),
    );
  }
}
