import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';

import '../../../core/constants/crops.dart';
import '../../../core/l10n/app_strings.dart';
import '../../../shared/widgets/widgets.dart';
import '../models/negotiation_models.dart';
import '../providers/marketplace_providers.dart';
import '../screens/ConfirmDealScreen.dart';
import '../screens/DealScreen.dart';
import '../screens/FarmerChatScreen.dart';
import '../screens/NegotiationThreadScreen.dart';
import '../services/listing_services.dart';
import 'market_widgets.dart';

/// Label and tone for where a negotiation stands, from [myRole]'s side.
(String, ZTone) stageLabel(BuildContext context, NegotiationStage stage, String myRole) => switch (stage) {
      NegotiationStage.noOffer => (context.tr('neg_no_offer'), ZTone.neutral),
      NegotiationStage.awaitingMe => (context.tr('neg_your_turn'), ZTone.warn),
      NegotiationStage.awaitingThem => (context.tr('neg_waiting'), ZTone.info),
      NegotiationStage.accepted =>
        (context.tr(myRole == 'farmer' ? 'neg_accepted_farmer' : 'neg_accepted_buyer'), ZTone.good),
      NegotiationStage.dealMade => (context.tr('st_deal_made'), ZTone.good),
      NegotiationStage.closed => (context.tr('st_inbox_closed'), ZTone.neutral),
    };

/// Opens the chat for a thread: farmers get the voice chat.
void openNegotiationChat(BuildContext context, {required String threadId, required String myRole, String? otherName, String? crop}) {
  Navigator.push(
    context,
    MaterialPageRoute(
      builder: (_) => myRole == 'farmer'
          ? FarmerChatScreen(threadId: threadId, buyerName: otherName ?? '', cropType: crop ?? '')
          : NegotiationThreadScreen(threadId: threadId, role: 'buyer'),
    ),
  );
}

void openDeal(BuildContext context, String dealId) =>
    Navigator.push(context, MaterialPageRoute(builder: (_) => DealScreen(dealId: dealId)));

/// Opens the farmer's confirm-deal form for an accepted offer.
void openConfirmDeal(BuildContext context, {required String threadId, required OfferDetail offer, String? buyerName}) {
  Navigator.push(
    context,
    MaterialPageRoute(builder: (_) => ConfirmDealScreen(threadId: threadId, offer: offer, buyerName: buyerName)),
  );
}

/// One negotiation: crop, the other side, the offer on the table, whose turn
/// it is, and the next step.
class NegotiationCard extends ConsumerStatefulWidget {
  final NegotiationView view;
  const NegotiationCard({super.key, required this.view});

  @override
  ConsumerState<NegotiationCard> createState() => _NegotiationCardState();
}

class _NegotiationCardState extends ConsumerState<NegotiationCard> {
  bool _busy = false;

  NegotiationView get v => widget.view;

  void _chat() => openNegotiationChat(
        context,
        threadId: v.detail.id,
        myRole: v.myRole,
        otherName: v.otherName,
        crop: v.detail.cropType,
      );

  Future<void> _accept(OfferDetail offer) async {
    final ok = await showZConfirm(
      context,
      title: context.tr('accept_offer_title'),
      message: context.tr('offer_line', {'price': rs(offer.offeredPricePkr), 'qty': qty(offer.offeredQuantityMaund)}),
      confirmLabel: context.tr('accept'),
    );
    if (!ok || !mounted) return;
    setState(() => _busy = true);
    try {
      await ListingService.acceptOffer(offer.id);
      refreshMarketActivity(ref.invalidate);
      if (!mounted) return;
      // The farmer goes straight on to pickup and payment details.
      if (v.myRole == 'farmer') {
        openConfirmDeal(context, threadId: v.detail.id, offer: offer.withStatus('accepted'), buyerName: v.otherName);
      } else {
        showZSnack(context, context.tr('offer_accepted_wait_farmer'));
      }
    } catch (e) {
      if (mounted) showZErrorDialog(context, e, onRetry: () => _accept(offer));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final d = v.detail;
    final stage = v.stage;
    final (label, tone) = stageLabel(context, stage, v.myRole);
    final offer = stage == NegotiationStage.accepted ? d.acceptedOffer : d.latestOffer;
    final mineOffer = offer != null && offer.proposedBy == v.myRole;
    final unread = v.summary.unreadCount;

    final actions = <Widget>[
      if (stage == NegotiationStage.awaitingMe && d.activeOffer != null)
        ZButton(
          label: context.tr('accept'),
          icon: ZIcons.check,
          height: 44,
          loading: _busy,
          onPressed: () => _accept(d.activeOffer!),
        ),
      if (stage == NegotiationStage.accepted && v.myRole == 'farmer' && offer != null)
        ZButton(
          label: context.tr('confirm_deal'),
          icon: ZIcons.deal,
          height: 44,
          onPressed: () => openConfirmDeal(context, threadId: d.id, offer: offer, buyerName: v.otherName),
        ),
      if (stage == NegotiationStage.dealMade && d.dealId != null)
        ZButton(label: context.tr('view_deal'), icon: ZIcons.deal, height: 44, onPressed: () => openDeal(context, d.dealId!)),
      ZButton.tonal(
        label: stage == NegotiationStage.awaitingMe ? context.tr('reply_in_chat') : context.tr('open_chat'),
        icon: ZIcons.chat,
        height: 44,
        onPressed: _chat,
      ),
    ];

    return ZPanel(
      onTap: _chat,
      padding: EdgeInsets.all(14.w),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              ZNetImage(
                url: d.imageUrl,
                width: 48.w,
                height: 48.w,
                placeholderIcon: cropInfo(d.cropType).icon,
                placeholderEmoji: cropInfo(d.cropType).emoji,
                placeholderColor: cropInfo(d.cropType).color,
              ),
              Gap(12.w),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(context.trValue(d.cropType), maxLines: 1, overflow: TextOverflow.ellipsis, style: ZType.h3),
                    Text(v.otherName, maxLines: 1, overflow: TextOverflow.ellipsis, style: ZType.caption),
                  ],
                ),
              ),
              Gap(8.w),
              Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  ZStatusPill(label: label, tone: tone),
                  if (unread > 0) ...[Gap(4.h), UnreadBadge(count: unread)],
                ],
              ),
            ],
          ),
          if (offer != null) ...[
            Gap(12.h),
            PriceStrip(
              children: [
                PriceCell(
                  label: context.tr(mineOffer ? 'your_offer' : 'their_offer'),
                  value: offer.offeredPricePkr,
                ),
                PriceCell(label: context.tr('total'), value: offer.total, highlight: true),
              ],
            ),
            Gap(6.h),
            Row(
              children: [
                Icon(ZIcons.weight, size: 13.sp, color: ZaraiColors.matti),
                Gap(4.w),
                Text(context.tr('qty_maunds', {'qty': qty(offer.offeredQuantityMaund)}), style: ZType.caption),
              ],
            ),
          ],
          if (stage == NegotiationStage.accepted && v.myRole == 'buyer') ...[
            Gap(10.h),
            ZBanner(tone: ZTone.good, icon: ZIcons.waiting, message: context.tr('offer_accepted_wait_farmer')),
          ],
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
      ),
    );
  }
}

