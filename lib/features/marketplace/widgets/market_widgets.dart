import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:intl/intl.dart' show NumberFormat;

import '../../../core/constants/crops.dart';
import '../../../core/l10n/app_strings.dart';
import '../../../shared/widgets/widgets.dart';

final _thousands = NumberFormat.decimalPattern('en');

/// 4200 -> "4,200" (Western digits in both languages, as on mandi boards).
String rs(num value) => _thousands.format(value.round());

/// Quantity without trailing zeros: 120 -> "120", 2.5 -> "2.5".
String qty(num value) => value == value.roundToDouble() ? value.toInt().toString() : value.toStringAsFixed(1);

/// Display name of a listing category (API value grains | vegetables | fruits).
String categoryLabel(BuildContext context, String category) => switch (category) {
      'grains' => context.tr('cat_grains'),
      'vegetables' => context.trValue('Vegetables'),
      'fruits' => context.trValue('Fruits'),
      _ => context.trValue(category),
    };

/// Urdu lists use the Arabic comma.
String listSep(BuildContext context) => Directionality.of(context) == TextDirection.rtl ? '، ' : ', ';

/// Payment methods the API accepts, with their English display names.
const paymentMethods = {
  'cash': ('Cash', ZIcons.money),
  'bank_transfer': ('Bank Transfer', ZIcons.price),
  'jazzcash': ('JazzCash', ZIcons.phone),
  'easypaisa': ('Easypaisa', ZIcons.phone),
};

/// Display name of a payment method (API value cash | bank_transfer | ...).
String paymentLabel(BuildContext context, String method) =>
    context.trValue(paymentMethods[method]?.$1 ?? method);

/// Listing state: draft | active | sold | expired.
class ListingStatusPill extends StatelessWidget {
  final String status;
  const ListingStatusPill({super.key, required this.status});

  @override
  Widget build(BuildContext context) {
    final (label, tone) = switch (status) {
      'active' => ('Active', ZTone.good),
      'sold' => ('Sold', ZTone.info),
      'expired' => ('Expired', ZTone.bad),
      _ => ('Draft', ZTone.neutral),
    };
    return ZStatusPill(label: context.trValue(label), tone: tone);
  }
}

/// Bid / offer / negotiation state, as the API names it.
class OfferStatusPill extends StatelessWidget {
  final String status;
  const OfferStatusPill({super.key, required this.status});

  static ZTone toneOf(String s) {
    final v = s.toLowerCase();
    if (v.contains('accept') || v.contains('deal') || v.contains('confirm') || v.contains('complete')) {
      return ZTone.good;
    }
    if (v.contains('reject') || v.contains('cancel') || v.contains('expire') || v.contains('closed')) {
      return ZTone.bad;
    }
    if (v.contains('counter') || v.contains('disput')) return ZTone.warn;
    if (v.contains('pending') || v.contains('negotiat') || v.contains('open') || v.contains('active')) {
      return ZTone.info;
    }
    return ZTone.neutral;
  }

  @override
  Widget build(BuildContext context) {
    final words = status.replaceAll('_', ' ').trim();
    final label = words.isEmpty ? status : words[0].toUpperCase() + words.substring(1);
    return ZStatusPill(label: context.trValue(label), tone: toneOf(status));
  }
}

/// A listing as one row: photo, crop, amount and grade, price on the end.
/// Used for the farmer's own listings and for buyers browsing the market.
class ListingRow extends StatelessWidget {
  final String crop;
  final String? variety;
  final String? imageUrl;
  final double quantityMaund;
  final double pricePerMaund;
  final String? grade;
  final String? status;
  final String? place;
  final Widget? trailingBadge;
  final VoidCallback? onTap;

