import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:url_launcher/url_launcher.dart';

import 'package:zarailink_app/core/constants/crops.dart';
import 'package:zarailink_app/core/l10n/app_strings.dart';
import 'package:zarailink_app/shared/widgets/widgets.dart';

import '../models/deal_models.dart';
import '../providers/thread_provider.dart';
import '../widgets/market_widgets.dart';
import '../widgets/negotiation_card.dart' show DealCard, openNegotiationChat;
import 'package:zarailink_app/core/errors/app_error.dart';

/// A confirmed deal, for both sides: what was agreed, how the buyer pays and
/// into which account, the farmer's number, pickup, and the next step
/// (ready → picked up → completed, then rating each other).
class DealScreen extends ConsumerWidget {
  final String dealId;
  const DealScreen({super.key, required this.dealId});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final async = ref.watch(dealProvider(dealId));
    return ZScaffold(
      title: context.tr('deal_title'),
      body: async.when(
        skipLoadingOnRefresh: true,
        loading: () => const Center(child: ZLoader()),
        // The server's reason, not a generic "check your internet".
        error: (e, _) => Center(
          child: ZErrorState(
            message: [describeError(e).message, ?describeError(e).detail].join('\n\n'),
            onRetry: () => ref.invalidate(dealProvider(dealId)),
          ),
        ),
        data: (s) => _DealBody(state: s, dealId: dealId),
      ),
      bottomBar: async.valueOrNull == null ? null : _Actions(state: async.valueOrNull!, dealId: dealId),
    );
  }
}

class _DealBody extends ConsumerWidget {
  final DealState state;
  final String dealId;
  const _DealBody({required this.state, required this.dealId});

  Future<void> _call(BuildContext context, String phone) async {
    final launched = await launchUrl(Uri(scheme: 'tel', path: phone)).catchError((_) => false);
    if (launched) return;
    await Clipboard.setData(ClipboardData(text: phone));
    if (context.mounted) showZSnack(context, context.tr('number_copied', {'phone': phone}));
  }