/// A deal: crop, the other side, price and total, and where it stands.
class DealCard extends StatelessWidget {
  final String dealId;
  final String crop;
  final String otherName;
  final String status;
  final double price;
  final double quantity;
  final int stepsDone;
  const DealCard({
    super.key,
    required this.dealId,
    required this.crop,
    required this.otherName,
    required this.status,
    required this.price,
    required this.quantity,
    required this.stepsDone,
  });

  static const stepKeys = ['step_confirmed', 'step_ready', 'step_picked_up', 'step_completed'];

  @override
  Widget build(BuildContext context) {
    return BidCard(
      onTap: () => openDeal(context, dealId),
      name: otherName.isEmpty ? context.trValue(crop) : otherName,
      subtitle: '${context.trValue(crop)}${listSep(context)}${shortId(dealId)}',
      status: status,
      prices: [
        PriceCell(label: context.tr('per_maund_short'), value: price),
        PriceCell(label: context.tr('total_price'), value: price * quantity, highlight: true),
      ],
      message: context.tr('qty_maunds', {'qty': qty(quantity)}),
      steps: StepTrack(
        labels: [for (final k in stepKeys) context.tr(k)],
        done: stepsDone,
        failed: status == 'cancelled',
      ),
      actions: [
        ZButton.tonal(label: context.tr('view_deal'), icon: ZIcons.deal, height: 44, onPressed: () => openDeal(context, dealId)),
      ],
    );
  }
}

/// "2 active bids" on one of my listings; nothing when there are none.
class OpenBidsBadge extends ConsumerWidget {
  final String listingId;
  const OpenBidsBadge({super.key, required this.listingId});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final n = ref.watch(openNegotiationCountsProvider).valueOrNull?[listingId] ?? 0;
    if (n == 0) return const SizedBox.shrink();
    return ZStatusPill(label: context.tr('n_active_bids', {'n': '$n'}), tone: ZTone.warn, icon: ZIcons.bids);
  }
}

/// Small count of unread messages.
class UnreadBadge extends StatelessWidget {
  final int count;
  const UnreadBadge({super.key, required this.count});

  @override
  Widget build(BuildContext context) {
    return Container(
      constraints: BoxConstraints(minWidth: 20.w),
      padding: EdgeInsets.symmetric(horizontal: 6.w, vertical: 1.h),
      decoration: BoxDecoration(color: ZaraiColors.blight, borderRadius: BorderRadius.circular(10)),
      child: Text(
        count > 99 ? '99+' : '$count',
        textAlign: TextAlign.center,
        textDirection: TextDirection.ltr,
        style: ZType.caption.copyWith(color: Colors.white, fontWeight: FontWeight.w700, height: 1.5),
      ),
    );
  }
}

/// A list of cards with pull-to-refresh, or an empty state.
class ActivityList extends StatelessWidget {
  final List<Widget> children;
  final String emptyText;
  final IconData emptyIcon;
  final Future<void> Function() onRefresh;
  const ActivityList({
    super.key,
    required this.children,
    required this.emptyText,
    required this.onRefresh,
    this.emptyIcon = ZIcons.orders,
  });

  @override
  Widget build(BuildContext context) {
    return ZScrollBody(
      onRefresh: onRefresh,
      padding: EdgeInsets.only(top: 14.h, bottom: 32.h),
      children: children.isEmpty
          ? [Padding(padding: EdgeInsets.only(top: 24.h), child: ZEmptyState(icon: emptyIcon, title: emptyText))]
          : [
              for (var i = 0; i < children.length; i++) ...[
                if (i > 0) Gap(12.h),
                children[i],
              ],
            ],
    );
  }
}