  const ListingRow({
    super.key,
    required this.crop,
    this.variety,
    this.imageUrl,
    required this.quantityMaund,
    required this.pricePerMaund,
    this.grade,
    this.status,
    this.place,
    this.trailingBadge,
    this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final name = context.trValue(crop);
    final meta = [
      context.tr('qty_maunds', {'qty': qty(quantityMaund)}),
      if (grade != null && grade!.isNotEmpty) context.trValue(grade!),
      if (place != null && place!.isNotEmpty) place!,
    ].join(listSep(context));
    return InkWell(
      onTap: onTap,
      child: Padding(
        padding: EdgeInsets.all(12.w),
        child: Row(
          children: [
            ZNetImage(
              url: imageUrl,
              width: 64.w,
              height: 64.w,
              placeholderIcon: cropInfo(crop).icon,
              placeholderEmoji: cropInfo(crop).emoji,
              placeholderColor: cropInfo(crop).color,
            ),
            Gap(12.w),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    variety == null || variety!.isEmpty ? name : '$name ($variety)',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: ZType.h3,
                  ),
                  Text(meta, maxLines: 2, overflow: TextOverflow.ellipsis, style: ZType.caption),
                  if (status != null || trailingBadge != null) ...[
                    Gap(4.h),
                    Wrap(spacing: 6.w, runSpacing: 4.h, children: [
                      if (status != null) ListingStatusPill(status: status!),
                      ?trailingBadge,
                    ]),
                  ],
                ],
              ),
            ),
            Gap(10.w),
            ZFigure(
              value: rs(pricePerMaund),
              unit: context.tr('per_maund_short'),
              size: 24,
              color: ZaraiColors.nehar,
              align: CrossAxisAlignment.end,
            ),
          ],
        ),
      ),
    );
  }
}

/// A listing as its own card: a larger photo, crop and details, the price in
/// a tinted chip, and status pills along the bottom. For the Sell tab and the
/// buyer's market, where each listing deserves room.
class ListingCard extends StatelessWidget {
  final String crop;
  final String? variety;
  final String? imageUrl;
  final double quantityMaund;
  final double pricePerMaund;
  final String? grade;
  final String? status;
  final String? place;
  final Widget? badges;
  final VoidCallback? onTap;

  /// Shown instead of [imageUrl], e.g. a local photo in a form preview.
  final ImageProvider? image;

  const ListingCard({
    super.key,
    required this.crop,
    this.variety,
    this.imageUrl,
    required this.quantityMaund,
    required this.pricePerMaund,
    this.grade,
    this.status,
    this.place,
    this.badges,
    this.onTap,
    this.image,
  });

  @override
  Widget build(BuildContext context) {
    final info = cropInfo(crop);
    final name = context.trValue(crop);
    Widget meta(IconData icon, String text) => Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 13.sp, color: ZaraiColors.matti),
            Gap(4.w),
            Flexible(child: Text(text, maxLines: 1, overflow: TextOverflow.ellipsis, style: ZType.caption)),
          ],
        );
    return ZPanel(
      onTap: onTap,
      padding: EdgeInsets.all(12.w),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Stack(
            children: [
              if (image != null)
                ClipRRect(
                  borderRadius: BorderRadius.circular(ZaraiRadius.input),
                  child: Image(image: image!, width: 92.w, height: 92.w, fit: BoxFit.cover),
                )
              else
              ZNetImage(
                url: imageUrl,
                width: 92.w,
                height: 92.w,
                radius: ZaraiRadius.input,
                placeholderIcon: info.icon,
                placeholderEmoji: info.emoji,
                placeholderColor: info.color,
              ),
              if (status != null)
                PositionedDirectional(
                  top: 6.w,
                  start: 6.w,
                  child: ListingStatusDot(status: status!),
                ),
            ],
          ),
          Gap(12.w),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        variety == null || variety!.isEmpty ? name : '$name ($variety)',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: ZType.h3.copyWith(height: 1.4),
                      ),
                    ),
                    if (onTap != null) Icon(ZIcons.chevronForward, size: 18.sp, color: ZaraiColors.matti),
                  ],
                ),
                Gap(2.h),
                Wrap(
                  spacing: 10.w,
                  runSpacing: 2.h,
                  children: [
                    meta(ZIcons.weight, context.tr('qty_maunds', {'qty': qty(quantityMaund)})),
                    if (grade != null && grade!.isNotEmpty) meta(ZIcons.grade, context.trValue(grade!)),
                    if (place != null && place!.isNotEmpty) meta(ZIcons.location, place!),
                  ],
                ),
                Gap(8.h),
                Container(
                  padding: EdgeInsets.symmetric(horizontal: 10.w, vertical: 4.h),
                  decoration: BoxDecoration(
                    color: ZaraiColors.selectedTint,
                    borderRadius: BorderRadius.circular(ZaraiRadius.small),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      Text(
                        '${tr('rs')} ${rs(pricePerMaund)}',
                        textDirection: TextDirection.ltr,
                        style: ZType.figure(20, color: ZaraiColors.neharDeep),
                      ),
                      Gap(6.w),
                      Flexible(
                        child: Text(
                          context.tr('per_maund_short'),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: ZType.caption.copyWith(color: ZaraiColors.neharDeep, height: 1.3),
                        ),
                      ),
                    ],
                  ),
                ),
                if (badges != null) ...[Gap(8.h), badges!],
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// Listing state as a small white pill with a coloured dot, for over a photo.
class ListingStatusDot extends StatelessWidget {
  final String status;
  const ListingStatusDot({super.key, required this.status});