  Future<void> _copy(BuildContext context, String text) async {
    await Clipboard.setData(ClipboardData(text: text));
    if (context.mounted) showZSnack(context, context.tr('copied'));
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final d = state.deal;
    final crop = state.thread?.cropType ?? '';
    final payLabel = paymentLabel(context, d.paymentMethod);
    final account = d.paymentAccount;

    return ZScrollBody(
      onRefresh: () => ref.refresh(dealProvider(dealId).future),
      children: [
        // What and with whom
        ZPanel(
          padding: EdgeInsets.all(14.w),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  ZNetImage(
                    url: state.thread?.imageUrl,
                    width: 52.w,
                    height: 52.w,
                    placeholderIcon: cropInfo(crop).icon,
                    placeholderEmoji: cropInfo(crop).emoji,
                    placeholderColor: cropInfo(crop).color,
                  ),
                  Gap(12.w),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(crop.isEmpty ? shortId(d.id) : context.trValue(crop), style: ZType.h3),
                        if (state.otherName.isNotEmpty)
                          Text(
                            context.tr(state.isFarmer ? 'buyer_is' : 'farmer_is', {'name': state.otherName}),
                            style: ZType.caption,
                          ),
                      ],
                    ),
                  ),
                  OfferStatusPill(status: d.status),
                ],
              ),
              Gap(14.h),
              Text(context.tr('total_value'), style: ZType.caption),
              Text(
                '${context.tr('rs')} ${rs(d.total)}',
                textDirection: TextDirection.ltr,
                textAlign: TextAlign.start,
                style: ZType.figure(40, color: ZaraiColors.nehar),
              ),
              Text(
                context.tr('offer_line', {'price': rs(d.agreedPrice), 'qty': qty(d.agreedQuantity)}),
                style: ZType.bodySm,
              ),
              Gap(14.h),
              StepTrack(
                labels: [for (final k in DealCard.stepKeys) context.tr(k)],
                done: d.stepsDone,
                failed: d.isCancelled,
              ),
            ],
          ),
        ),
        Gap(12.h),
        ZBanner(
          tone: d.isCancelled ? ZTone.bad : (d.status == 'completed' ? ZTone.good : ZTone.info),
          icon: d.isCancelled ? ZIcons.notOk : (d.status == 'completed' ? ZIcons.ok : ZIcons.info),
          message: _nextStepText(context, state),
        ),
        if (state.dispute != null) ...[Gap(10.h), _DisputeBanner(dispute: state.dispute!, mine: state.dispute!.raisedById != state.otherId)],
        Gap(20.h),
        // Payment
        ZSectionHeader(title: context.tr('payment')),
        ZPanel(
          padding: EdgeInsets.symmetric(horizontal: 14.w, vertical: 4.h),
          child: Column(
            children: [
              ZInfoRow(icon: ZIcons.money, label: context.tr('payment_method_short'), value: payLabel),
              if (account != null) ...[
                const Divider(height: 1),
                InkWell(
                  onTap: () => _copy(context, account),
                  child: ZInfoRow(
                    icon: ZIcons.price,
                    label: context.tr(state.isFarmer ? 'paid_into' : 'pay_into'),
                    value: account,
                    valueDirection: TextDirection.ltr,
                  ),
                ),
              ],
              const Divider(height: 1),
              ZInfoRow(icon: ZIcons.price, label: context.tr('amount'), value: fmt(d.total), valueColor: ZaraiColors.nehar),
            ],
          ),
        ),
        if (!state.isFarmer && !d.isFinished) ...[
          Gap(8.h),
          Text(
            context.tr(d.paymentMethod == 'cash' ? 'pay_hint_cash' : 'pay_hint_transfer', {'method': payLabel}),
            style: ZType.caption,
          ),
        ],
        Gap(20.h),
        // Contact
        ZSectionHeader(title: context.tr('contact')),
        ZPanel(
          padding: EdgeInsets.all(14.w),
          child: Row(
            children: [
              ZAvatar(name: state.isFarmer ? null : state.otherName, size: 42),
              Gap(12.w),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      context.tr(state.isFarmer ? 'your_number_shared' : 'farmer_phone'),
                      style: ZType.caption,
                    ),
                    Text(
                      d.farmerPhone.isEmpty ? '—' : d.farmerPhone,
                      textDirection: TextDirection.ltr,
                      style: ZType.h3,
                    ),
                  ],
                ),
              ),
              if (!state.isFarmer && d.farmerPhone.isNotEmpty)
                IconButton.filled(
                  tooltip: context.tr('call'),
                  onPressed: () => _call(context, d.farmerPhone),
                  style: IconButton.styleFrom(backgroundColor: ZaraiColors.nehar),
                  icon: Icon(ZIcons.call, size: 20.sp, color: Colors.white),
                ),
            ],
          ),
        ),
        if (state.thread != null) ...[
          Gap(8.h),
          Align(
            alignment: AlignmentDirectional.centerStart,
            child: TextButton.icon(
              onPressed: () => openNegotiationChat(
                context,
                threadId: d.threadId,
                myRole: state.myRole,
                otherName: state.otherName,
                crop: crop,
              ),
              icon: Icon(ZIcons.chat, size: 18.sp),
              label: Text(context.tr('view_thread')),
            ),
          ),
        ],
        Gap(12.h),
        // Pickup
        ZSectionHeader(title: context.tr('pickup')),
        ZPanel(
          padding: EdgeInsets.symmetric(horizontal: 14.w, vertical: 4.h),
          child: Column(
            children: [
              ZInfoRow(icon: ZIcons.location, label: context.tr('address'), value: d.pickupAddress.isEmpty ? '—' : d.pickupAddress),
              if (d.preferredPickupDate != null) ...[
                const Divider(height: 1),
                ZInfoRow(
                  icon: ZIcons.calendar,
                  label: context.tr('date'),
                  value: d.preferredPickupDate!,
                  valueDirection: TextDirection.ltr,
                ),
              ],
              if (d.notes != null) ...[
                const Divider(height: 1),
                ZInfoRow(icon: ZIcons.notes, label: context.tr('notes'), value: d.notes!),
              ],
            ],
          ),
        ),
        if (state.canDispute) ...[
          Gap(16.h),
          Align(
            alignment: AlignmentDirectional.centerStart,
            child: TextButton.icon(
              style: TextButton.styleFrom(foregroundColor: ZaraiColors.blight),
              onPressed: () => showZSheet<void>(context, builder: (_) => _DisputeSheet(dealId: dealId)),
              icon: Icon(ZIcons.warning, size: 18.sp),
              label: Text(context.tr('dispute_report')),
            ),
          ),
        ],
      ],
    );
  }

  static String _nextStepText(BuildContext context, DealState s) {
    final other = s.otherName.isEmpty ? context.tr(s.isFarmer ? 'buyer' : 'farmer') : s.otherName;
    final key = switch (s.deal.status) {
      'confirmed' => s.isFarmer ? 'next_farmer_confirmed' : 'next_buyer_confirmed',
      'ready_for_pickup' => s.isFarmer ? 'next_farmer_ready' : 'next_buyer_ready',
      'picked_up' => 'next_picked_up',
      'completed_by_farmer' || 'completed_by_buyer' => s.waitingForOther ? 'next_wait_other_complete' : 'next_other_completed',
      'completed' => 'next_completed',
      'cancelled' => 'next_cancelled',
      'disputed' => 'next_disputed',
      _ => 'next_picked_up',
    };
    return context.tr(key, {'name': other});
  }
}

