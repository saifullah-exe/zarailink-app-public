import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';

import 'package:zarailink_app/core/l10n/app_strings.dart';
import 'package:zarailink_app/features/marketplace/models/listing_model.dart';
import 'package:zarailink_app/shared/widgets/widgets.dart';

import '../providers/marketplace_providers.dart';
import '../widgets/market_widgets.dart';
import '../widgets/negotiation_card.dart';

class Productdetails extends ConsumerWidget {
  final ListingModel listing;
  const Productdetails({super.key, required this.listing});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final negotiations = ref.watch(listingNegotiationsProvider(listing.id));

    final summary = _ListingSummary(listing: listing);
    final bidList = Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        ZSectionHeader(
          title: context.tr('bids_received'),
          subtitle: context.tr(listing.zaraiAgentActive ? 'bids_auto' : 'bids_manual'),
        ),
        ZAsyncView<List<NegotiationView>>(
          value: negotiations,
          onRetry: () => ref.invalidate(listingNegotiationsProvider(listing.id)),
          isEmpty: (b) => b.isEmpty,
          empty: ZEmptyState(icon: ZIcons.bids, title: context.tr('no_bids'), message: context.tr('no_bids_sub')),
          data: (list) => Column(
            children: [
              // Open and sealed negotiations first; closed ones at the end.
              for (final v in [...list.where((v) => !v.detail.isClosed), ...list.where((v) => v.detail.isClosed)]) ...[
                NegotiationCard(view: v),
                Gap(12.h),
              ],
            ],
          ),
        ),
      ],
    );

    return ZScaffold(
      title: context.tr('product_details'),
      body: LayoutBuilder(
        builder: (context, box) {
          Future<void> refresh() => ref.refresh(listingNegotiationsProvider(listing.id).future);
          if (ZBreakpoints.of(box.maxWidth) != ZWidth.wide) {
            return ZScrollBody(onRefresh: refresh, children: [summary, Gap(24.h), bidList]);
          }
          return ZScrollBody(
            onRefresh: refresh,
            maxWidth: 1100,
            children: [
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [Expanded(child: summary), Gap(24.w), Expanded(child: bidList)],
              ),
            ],
          );
        },
      ),
    );
  }
}

class _ListingSummary extends StatelessWidget {
  final ListingModel listing;
  const _ListingSummary({required this.listing});

  @override
  Widget build(BuildContext context) {
    final name = context.trValue(listing.cropType);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        LayoutBuilder(
          builder: (context, box) => ZNetImage(
            url: listing.imageUrl,
            width: box.maxWidth,
            height: (box.maxWidth * 9 / 16).clamp(160.0, 300.0),
            radius: ZaraiRadius.card,
          ),
        ),
        Gap(14.h),
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(listing.variety == null ? name : '$name (${listing.variety})', style: ZType.h1),
                  Gap(4.h),
                  Wrap(
                    spacing: 6.w,
                    runSpacing: 6.h,
                    children: [
                      ListingStatusPill(status: listing.status),
                      ZStatusPill(
                        label: context.tr(listing.zaraiAgentActive ? 'mode_agent' : 'mode_manual'),
                        tone: listing.zaraiAgentActive ? ZTone.brand : ZTone.neutral,
                        icon: listing.zaraiAgentActive ? ZIcons.bot : ZIcons.user,
                      ),
                    ],
                  ),
                ],
              ),
            ),
            Gap(12.w),
            ZFigure(
              value: rs(listing.unitPricePkr),
              unit: context.tr('per_maund_short'),
              size: 34,
              color: ZaraiColors.nehar,
              align: CrossAxisAlignment.end,
            ),
          ],
        ),
        Gap(14.h),
        ZPanel(
          padding: EdgeInsets.symmetric(horizontal: 14.w, vertical: 4.h),
          child: Column(
            children: [
              ZInfoRow(
                icon: ZIcons.weight,
                label: context.tr('available_qty_short'),
                value: context.tr('qty_maunds', {'qty': qty(listing.quantityAvailableMaund)}),
              ),
              const Divider(height: 1),
              ZInfoRow(icon: ZIcons.grade, label: context.tr('quality_grade'), value: context.trValue(listing.qualityGrade)),
              const Divider(height: 1),
              ZInfoRow(icon: ZIcons.location, label: context.tr('location'), value: listing.pickupLocation ?? '—'),
              if (listing.expectedHarvestDt != null) ...[
                const Divider(height: 1),
                ZInfoRow(
                  icon: ZIcons.calendar,
                  label: context.tr('harvest_deadline'),
                  value: listing.expectedHarvestDt!,
                  valueDirection: TextDirection.ltr,
                ),
              ],
            ],
          ),
        ),
      ],
    );
  }
}
