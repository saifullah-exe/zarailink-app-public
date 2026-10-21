import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';

import 'package:zarailink_app/core/l10n/app_strings.dart';
import 'package:zarailink_app/shared/widgets/widgets.dart';

import '../mandi_rates.dart';
import '../models/negotiation_models.dart';
import '../providers/marketplace_providers.dart';
import '../screens/BidCompleteScreen.dart';
import '../services/listing_services.dart';
import '../widgets/market_price_hint.dart';
import '../widgets/market_widgets.dart';

class PlaceBidPage extends ConsumerStatefulWidget {
  final MarketListing listing;
  const PlaceBidPage({super.key, required this.listing});

  /// ZaraiLink's service fee on a bid's value.
  static const platformFeeRate = 0.01;

  @override
  ConsumerState<PlaceBidPage> createState() => _PlaceBidPageState();
}

class _PlaceBidPageState extends ConsumerState<PlaceBidPage> {
  late final _price = TextEditingController(text: widget.listing.unitPricePkr.toStringAsFixed(0));
  late final _qty = TextEditingController(
    text: qty(widget.listing.minPartitionSizeMaund > 0 ? widget.listing.minPartitionSizeMaund : 1),
  );
  final _note = TextEditingController();

  @override
  void dispose() {
    for (final c in [_price, _qty, _note]) {
      c.dispose();
    }
    super.dispose();
  }

  double get _p => double.tryParse(_price.text.trim()) ?? 0;
  double get _q => double.tryParse(_qty.text.trim()) ?? 0;

  /// Key of the first problem, or null.
  String? get _problem {
    final l = widget.listing;
    if (_p <= 0) return 'err_valid_price';
    if (_q <= 0) return 'err_valid_qty';
    if (_q > l.quantityAvailableMaund) return 'bid_err_too_much';
    if (l.minPartitionSizeMaund > 0 && _q < l.minPartitionSizeMaund) return 'bid_err_too_little';
    return null;
  }

  Future<void> _submit() async {
    final problem = _problem;
    if (problem != null) {
      showZSnack(context, context.tr(problem, {'qty': qty(widget.listing.minPartitionSizeMaund)}), tone: ZTone.bad);
      return;
    }
    final threadId = await ref.read(placeBidProvider.notifier).place(
          listingId: widget.listing.id,
          price: _p,
          quantityMaund: _q,
          note: _note.text.trim(),
        );
    if (!mounted) return;
    if (threadId == null) {
      showZErrorDialog(context, ref.read(placeBidProvider).error ?? Exception(), onRetry: _submit);
      return;
    }
    Navigator.pushReplacement(
      context,
      MaterialPageRoute(
        builder: (_) => BidPlacedScreen(
          listing: widget.listing,
          price: _p,
          quantityMaund: _q,
          note: _note.text.trim(),
          threadId: threadId,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final l = widget.listing;
    final busy = ref.watch(placeBidProvider).isLoading;
    final rate = rateFor(ref.watch(mandiRatesProvider).valueOrNull ?? const [], l.cropType);
    final number = [FilteringTextInputFormatter.allow(RegExp(r'^\d{0,7}(\.\d{0,2})?'))];

    return ZScaffold(
      title: context.tr('place_bid'),
      body: ZScrollBody(
        children: [
          ZPanel(
            child: ListingRow(
              crop: l.cropType,
              variety: l.variety,
              imageUrl: l.imageUrl,
              quantityMaund: l.quantityAvailableMaund,
              pricePerMaund: l.unitPricePkr,
              grade: l.qualityGrade,
              place: l.pickupLocation,
            ),
          ),
          if (rate != null) ...[
            Gap(10.h),
            ZBanner(
              tone: ZTone.info,
              icon: ZIcons.chart,
              message: context.tr('bid_market_range', {'min': rs(rate.min), 'max': rs(rate.max)}),
            ),
          ],
          MarketPriceCompare(
            crop: l.cropType,
            askingPerMaund: l.unitPricePkr,
            compact: true,
            margin: EdgeInsets.only(top: 10.h),
          ),
          Gap(20.h),
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: ZField(
                  label: context.tr('price_per_maund_rs'),
                  controller: _price,
                  keyboardType: const TextInputType.numberWithOptions(decimal: true),
                  inputFormatters: number,
                  textDirection: TextDirection.ltr,
                ),
              ),
              Gap(10.w),
              Expanded(
                child: ZField(
                  label: context.tr('qty_maunds_label'),
                  controller: _qty,
                  keyboardType: const TextInputType.numberWithOptions(decimal: true),
                  inputFormatters: number,
                  textDirection: TextDirection.ltr,
                  helper: l.minPartitionSizeMaund > 0
                      ? context.tr('bid_min_qty', {'qty': qty(l.minPartitionSizeMaund)})
                      : null,
                ),
              ),
            ],
          ),
          Gap(14.h),
          ZField(label: context.tr('note_optional'), controller: _note, maxLines: 2),
          Gap(20.h),
          ListenableBuilder(
            listenable: Listenable.merge([_price, _qty]),
            builder: (context, _) {
              final subtotal = _p * _q;
              final fee = subtotal * PlaceBidPage.platformFeeRate;
              return ZPanel(
                padding: EdgeInsets.symmetric(horizontal: 14.w, vertical: 6.h),
                child: Column(
                  children: [
                    ZInfoRow(icon: ZIcons.money, label: context.tr('subtotal'), value: fmt(subtotal)),
                    ZInfoRow(icon: ZIcons.info, label: context.tr('platform_fee'), value: fmt(fee)),
                    const Divider(height: 1),
                    Padding(
                      padding: EdgeInsets.symmetric(vertical: 10.h),
                      child: Row(
                        children: [
                          Expanded(child: Text(context.tr('total_bid_value'), style: ZType.label)),
                          Text(
                            '${context.tr('rs')} ${rs(subtotal + fee)}',
                            textDirection: TextDirection.ltr,
                            style: ZType.figure(28, color: ZaraiColors.nehar),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              );
            },
          ),
        ],
      ),
      bottomBar: ZBottomBar(
        children: [ZButton(label: context.tr('submit_bid'), icon: ZIcons.bids, loading: busy, onPressed: _submit)],
      ),
    );
  }
}

/// Opens (or reuses) the negotiation for a listing and sends the bid as an
/// offer on it. Returns the thread id, or null on error.
class PlaceBidNotifier extends AutoDisposeAsyncNotifier<void> {
  @override
  Future<void> build() async {}

  Future<String?> place({
    required String listingId,
    required double price,
    required double quantityMaund,
    required String note,
  }) async {
    state = const AsyncLoading();
    String? id;
    state = await AsyncValue.guard(() async {
      final thread = await ListingService.startNegotiation(listingId);
      await ListingService.sendOffer(
        threadId: thread.id,
        offeredPricePkr: price,
        offeredQuantityMaund: quantityMaund,
        messageToOtherParty: note.isEmpty ? null : note,
      );
      id = thread.id;
    });
    if (id != null) {
      ref.invalidate(myThreadsProvider);
      ref.invalidate(myOrdersProvider);
    }
    return id;
  }
}

final placeBidProvider = AutoDisposeAsyncNotifierProvider<PlaceBidNotifier, void>(PlaceBidNotifier.new);