/// The deal's next step for this side, cancel, and rating once completed.
class _Actions extends ConsumerWidget {
  final DealState state;
  final String dealId;
  const _Actions({required this.state, required this.dealId});

  static const _nextLabel = {
    'ready_for_pickup': 'mark_ready',
    'picked_up': 'mark_picked_up',
    'completed': 'mark_completed',
  };

  Future<void> _run(BuildContext context, WidgetRef ref, String status) async {
    if (status == 'cancelled') {
      final ok = await showZConfirm(
        context,
        title: context.tr('cancel_deal_q'),
        message: context.tr('cancel_deal_body'),
        confirmLabel: context.tr('cancel_deal'),
        destructive: true,
      );
      if (!ok) return;
    }
    final err = await ref.read(dealProvider(dealId).notifier).setStatus(status);
    if (err != null && context.mounted) showZErrorDialog(context, err, onRetry: () => _run(context, ref, status));
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final next = state.nextStatus;
    final buttons = <Widget>[
      if (state.canCancel)
        ZButton.secondary(
          label: context.tr('cancel_deal'),
          onPressed: state.busy ? null : () => _run(context, ref, 'cancelled'),
        ),
      if (next != null)
        ZButton(
          label: context.tr(_nextLabel[next]!),
          loading: state.busy,
          onPressed: () => _run(context, ref, next),
        ),
      if (state.deal.status == 'completed')
        ZButton(
          label: context.tr('rate_name', {'name': state.otherName.isEmpty ? context.tr(state.isFarmer ? 'buyer' : 'farmer') : state.otherName}),
          icon: ZIcons.star,
          loading: state.busy,
          onPressed: () => showZSheet<void>(context, builder: (_) => _RateSheet(dealId: dealId)),
        ),
    ];
    if (buttons.isEmpty) return const SizedBox.shrink();
    return ZBottomBar(children: buttons);
  }
}

class _RateSheet extends ConsumerStatefulWidget {
  final String dealId;
  const _RateSheet({required this.dealId});

  @override
  ConsumerState<_RateSheet> createState() => _RateSheetState();
}

class _RateSheetState extends ConsumerState<_RateSheet> {
  int _stars = 5;
  final _comment = TextEditingController();
  bool _sending = false;

  @override
  void dispose() {
    _comment.dispose();
    super.dispose();
  }

  Future<void> _send() async {
    setState(() => _sending = true);
    final err = await ref.read(dealProvider(widget.dealId).notifier).rate(_stars, _comment.text.trim());
    if (!mounted) return;
    setState(() => _sending = false);
    if (err != null) {
      showZErrorDialog(context, err, onRetry: _send);
      return;
    }
    Navigator.pop(context);
    showZSnack(context, context.tr('thanks_rating'));
  }

