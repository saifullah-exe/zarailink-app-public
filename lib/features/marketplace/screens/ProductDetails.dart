import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';

import 'package:zarailink_app/core/constants/crops.dart';
import 'package:zarailink_app/core/l10n/app_strings.dart';
import 'package:zarailink_app/features/marketplace/models/listing_model.dart';
import 'package:zarailink_app/shared/widgets/widgets.dart';

import '../providers/marketplace_providers.dart';
import '../widgets/market_widgets.dart';
import '../widgets/negotiation_card.dart';
import 'agent_log_screen.dart';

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
      actions: [
        if (listing.zaraiAgentActive)
          IconButton(
            tooltip: context.tr('agent_log_title'),
            icon: const Icon(ZIcons.bot),
            onPressed: () => Navigator.push(
              context,
              MaterialPageRoute(builder: (_) => AgentLogScreen(listingId: listing.id, crop: listing.cropType)),
            ),
          ),
      ],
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
    final info = cropInfo(listing.cropType);
    final radius = BorderRadius.circular(ZaraiRadius.modal);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        // Photo with the crop and price set over a dark fade at the bottom.
        LayoutBuilder(
          builder: (context, box) {
            final h = (box.maxWidth * 10 / 16).clamp(200.0, 320.0);
            return DecoratedBox(
              decoration: BoxDecoration(borderRadius: radius, boxShadow: ZPanel.shadow),
              child: ClipRRect(
                borderRadius: radius,
                child: SizedBox(
                  height: h,
                  child: Stack(
                    fit: StackFit.expand,
                    children: [
                      ZNetImage(
                        url: listing.imageUrl,
                        width: box.maxWidth,
                        height: h,
                        radius: 0,
                        placeholderIcon: info.icon,
                        placeholderEmoji: info.emoji,
                        placeholderColor: info.color,
                      ),
                      const DecoratedBox(
                        decoration: BoxDecoration(
                          gradient: LinearGradient(
                            begin: Alignment.topCenter,
                            end: Alignment.bottomCenter,
                            stops: [0.35, 1],
                            colors: [Color(0x00000000), Color(0xC7062A1E)],
                          ),
                        ),
                      ),
                      PositionedDirectional(
                        top: 12.h,
                        start: 12.w,
                        end: 12.w,
                        child: Wrap(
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
                      ),
                      PositionedDirectional(
                        start: 16.w,
                        end: 16.w,
                        bottom: 14.h,
                        child: Row(
                          crossAxisAlignment: CrossAxisAlignment.end,
                          children: [
                            Expanded(
                              child: Text(
                                listing.variety == null || listing.variety!.isEmpty ? name : '$name (${listing.variety})',
                                maxLines: 2,
                                overflow: TextOverflow.ellipsis,
                                style: ZType.h1.copyWith(color: Colors.white, height: 1.3),
                              ),
                            ),
                            Gap(12.w),
                            ZFigure(
                              value: rs(listing.unitPricePkr),
                              unit: context.tr('per_maund_short'),
                              size: 32,
                              color: ZaraiColors.sarson,
                              unitColor: Colors.white.withValues(alpha: 0.85),
                              align: CrossAxisAlignment.end,
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            );
          },
        ),
        Gap(14.h),
        ZTileGrid(
          columns: 2,
          tileHeight: 76,
          spacing: 10,
          children: [
            ZStatTile(
              icon: ZIcons.weight,
              color: ZaraiColors.harvest,
              value: context.tr('qty_maunds', {'qty': qty(listing.quantityAvailableMaund)}),
              label: context.tr('available_qty_short'),
            ),
            ZStatTile(
              icon: ZIcons.grade,
              color: ZaraiColors.nehar,
              value: context.trValue(listing.qualityGrade),
              label: context.tr('quality_grade'),
            ),
          ],
        ),
        Gap(12.h),
        ZPanel(
          padding: EdgeInsets.symmetric(horizontal: 14.w, vertical: 4.h),
          child: Column(
            children: [
              ZInfoRow(
                icon: ZIcons.money,
                iconColor: ZaraiColors.leaf,
                label: context.tr('mk_stock_value'),
                value: fmt(listing.unitPricePkr * listing.quantityAvailableMaund),
              ),
              const Divider(height: 1),
              ZInfoRow(
                icon: ZIcons.location,
                iconColor: ZaraiColors.berry,
                label: context.tr('location'),
                value: listing.pickupLocation ?? '—',
              ),
              if (listing.expectedHarvestDt != null) ...[
                const Divider(height: 1),
                ZInfoRow(
                  icon: ZIcons.calendar,
                  iconColor: ZaraiColors.sky,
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
