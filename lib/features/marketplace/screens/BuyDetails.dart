import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';

import 'package:zarailink_app/core/l10n/app_strings.dart';
import 'package:zarailink_app/shared/widgets/widgets.dart';

import '../models/negotiation_models.dart';
import '../providers/marketplace_providers.dart';
import '../services/listing_services.dart';
import '../widgets/market_price_hint.dart';
import '../widgets/market_widgets.dart';
import 'NegotiationThreadScreen.dart';

/// A listing as a buyer sees it. "Start negotiation" opens (or reuses) a
/// thread with the farmer: POST /negotiations/listings/{id}/start.
class BuyProductDetails extends ConsumerWidget {
  final MarketListing listing;
  const BuyProductDetails({super.key, required this.listing});

  Future<void> _start(BuildContext context, WidgetRef ref) async {
    final threadId = await ref.read(startNegotiationProvider.notifier).start(listing.id);
    if (!context.mounted) return;
    if (threadId == null) {
      final err = ref.read(startNegotiationProvider).error;
      showZErrorDialog(context, err ?? Exception(), onRetry: () => _start(context, ref));
      return;
    }
    Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => NegotiationThreadScreen(threadId: threadId, role: 'buyer')),
    );
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = listing;
    final busy = ref.watch(startNegotiationProvider).isLoading;
    final name = context.trValue(l.cropType);

    final details = Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(l.variety == null || l.variety!.isEmpty ? name : '$name (${l.variety})', style: ZType.h1),
                  Gap(4.h),
                  Wrap(spacing: 6.w, runSpacing: 6.h, children: [
                    ZStatusPill(label: context.tr('available'), tone: ZTone.good),
                    ZStatusPill(label: context.trValue(l.qualityGrade), tone: ZTone.brand, icon: ZIcons.grade),
                    if (l.agentAutoNegotiate)
                      ZStatusPill(label: context.trValue('ZaraiAgent'), tone: ZTone.info, icon: ZIcons.bot),
                  ]),
                ],
              ),
            ),
            Gap(12.w),
            ZFigure(
              value: rs(l.unitPricePkr),
              unit: context.tr('per_maund_short'),
              size: 36,
              color: ZaraiColors.nehar,
              align: CrossAxisAlignment.end,
            ),
          ],
        ),
        Gap(16.h),
        ZPanel(
          padding: EdgeInsets.symmetric(horizontal: 14.w, vertical: 4.h),
          child: Column(
            children: [
              ZInfoRow(
                icon: ZIcons.weight,
                label: context.tr('stock'),
                value: context.tr('qty_maunds', {'qty': qty(l.quantityAvailableMaund)}),
              ),
              if (l.minPartitionSizeMaund > 0 && l.minPartitionSizeMaund < l.quantityAvailableMaund) ...[
                const Divider(height: 1),
                ZInfoRow(
                  icon: ZIcons.package,
                  label: context.tr('min_order'),
                  value: context.tr('qty_maunds', {'qty': qty(l.minPartitionSizeMaund)}),
                ),
              ],
              const Divider(height: 1),
              ZInfoRow(icon: ZIcons.location, label: context.tr('location'), value: l.pickupLocation ?? '—'),
            ],
          ),
        ),
        // This month's mandi price next to the asking price (nothing if none).
        MarketPriceCompare(crop: l.cropType, askingPerMaund: l.unitPricePkr, margin: EdgeInsets.only(top: 16.h)),
        Gap(16.h),
        ZPanel(
          padding: EdgeInsets.all(14.w),
          child: Row(
            children: [
              ZAvatar(name: l.farmerName, size: 46),
              Gap(12.w),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(context.tr('seller_info'), style: ZType.caption),
                    Text(l.farmerName ?? context.tr('farmer'), style: ZType.h3),
                    if (l.farmerReliabilityScore != null)
                      Text(
                        '★ ${l.farmerReliabilityScore!.toStringAsFixed(1)}',
                        textDirection: TextDirection.ltr,
                        style: ZType.caption.copyWith(color: ZaraiColors.ink),
                      ),
                  ],
                ),
              ),
              ZStatusPill(label: context.tr('verified_seller'), tone: ZTone.good, icon: ZIcons.verified),
            ],
          ),
        ),
        Gap(16.h),
        Text(context.tr('product_description'), style: ZType.h3),
        Gap(4.h),
        Text(
          (l.description?.trim().isNotEmpty ?? false) ? l.description! : context.tr('product_description_body', {'name': name}),
          style: ZType.body.copyWith(color: ZaraiColors.matti),
        ),
      ],
    );

    return ZScaffold(
      title: name,
      body: LayoutBuilder(
        builder: (context, box) {
          final photo = ZNetImage(
            url: l.imageUrl,
            width: double.infinity,
            height: (box.maxWidth * 9 / 16).clamp(180.0, 320.0),
            radius: ZaraiRadius.card,
          );
          if (ZBreakpoints.of(box.maxWidth) != ZWidth.wide) {
            return ZScrollBody(children: [photo, Gap(16.h), details]);
          }
          return ZScrollBody(
            maxWidth: 1100,
            children: [
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [Expanded(child: photo), Gap(24.w), Expanded(child: details)],
              ),
            ],
          );
        },
      ),
      bottomBar: ZBottomBar(
        children: [
          ZButton(
            label: context.tr('start_negotiation'),
            icon: ZIcons.chat,
            loading: busy,
            onPressed: () => _start(context, ref),
          ),
        ],
      ),
    );
  }
}

/// Opens a negotiation thread for a listing; returns its id, or null on error.
class StartNegotiationNotifier extends AutoDisposeAsyncNotifier<void> {
  @override
  Future<void> build() async {}

  Future<String?> start(String listingId) async {
    state = const AsyncLoading();
    String? id;
    state = await AsyncValue.guard(() async => id = (await ListingService.startNegotiation(listingId)).id);
    if (id != null) ref.invalidate(myThreadsProvider);
    return id;
  }
}

final startNegotiationProvider =
    AutoDisposeAsyncNotifierProvider<StartNegotiationNotifier, void>(StartNegotiationNotifier.new);
