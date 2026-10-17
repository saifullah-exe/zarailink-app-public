import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';

import 'package:zarailink_app/core/l10n/app_strings.dart';
import 'package:zarailink_app/features/marketplace/models/listing_model.dart';
import 'package:zarailink_app/shared/widgets/widgets.dart';

import '../services/listing_services.dart';
import '../widgets/market_widgets.dart';

/// Farmer answers a bid with a counter price (between the buyer's offer and
/// the listing price). Pops `true` when the counter was sent.
class CounterOffer extends ConsumerStatefulWidget {
  final FarmerBidModel bid;
  final double listedPrice;
  final String? threadId;

  /// Maunds on offer; sent with the counter so the buyer sees the full deal.
  final double? quantityMaund;

  const CounterOffer({super.key, required this.bid, required this.listedPrice, this.threadId, this.quantityMaund});

  @override
  ConsumerState<CounterOffer> createState() => CounterState();
}

class CounterState extends ConsumerState<CounterOffer> {
  late final _price = TextEditingController(text: widget.listedPrice.toStringAsFixed(0));
  final _message = TextEditingController();

  @override
  void dispose() {
    _price.dispose();
    _message.dispose();
    super.dispose();
  }

  /// Key of the first problem with the typed price, or null.
  String? _check(double? p) {
    if (p == null || p <= 0) return 'err_counter_valid';
    if (p > widget.listedPrice) return 'err_counter_gt_list';
    if (p <= widget.bid.buyerOfferPrice) return 'err_counter_le_offer';
    return null;
  }

  Future<void> _send() async {
    final price = double.tryParse(_price.text.trim().replaceAll(',', ''));
    final problem = _check(price);
    if (problem != null) {
      showZSnack(context, context.tr(problem), tone: ZTone.bad);
      return;
    }
    final ok = await ref.read(counterOfferProvider.notifier).send(
          bid: widget.bid,
          threadId: widget.threadId ?? widget.bid.threadId,
          price: price!,
          quantityMaund: widget.quantityMaund,
          message: _message.text.trim(),
        );
    if (!mounted) return;
    if (ok) {
      showZSnack(context, context.tr('counter_sent'), tone: ZTone.good);
      Navigator.pop(context, true);
    } else {
      showZSnack(context, context.tr('load_failed'), tone: ZTone.bad);
    }
  }

  @override
  Widget build(BuildContext context) {
    final bid = widget.bid;
    final sending = ref.watch(counterOfferProvider).isLoading;
    return ZScaffold(
      title: context.tr('bid_negotiation'),
      body: ZScrollBody(
        children: [
          BidCard(
            name: bid.buyerName,
            subtitle:
                '★ ${bid.buyerRating.toStringAsFixed(1)}${listSep(context)}${context.tr('round_n', {'n': '${bid.roundNumber}'})}',
            status: bid.status,
            prices: [
              PriceCell(label: context.tr('your_listing_price'), value: widget.listedPrice),
              PriceCell(label: context.tr('buyers_offer'), value: bid.buyerOfferPrice, highlight: true),
              if (bid.agentCounterPrice != null)
                PriceCell(label: context.tr('previous_counter'), value: bid.agentCounterPrice!),
            ],
            message: bid.buyerMessage,
          ),
          Gap(20.h),
          ZField(
            label: context.tr('your_counter_price'),
            controller: _price,
            keyboardType: TextInputType.number,
            textDirection: TextDirection.ltr,
            inputFormatters: [FilteringTextInputFormatter.digitsOnly],
            helper: context.tr('counter_range', {'min': rs(bid.buyerOfferPrice), 'max': rs(widget.listedPrice)}),
            prefix: Padding(
              padding: EdgeInsetsDirectional.only(start: 14.w, end: 8.w, top: 14.h),
              child: Text(context.tr('rs'), style: ZType.label),
            ),
          ),
          Gap(16.h),
          ZField(
            label: context.tr('message_optional'),
            controller: _message,
            hint: context.tr('counter_terms_hint'),
            maxLines: 3,
            maxLength: 300,
          ),
        ],
      ),
      bottomBar: ZBottomBar(
        children: [ZButton(label: context.tr('send_counter_btn'), loading: sending, onPressed: _send)],
      ),
    );
  }
}

class CounterOfferNotifier extends AutoDisposeAsyncNotifier<void> {
  @override
  Future<void> build() async {}

  /// On a negotiation thread this places a formal counter-offer. Bids
  /// without a thread can only be declined, which asks the buyer to bid again.
  Future<bool> send({
    required FarmerBidModel bid,
    required String? threadId,
    required double price,
    required double? quantityMaund,
    required String message,
  }) async {
    state = const AsyncLoading();
    state = await AsyncValue.guard(() async {
      if (threadId != null) {
        await ListingService.sendOffer(
          threadId: threadId,
          offeredPricePkr: price,
          offeredQuantityMaund: quantityMaund ?? 0,
          messageToOtherParty: message.isEmpty ? null : message,
        );
      } else if (bid.offerId != null) {
        await ListingService.rejectOffer(bid.offerId!);
      } else {
        await ListingService.respondToBid(bidId: bid.id, action: 'reject');
      }
    });
    return !state.hasError;
  }
}

final counterOfferProvider = AutoDisposeAsyncNotifierProvider<CounterOfferNotifier, void>(CounterOfferNotifier.new);
