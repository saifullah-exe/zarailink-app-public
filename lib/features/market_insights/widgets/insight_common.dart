import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:intl/intl.dart' show DateFormat;

import '../../../core/constants/crops.dart';
import '../../../core/l10n/app_strings.dart';
import '../../../shared/widgets/widgets.dart';
import '../models/insight_models.dart';

/// Which interface opened Market Insights: farmers see the seller signal,
/// buyers the buyer signal (SDS FR7.2).
enum InsightsSide { farmer, buyer }

/// Icon and colour for an AMIS crop name ('Rice Basmati' → rice, 'Sugar' →
/// sugarcane), reusing the app's crop table.
CropInfo amisCropInfo(String crop) {
  final c = crop.toLowerCase();
  if (c.startsWith('rice') || c.startsWith('paddy')) return cropInfo('Rice');
  return cropInfo(switch (c) {
    'sugar' => 'Sugarcane',
    'masoor' => 'Lentil',
    'canola' => 'Mustard',
    'moong' || 'mash' => 'Gram',
    _ => crop,
  });
}

/// The listing crop an AMIS crop matches on the demand map (substring match
/// on listing crops), e.g. 'Rice Basmati' → 'Rice'.
String listingCropFor(String amisCrop) {
  final c = amisCrop.toLowerCase();
  if (c.startsWith('rice') || c.startsWith('paddy')) return 'Rice';
  return switch (c) {
    'sugar' => 'Sugarcane',
    'masoor' => 'Lentil',
    'canola' => 'Mustard',
    _ => amisCrop,
  };
}

/// "12 Oct" in the app language.
String dayText(BuildContext context, DateTime? d) {
  if (d == null) return '–';
  final lang = Localizations.localeOf(context).languageCode;
  try {
    return DateFormat.MMMd(lang).format(d);
  } catch (_) {
    return DateFormat.MMMd().format(d);
  }
}

/// "+3.2%" / "−1.5%", always left to right.
String pctText(double p) => '${p > 0 ? '+' : p < 0 ? '−' : ''}${p.abs().toStringAsFixed(1)}%';

String periodLabel(BuildContext context, PricePeriod p) => context.tr('mi_period_${p.api}');

/// A titled panel for one insight: icon, title, a short line under it, an
/// optional control at the end of the title row.
class InsightCard extends StatelessWidget {
  final IconData icon;
  final String title;
  final String? subtitle;
  final Widget? trailing;
  final List<Widget> children;
  const InsightCard({
    super.key,
    required this.icon,
    required this.title,
    this.subtitle,
    this.trailing,
    required this.children,
  });

  @override
  Widget build(BuildContext context) {
    return ZPanel(
      padding: EdgeInsets.fromLTRB(16.w, 14.h, 16.w, 16.h),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              ZIconDisc(icon: icon, color: ZaraiColors.nehar, size: 36),
              Gap(10.w),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(title, style: ZType.h3),
                    if (subtitle != null) Text(subtitle!, style: ZType.caption),
                  ],
                ),
              ),
              if (trailing != null) ...[Gap(8.w), trailing!],
            ],
          ),
          Gap(14.h),
          ...children,
        ],
      ),
    );
  }
}

/// A card's loading / failed / empty body, sized like the content it replaces.
class InsightPlaceholder extends StatelessWidget {
  final String? error;
  final String? empty;
  final VoidCallback? onRetry;
  final double height;
  const InsightPlaceholder({super.key, this.error, this.empty, this.onRetry, this.height = 120});

  @override
  Widget build(BuildContext context) {
    final text = error ?? empty;
    return SizedBox(
      height: text == null ? height : null,
      child: text == null
          ? const Center(child: ZDots(color: ZaraiColors.nehar, size: 8))
          : Padding(
              padding: EdgeInsets.symmetric(vertical: 12.h),
              child: Column(
                children: [
                  Text(text, textAlign: TextAlign.center, style: ZType.bodySm.copyWith(color: ZaraiColors.matti)),
                  if (error != null && onRetry != null) ...[
                    Gap(8.h),
                    ZButton.secondary(label: context.tr('retry'), onPressed: onRetry, icon: ZIcons.retry, expand: false),
                  ],
                ],
              ),
            ),
    );
  }
}

/// "Price data as of 12 Oct" when the backend says the data is old.
class StaleNote extends StatelessWidget {
  final DateTime? asOf;
  final String? warning;
  const StaleNote({super.key, this.asOf, this.warning});

  @override
  Widget build(BuildContext context) {
    final english = Localizations.localeOf(context).languageCode == 'en';
    final text = english && warning != null
        ? warning!
        : context.tr('mi_stale', {'date': dayText(context, asOf)});
    return Padding(
      padding: EdgeInsets.only(bottom: 12.h),
      child: ZBanner(message: text, tone: ZTone.warn, icon: ZIcons.clock),
    );
  }
}