  @override
  Widget build(BuildContext context) {
    final (label, color) = switch (status) {
      'active' => ('Active', ZaraiColors.healthy),
      'sold' => ('Sold', ZaraiColors.rain),
      'expired' => ('Expired', ZaraiColors.blight),
      _ => ('Draft', ZaraiColors.matti),
    };
    return Container(
      padding: EdgeInsets.symmetric(horizontal: 7.w, vertical: 1.h),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.94),
        borderRadius: BorderRadius.circular(ZaraiRadius.chip),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(width: 6.w, height: 6.w, decoration: BoxDecoration(color: color, shape: BoxShape.circle)),
          Gap(4.w),
          Text(
            context.trValue(label),
            style: ZType.caption.copyWith(fontSize: 10.sp, height: 1.5, fontWeight: FontWeight.w700, color: ZaraiColors.ink),
          ),
        ],
      ),
    );
  }
}

/// Cards stacked with a gap.
class CardColumn extends StatelessWidget {
  final List<Widget> children;
  final double gap;
  const CardColumn({super.key, required this.children, this.gap = 12});

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        for (var i = 0; i < children.length; i++) ...[
          if (i > 0) Gap(gap.h),
          children[i],
        ],
      ],
    );
  }
}

/// Rows separated by hairlines inside one panel.
class ZPanelList extends StatelessWidget {
  final List<Widget> children;
  const ZPanelList({super.key, required this.children});

  @override
  Widget build(BuildContext context) {
    return ZPanel(
      child: Column(
        children: [
          for (var i = 0; i < children.length; i++) ...[
            if (i > 0) const Divider(height: 1, indent: 12, endIndent: 12),
            children[i],
          ],
        ],
      ),
    );
  }
}

/// "Rs. 4,200" in the app language.
String fmt(double price) => tr('rs_amount', {'amount': rs(price)});

/// Short order / bid reference, e.g. "#1A2B3C4D".
String shortId(String id) {
  final head = id.length > 8 ? id.substring(0, 8) : id;
  return tr('order_no', {'id': head.toUpperCase()});
}

/// Label over a price figure.
class PriceCell extends StatelessWidget {
  final String label;
  final double value;
  final bool highlight;
  const PriceCell({super.key, required this.label, required this.value, this.highlight = false});

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label, maxLines: 1, overflow: TextOverflow.ellipsis, style: ZType.caption),
        FittedBox(
          fit: BoxFit.scaleDown,
          alignment: AlignmentDirectional.centerStart,
          child: Text(
            '${tr('rs')} ${rs(value)}',
            textDirection: TextDirection.ltr,
            style: ZType.figure(24, color: highlight ? ZaraiColors.nehar : ZaraiColors.ink),
          ),
        ),
      ],
    );
  }
}