  @override
  Widget build(BuildContext context) {
    return ZPage(
      padding: EdgeInsets.only(bottom: 20.h),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(context.tr('rate_deal'), style: ZType.h2),
          Gap(12.h),
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              for (var i = 1; i <= 5; i++)
                IconButton(
                  tooltip: '$i',
                  onPressed: () => setState(() => _stars = i),
                  icon: Icon(
                    ZIcons.star,
                    size: 34.sp,
                    color: i <= _stars ? ZaraiColors.sarson : ZaraiColors.rule,
                  ),
                ),
            ],
          ),
          Gap(12.h),
          ZField(label: context.tr('note_optional'), controller: _comment, maxLines: 3, maxLength: 1000),
          Gap(12.h),
          ZButton(label: context.tr('send'), loading: _sending, onPressed: _send),
        ],
      ),
    );
  }
}

/// The problem reported on this deal and, once an admin decided, the outcome.
class _DisputeBanner extends StatelessWidget {
  final Dispute dispute;
  final bool mine;
  const _DisputeBanner({required this.dispute, required this.mine});

  @override
  Widget build(BuildContext context) {
    final reason = context.tr('dispute_r_${dispute.reason}');
    final lines = [
      context.tr(mine ? 'dispute_by_me' : 'dispute_by_other', {'reason': reason}),
      if (dispute.description != null && dispute.description!.trim().isNotEmpty) '"${dispute.description!.trim()}"',
      context.tr('dispute_status_${dispute.isOpen ? 'open' : dispute.status}'),
      if (dispute.resolutionNote != null && dispute.resolutionNote!.trim().isNotEmpty) dispute.resolutionNote!.trim(),
    ];
    final tone = dispute.isOpen ? ZTone.warn : (dispute.status == 'upheld' ? ZTone.good : ZTone.info);
    return ZBanner(tone: tone, icon: ZIcons.warning, message: lines.join('\n'));
  }
}

/// Module 9: either party flags a problem with the deal (not delivered, not
/// picked up, not paid, quality, other). The deal is frozen until an admin
/// looks at it, and the other side is told.
class _DisputeSheet extends ConsumerStatefulWidget {
  final String dealId;
  const _DisputeSheet({required this.dealId});

  @override
  ConsumerState<_DisputeSheet> createState() => _DisputeSheetState();
}

class _DisputeSheetState extends ConsumerState<_DisputeSheet> {
  String? _reason;
  final _text = TextEditingController();
  bool _sending = false;

  @override
  void dispose() {
    _text.dispose();
    super.dispose();
  }

  Future<void> _send() async {
    final reason = _reason;
    if (reason == null) {
      showZSnack(context, context.tr('dispute_pick_reason'), tone: ZTone.bad);
      return;
    }
    if (reason == 'other' && _text.text.trim().isEmpty) {
      showZSnack(context, context.tr('dispute_need_text'), tone: ZTone.bad);
      return;
    }
    setState(() => _sending = true);
    final err = await ref.read(dealProvider(widget.dealId).notifier).dispute(reason, _text.text.trim());
    if (!mounted) return;
    setState(() => _sending = false);
    if (err != null) {
      showZErrorDialog(context, err, onRetry: _send);
      return;
    }
    Navigator.pop(context);
    showZSnack(context, context.tr('dispute_sent'), tone: ZTone.good);
  }

  @override
  Widget build(BuildContext context) {
    return ZPage(
      padding: EdgeInsets.only(bottom: 20.h),
      child: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(context.tr('dispute_report'), style: ZType.h2),
            Text(context.tr('dispute_body'), style: ZType.bodySm.copyWith(color: ZaraiColors.matti)),
            Gap(12.h),
            RadioGroup<String>(
              groupValue: _reason,
              onChanged: (v) => setState(() => _reason = v),
              child: Column(
                children: [
                  for (final r in disputeReasons)
                    RadioListTile<String>(
                      contentPadding: EdgeInsets.zero,
                      value: r,
                      title: Text(context.tr('dispute_r_$r'), style: ZType.label),
                    ),
                ],
              ),
            ),
            Gap(8.h),
            ZField(label: context.tr('dispute_details'), controller: _text, maxLines: 4, maxLength: 2000),
            Gap(12.h),
            ZButton.danger(label: context.tr('dispute_send'), loading: _sending, onPressed: _send),
          ],
        ),
      ),
    );
  }
}