/// Price cells side by side on a quiet tinted strip, split by hairlines.
class PriceStrip extends StatelessWidget {
  final List<Widget> children;
  const PriceStrip({super.key, required this.children});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: EdgeInsets.symmetric(horizontal: 12.w, vertical: 10.h),
      decoration: BoxDecoration(
        color: ZaraiColors.chuna,
        borderRadius: BorderRadius.circular(ZaraiRadius.input),
        border: Border.all(color: const Color(0xFFEDEFF3)),
      ),
      child: Row(
        children: [
          for (var i = 0; i < children.length; i++) ...[
            if (i > 0) Container(width: 1, height: 36.h, margin: EdgeInsets.symmetric(horizontal: 12.w), color: ZaraiColors.rule),
            Expanded(child: children[i]),
          ],
        ],
      ),
    );
  }
}

/// Progress through named stages: a line of segments with the stage names
/// under them. [failed] colours the last reached stage red.
class StepTrack extends StatelessWidget {
  final List<String> labels;
  final int done; // stages reached, 1-based
  final bool failed;
  const StepTrack({super.key, required this.labels, required this.done, this.failed = false});

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        for (var i = 0; i < labels.length; i++) ...[
          if (i > 0) Gap(6.w),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(
                  height: 4,
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(2),
                    color: i < done
                        ? (failed && i == done - 1 ? ZaraiColors.blight : ZaraiColors.nehar)
                        : ZaraiColors.rule,
                  ),
                ),
                Gap(4.h),
                Text(
                  labels[i],
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: ZType.caption.copyWith(
                    fontSize: 11.sp,
                    color: i < done ? ZaraiColors.ink : ZaraiColors.matti,
                    fontWeight: i == done - 1 ? FontWeight.w700 : FontWeight.w400,
                  ),
                ),
              ],
            ),
          ),
        ],
      ],
    );
  }
}

/// A bid, offer or order: who, its state, the prices, an optional message,
/// and where it stands.
class BidCard extends StatelessWidget {
  final String name;
  final String subtitle;
  final String status;
  final List<PriceCell> prices;
  final String? message;
  final StepTrack? steps;
  final List<Widget> actions;
  final VoidCallback? onTap;

  const BidCard({
    super.key,
    required this.name,
    required this.subtitle,
    required this.status,
    required this.prices,
    this.message,
    this.steps,
    this.actions = const [],
    this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return ZPanel(
      onTap: onTap,
      padding: EdgeInsets.all(14.w),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              ZAvatar(name: name, size: 42),
              Gap(12.w),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(name, maxLines: 1, overflow: TextOverflow.ellipsis, style: ZType.h3),
                    Text(subtitle, maxLines: 1, overflow: TextOverflow.ellipsis, style: ZType.caption),
                  ],
                ),
              ),
              OfferStatusPill(status: status),
            ],
          ),
          Gap(12.h),
          PriceStrip(children: prices),
          if (message != null && message!.trim().isNotEmpty) ...[
            Gap(10.h),
            Container(
              padding: EdgeInsets.all(10.w),
              decoration: BoxDecoration(
                color: ZaraiColors.chuna,
                borderRadius: BorderRadius.circular(ZaraiRadius.small),
                border: BorderDirectional(start: BorderSide(color: ZaraiColors.nehar.withValues(alpha: 0.5), width: 3)),
              ),
              child: Text(message!, textDirection: textDirOf(message), style: ZType.bodySm),
            ),
          ],
          if (steps != null) ...[Gap(14.h), steps!],
          if (actions.isNotEmpty) ...[
            Gap(12.h),
            Row(
              children: [
                for (var i = 0; i < actions.length; i++) ...[
                  if (i > 0) Gap(8.w),
                  Expanded(child: actions[i]),
                ],
              ],
            ),
          ],
        ],
      ),
    );
  }
}
