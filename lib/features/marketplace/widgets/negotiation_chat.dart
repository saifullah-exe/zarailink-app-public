import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';

import '../../../core/errors/app_error.dart';
import '../../../core/l10n/app_strings.dart';
import '../../../core/services/api_service.dart' show ApiException;
import '../../../core/voice/intent_router.dart';
import '../../../core/voice/mandate_parser.dart';
import '../../../core/voice/voice_confirm.dart';
import '../../../core/voice/voice_mic_button.dart';
import '../../../core/voice/voice_service.dart';
import '../../../shared/widgets/widgets.dart';
import '../models/negotiation_models.dart';
import '../providers/thread_provider.dart';
import 'market_price_hint.dart';
import 'market_widgets.dart';
import 'negotiation_card.dart' show openConfirmDeal, openDeal;

class NegotiationChat extends ConsumerStatefulWidget {
  final String threadId;
  final String myRole; // 'buyer' | 'farmer'
  final bool voice;
  final bool readOnly;
  final String? otherNameHint;
  final String? cropHint;

  const NegotiationChat({
    super.key,
    required this.threadId,
    required this.myRole,
    this.voice = false,
    this.readOnly = false,
    this.otherNameHint,
    this.cropHint,
  });

  @override
  ConsumerState<NegotiationChat> createState() => _NegotiationChatState();
}

class _NegotiationChatState extends ConsumerState<NegotiationChat> {
  final _text = TextEditingController();
  final _scroll = ScrollController();

  ThreadController get _ctl => ref.read(threadProvider(widget.threadId).notifier);

  @override
  void dispose() {
    _text.dispose();
    _scroll.dispose();
    super.dispose();
  }

  void _toBottom() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!_scroll.hasClients) return;
      _scroll.animateTo(_scroll.position.maxScrollExtent,
          duration: const Duration(milliseconds: 250), curve: Curves.easeOut);
    });
  }

  void _report(Object? error) {
    if (error != null && mounted) showZErrorDialog(context, error);
  }

  Future<void> _sendText() async {
    final t = _text.text.trim();
    if (t.isEmpty) return;
    _text.clear();
    _report(await _ctl.sendText(t));
  }

  /// My side of the thread, from the loaded thread (falls back to the hint).
  String get _role => ref.read(threadProvider(widget.threadId)).valueOrNull?.roleOf(widget.myRole) ?? widget.myRole;

  /// Accepts [offer]. The farmer then goes straight on to confirm the deal
  /// (pickup, payment, phone); the buyer waits for that.
  Future<void> _accept(OfferDetail offer) async {
    final err = await _ctl.accept(offer.id);
    if (err is ApiException && err.statusCode == 409) {
      // ZaraiAgent listing: another buyer just bought it, or it is no longer
      // for sale. Nothing was saved; show the server's sentence and reload.
      await _ctl.reload();
      if (!mounted) return;
      final e = describeError(err);
      await showZAlert(context, title: e.title, message: e.message, detail: e.detail, tone: ZTone.warn);
      return;
    }
    _report(err);
    if (err != null || !mounted) return;
    if (_role == 'farmer') {
      final t = ref.read(threadProvider(widget.threadId)).valueOrNull?.thread;
      openConfirmDeal(context, threadId: widget.threadId, offer: offer.withStatus('accepted'), buyerName: t?.buyerName);
    } else {
      showZSnack(context, context.tr('offer_accepted_wait_farmer'), tone: ZTone.good);
    }
  }

  String _offerSpoken(OfferDetail o) =>
      context.tr('offer_spoken', {'price': rs(o.offeredPricePkr), 'qty': qty(o.offeredQuantityMaund)});

  Future<void> _onVoice(String text, OfferDetail? pending) async {
    final voice = ref.read(voiceServiceProvider);
    final d = parseMandate(text);
    final price = d.counterPrice ?? d.preferredPrice ?? d.reservationPrice;
    if (price != null || d.quantityKg != null) {
      _offerSheet(price: price == null ? null : d.perMaund(price), qtyMaund: d.quantityKg == null ? null : d.quantityKg! / 40);
      return;
    }
    final reply = offerReply(text);
    if (pending == null || reply == null) {
      showZSnack(context, '${context.tr('not_understood')}: $text');
      unawaited(speakAloud(voice, context.tr('say_again')));
      return;
    }
    final q = context.tr(reply == OfferReply.accept ? 'accept_offer_q' : 'reject_offer_q', {'offer': _offerSpoken(pending)});
    if (!await confirmByVoice(context, q) || !mounted) return;
    if (reply == OfferReply.accept) {
      await _accept(pending);
    } else {
      _report(await _ctl.reject(pending.id));
    }
  }

  Future<void> _close() async {
    final ok = await showZConfirm(
      context,
      title: context.tr('close_neg_q'),
      message: context.tr('close_neg_body'),
      confirmLabel: context.tr('close'),
      destructive: true,
    );
    if (!ok) return;
    final err = await _ctl.close();
    _report(err);
    if (err == null && mounted) Navigator.pop(context);
  }

  void _offerSheet({double? price, double? qtyMaund}) {
    final chat = ref.read(threadProvider(widget.threadId)).valueOrNull;
    final current = chat?.thread.activeOffer;
    final asking = chat?.thread.listingPrice;
    showZSheet<void>(
      context,
      builder: (_) => _OfferSheet(
        price: price ?? current?.offeredPricePkr,
        quantity: qtyMaund ?? current?.offeredQuantityMaund,
        // Buyers see this month's mandi price next to the asking price.
        header: chat != null && asking != null && chat.roleOf(widget.myRole) == 'buyer'
            ? MarketPriceCompare(
                crop: chat.thread.cropType,
                askingPerMaund: asking,
                compact: true,
                margin: EdgeInsets.only(bottom: 14.h),
              )
            : null,
        onSend: (p, q, note) async {
          final err = await _ctl.sendOffer(price: p, quantityMaund: q, note: note);
          _report(err);
          return err == null;
        },
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final async = ref.watch(threadProvider(widget.threadId));
    ref.listen(threadProvider(widget.threadId), (prev, next) {
      final a = prev?.valueOrNull?.thread.messages.length, b = next.valueOrNull?.thread.messages.length;
      if (b != null && a != b) _toBottom();
    });
    final chat = async.valueOrNull;
    final thread = chat?.thread;
    final other = thread == null
        ? (widget.otherNameHint ?? '')
        : (chat!.roleOf(widget.myRole) == 'buyer' ? thread.farmerName : thread.buyerName);

    return Scaffold(
      backgroundColor: ZaraiColors.chuna,
      appBar: ZAppBar(
        titleWidget: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(other, maxLines: 1, overflow: TextOverflow.ellipsis, style: ZType.h3),
            Text(
              context.trValue(thread?.cropType ?? widget.cropHint ?? ''),
              maxLines: 1,
              style: ZType.caption,
            ),
          ],
        ),
        actions: [
          if (chat != null && chat.open && !widget.readOnly)
            TextButton(onPressed: chat.busy ? null : _close, child: Text(context.tr('close_neg'))),
        ],
      ),
      body: ZAsyncView<ChatState>(
        value: async,
        loading: const Center(child: ZLoader()),
        onRetry: () => ref.invalidate(threadProvider(widget.threadId)),
        data: (c) => _body(context, c),
      ),
    );
  }

  Widget _body(BuildContext context, ChatState c) {
    final role = c.roleOf(widget.myRole);
    final pending = c.pendingFor(role);
    final canAct = c.open && !c.sold && !widget.readOnly;
    final stage = c.thread.stageFor(role);
    final accepted = stage == NegotiationStage.accepted ? c.acceptedOffer : null;
    String offerLine(OfferDetail o) =>
        context.tr('offer_line', {'price': rs(o.offeredPricePkr), 'qty': qty(o.offeredQuantityMaund)});

    return Column(
      children: [
        // After an offer is accepted only the farmer can seal the deal; the
        // buyer sees that it is on its way.
        if (accepted != null && role == 'farmer')
          _Strip(
            child: ZBanner(
              tone: ZTone.good,
              icon: ZIcons.deal,
              message: '${context.tr('accepted_farmer_banner')}\n${offerLine(accepted)}',
              action: TextButton(
                onPressed: () => openConfirmDeal(context, threadId: c.thread.id, offer: accepted, buyerName: c.thread.buyerName),
                child: Text(context.tr('confirm_deal')),
              ),
            ),
          ),
        if (accepted != null && role == 'buyer')
          _Strip(
            child: ZBanner(
              tone: ZTone.good,
              icon: ZIcons.waiting,
              message: '${context.tr(accepted.proposedBy == 'buyer' ? 'accepted_buyer_banner' : 'accepted_buyer_banner_own')}\n${offerLine(accepted)}',
            ),
          ),
        if (stage == NegotiationStage.dealMade && c.thread.dealId != null)
          _Strip(
            child: ZBanner(
              tone: ZTone.good,
              icon: ZIcons.ok,
              message: context.tr(role == 'farmer' ? 'deal_made_banner_farmer' : 'deal_made_banner_buyer'),
              action: TextButton(
                onPressed: () => openDeal(context, c.thread.dealId!),
                child: Text(context.tr('view_deal')),
              ),
            ),
          ),
        if (pending != null && canAct && widget.voice)
          _Strip(
            child: _PendingOffer(
              offer: pending,
              busy: c.busy,
              onAccept: () => _accept(pending),
              onReject: () async => _report(await _ctl.reject(pending.id)),
              onListen: () => unawaited(speakAloud(ref.read(voiceServiceProvider), _offerSpoken(pending))),
            ),
          ),
        Expanded(
          child: LayoutBuilder(
            builder: (context, box) {
              final side = ZBreakpoints.sidePadding(box.maxWidth, maxWidth: 720);
              return ListView.builder(
                controller: _scroll,
                padding: EdgeInsets.fromLTRB(side, 12.h, side, 12.h),
                itemCount: c.thread.messages.length,
                itemBuilder: (_, i) {
                  final m = c.thread.messages[i];
                  return _Message(
                    msg: m,
                    myRole: role,
                    busy: c.busy,
                    // In voice mode the pending offer is answered from the strip above.
                    showActions: canAct && !widget.voice,
                    onAccept: () => _accept(m.offer!),
                    onReject: () async => _report(await _ctl.reject(m.offer!.id)),
                  );
                },
              );
            },
          ),
        ),
        if (canAct)
          _InputBar(
            controller: _text,
            busy: c.busy,
            hint: role == 'farmer'
                ? context.tr('message_to', {'name': c.thread.buyerName})
                : context.tr('type_message'),
            onSend: _sendText,
            onOffer: () => _offerSheet(),
            mic: widget.voice
                ? VoiceMicButton(
                    compact: true,
                    tooltip: context.tr('voice_offer_hint'),
                    onTranscript: (t) => _onVoice(t, pending),
                  )
                : null,
          )
        else
          _Locked(status: c.sold ? 'sold' : c.thread.status),
      ],
    );
  }
}

/// Full-width strip under the app bar, content centred like the messages.
class _Strip extends StatelessWidget {
  final Widget child;
  const _Strip({required this.child});

  @override
  Widget build(BuildContext context) => ZPage(maxWidth: 720, padding: EdgeInsets.only(top: 8.h), child: child);
}

class _PendingOffer extends StatelessWidget {
  final OfferDetail offer;
  final bool busy;
  final VoidCallback onAccept, onReject, onListen;
  const _PendingOffer({
    required this.offer,
    required this.busy,
    required this.onAccept,
    required this.onReject,
    required this.onListen,
  });

  @override
  Widget build(BuildContext context) {
    return ZPanel(
      color: const Color(0xFFFFF8E6),
      borderColor: ZaraiColors.sarson.withValues(alpha: 0.6),
      padding: EdgeInsets.all(12.w),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Expanded(child: Text(context.tr('pending_offer'), style: ZType.label)),
              IconButton(
                tooltip: context.tr('listen'),
                onPressed: onListen,
                icon: Icon(ZIcons.speaker, size: 20.sp, color: ZaraiColors.nehar),
              ),
            ],
          ),
          Row(
            children: [
              Expanded(child: PriceCell(label: context.tr('per_maund_short'), value: offer.offeredPricePkr)),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(context.tr('quantity'), style: ZType.caption),
                    Text(context.tr('qty_maunds', {'qty': qty(offer.offeredQuantityMaund)}), style: ZType.h3),
                  ],
                ),
              ),
            ],
          ),
          Gap(10.h),
          Row(
            children: [
              Expanded(child: ZButton.secondary(label: context.tr('reject'), height: 44, onPressed: busy ? null : onReject)),
              Gap(8.w),
              Expanded(child: ZButton(label: context.tr('accept'), height: 44, onPressed: busy ? null : onAccept)),
            ],
          ),
        ],
      ),
    );
  }
}

class _Message extends StatelessWidget {
  final ThreadMessage msg;
  final String myRole;
  final bool busy, showActions;
  final VoidCallback onAccept, onReject;
  const _Message({
    required this.msg,
    required this.myRole,
    required this.busy,
    required this.showActions,
    required this.onAccept,
    required this.onReject,
  });

  static const _systemTypes = {'offer_accepted', 'offer_rejected', 'deal_confirmed', 'thread_closed'};

  String _time(BuildContext context) {
    final t = DateTime.tryParse(msg.createdAt)?.toLocal();
    return t == null ? '' : MaterialLocalizations.of(context).formatTimeOfDay(TimeOfDay.fromDateTime(t));
  }

  @override
  Widget build(BuildContext context) {
    final mine = msg.senderRole == myRole;
    final system = msg.senderRole == 'system' || msg.senderRole == 'agent' || _systemTypes.contains(msg.messageType);
    if (system && msg.messageType != 'offer') {
      final text = switch (msg.messageType) {
        'offer_accepted' => context.tr('sys_offer_accepted'),
        'offer_rejected' => context.tr('sys_offer_rejected'),
        'deal_confirmed' => context.tr('sys_deal_confirmed'),
        'thread_closed' => context.tr('sys_thread_closed'),
        _ => msg.textContent ?? '—',
      };
      return Padding(
        padding: EdgeInsets.symmetric(vertical: 8.h),
        child: Center(
          child: Container(
            padding: EdgeInsets.symmetric(horizontal: 12.w, vertical: 4.h),
            decoration: BoxDecoration(color: ZaraiColors.chunaDeep, borderRadius: BorderRadius.circular(ZaraiRadius.chip)),
            child: Text(text, textAlign: TextAlign.center, style: ZType.caption.copyWith(color: ZaraiColors.ink)),
          ),
        ),
      );
    }

    final Widget bubble;
    if (msg.messageType == 'offer' && msg.offer != null) {
      final o = msg.offer!;
      final answerable = showActions && o.status == 'pending' && msg.senderRole != myRole;
      bubble = _OfferBubble(offer: o, mine: mine, busy: busy, answerable: answerable, onAccept: onAccept, onReject: onReject);
    } else {
      bubble = Container(
        padding: EdgeInsets.symmetric(horizontal: 14.w, vertical: 8.h),
        decoration: BoxDecoration(
          color: mine ? ZaraiColors.nehar : ZaraiColors.surface,
          border: mine ? null : Border.all(color: ZaraiColors.rule),
          borderRadius: BorderRadiusDirectional.only(
            topStart: const Radius.circular(14),
            topEnd: const Radius.circular(14),
            bottomStart: Radius.circular(mine ? 14 : 4),
            bottomEnd: Radius.circular(mine ? 4 : 14),
          ),
        ),
        child: Text(
          msg.textContent ?? '',
          textDirection: textDirOf(msg.textContent),
          style: ZType.bodySm.copyWith(color: mine ? Colors.white : ZaraiColors.ink),
        ),
      );
    }

    return Padding(
      padding: EdgeInsets.symmetric(vertical: 4.h),
      child: Column(
        crossAxisAlignment: mine ? CrossAxisAlignment.end : CrossAxisAlignment.start,
        children: [
          if (msg.byAgent) const _AgentBadge(),
          ConstrainedBox(
            // Bubbles take at most ~80% of the row.
            constraints: BoxConstraints(maxWidth: MediaQuery.sizeOf(context).width * 0.8),
            child: bubble,
          ),
          Padding(
            padding: EdgeInsets.symmetric(horizontal: 4.w, vertical: 2.h),
            child: Text(_time(context), style: ZType.caption.copyWith(fontSize: 10.sp)),
          ),
        ],
      ),
    );
  }
}

/// Small robot tag on messages ZaraiAgent wrote for the farmer.
class _AgentBadge extends StatelessWidget {
  const _AgentBadge();

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.only(bottom: 3.h, left: 4.w, right: 4.w),
      child: Container(
        padding: EdgeInsets.symmetric(horizontal: 8.w, vertical: 2.h),
        decoration: BoxDecoration(color: ZaraiColors.neharSoft, borderRadius: BorderRadius.circular(ZaraiRadius.chip)),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(ZIcons.bot, size: 12.sp, color: ZaraiColors.neharDeep),
            Gap(4.w),
            Text(context.tr('by_agent'), style: ZType.caption.copyWith(fontSize: 10.sp, color: ZaraiColors.neharDeep)),
          ],
        ),
      ),
    );
  }
}

class _OfferBubble extends StatelessWidget {
  final OfferDetail offer;
  final bool mine, busy, answerable;
  final VoidCallback onAccept, onReject;
  const _OfferBubble({
    required this.offer,
    required this.mine,
    required this.busy,
    required this.answerable,
    required this.onAccept,
    required this.onReject,
  });

  @override
  Widget build(BuildContext context) {
    final total = offer.offeredPricePkr * offer.offeredQuantityMaund;
    return ZPanel(
      color: mine ? ZaraiColors.selectedTint : ZaraiColors.surface,
      borderColor: mine ? ZaraiColors.neharSoft : ZaraiColors.rule,
      padding: EdgeInsets.all(12.w),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        mainAxisSize: MainAxisSize.min,
        children: [
          Row(
            children: [
              Icon(ZIcons.price, size: 16.sp, color: ZaraiColors.nehar),
              Gap(6.w),
              Expanded(child: Text(context.tr(mine ? 'your_offer' : 'counter_offer'), style: ZType.label)),
              OfferStatusPill(status: offer.status),
            ],
          ),
          Gap(6.h),
          Text(
            '${context.tr('rs')} ${rs(offer.offeredPricePkr)}',
            textDirection: TextDirection.ltr,
            textAlign: TextAlign.start,
            style: ZType.figure(26, color: ZaraiColors.nehar),
          ),
          Text(context.tr('per_maund_short'), style: ZType.caption),
          Gap(4.h),
          Text(
            '${context.tr('qty_maunds', {'qty': qty(offer.offeredQuantityMaund)})}${listSep(context)}'
            '${context.tr('total_rs', {'total': rs(total)})}',
            style: ZType.bodySm,
          ),
          if (answerable) ...[
            Gap(10.h),
            Row(
              children: [
                Expanded(child: ZButton.secondary(label: context.tr('reject'), height: 40, onPressed: busy ? null : onReject)),
                Gap(8.w),
                Expanded(child: ZButton(label: context.tr('accept'), height: 40, onPressed: busy ? null : onAccept)),
              ],
            ),
          ],
        ],
      ),
    );
  }
}

class _InputBar extends StatelessWidget {
  final TextEditingController controller;
  final bool busy;
  final String hint;
  final VoidCallback onSend, onOffer;
  final Widget? mic;
  const _InputBar({
    required this.controller,
    required this.busy,
    required this.hint,
    required this.onSend,
    required this.onOffer,
    this.mic,
  });

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: const BoxDecoration(
        color: ZaraiColors.surface,
        border: Border(top: BorderSide(color: ZaraiColors.rule)),
      ),
      child: SafeArea(
        top: false,
        child: ZPage(
          maxWidth: 720,
          padding: EdgeInsets.symmetric(vertical: 8.h),
          child: Row(
            children: [
              IconButton.filledTonal(
                tooltip: context.tr('make_offer_short'),
                onPressed: busy ? null : onOffer,
                icon: Icon(ZIcons.sell, size: 20.sp),
              ),
              if (mic != null) ...[Gap(4.w), mic!],
              Gap(6.w),
              Expanded(
                child: TextField(
                  controller: controller,
                  minLines: 1,
                  maxLines: 4,
                  textInputAction: TextInputAction.send,
                  onSubmitted: (_) => onSend(),
                  style: ZType.bodySm,
                  decoration: InputDecoration(
                    hintText: hint,
                    hintStyle: ZType.bodySm.copyWith(color: AppColors.textHint),
                    isDense: true,
                    contentPadding: EdgeInsets.symmetric(horizontal: 14.w, vertical: 10.h),
                    border: OutlineInputBorder(borderRadius: BorderRadius.circular(22), borderSide: const BorderSide(color: ZaraiColors.rule)),
                    enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(22), borderSide: const BorderSide(color: ZaraiColors.rule)),
                    focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(22), borderSide: const BorderSide(color: ZaraiColors.nehar, width: 1.5)),
                  ),
                ),
              ),
              Gap(6.w),
              IconButton.filled(
                tooltip: context.tr('send'),
                onPressed: busy ? null : onSend,
                style: IconButton.styleFrom(backgroundColor: ZaraiColors.nehar),
                icon: busy
                    ? ZDots(color: Colors.white, size: 4.w)
                    : Icon(ZIcons.send, size: 20.sp, color: Colors.white),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _Locked extends StatelessWidget {
  final String status;
  const _Locked({required this.status});

  @override
  Widget build(BuildContext context) {
    final (key, icon) = switch (status) {
      'sold' => ('chat_sold', ZIcons.lock),
      'deal_made' => ('chat_deal', ZIcons.ok),
      _ => ('chat_closed', ZIcons.lock),
    };
    return DecoratedBox(
      decoration: const BoxDecoration(color: ZaraiColors.chunaDeep, border: Border(top: BorderSide(color: ZaraiColors.rule))),
      child: SafeArea(
        top: false,
        child: Padding(
          padding: EdgeInsets.symmetric(vertical: 14.h, horizontal: 16.w),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(icon, size: 18.sp, color: ZaraiColors.matti),
              Gap(8.w),
              Flexible(child: Text(context.tr(key), style: ZType.label.copyWith(color: ZaraiColors.matti))),
            ],
          ),
        ),
      ),
    );
  }
}

/// Price + quantity + note for a new offer.
class _OfferSheet extends StatefulWidget {
  final double? price, quantity;
  final Future<bool> Function(double price, double qty, String note) onSend;
  final Widget? header; // shown above the fields
  const _OfferSheet({this.price, this.quantity, required this.onSend, this.header});

  @override
  State<_OfferSheet> createState() => _OfferSheetState();
}

class _OfferSheetState extends State<_OfferSheet> {
  String _fmt(double? v) => v == null ? '' : (v == v.roundToDouble() ? v.toInt().toString() : v.toStringAsFixed(1));
  late final _price = TextEditingController(text: _fmt(widget.price));
  late final _qty = TextEditingController(text: _fmt(widget.quantity));
  final _note = TextEditingController();
  String? _priceErr, _qtyErr;
  bool _sending = false;

  @override
  void dispose() {
    _price.dispose();
    _qty.dispose();
    _note.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    final p = double.tryParse(_price.text.trim());
    final q = double.tryParse(_qty.text.trim());
    setState(() {
      _priceErr = p == null || p <= 0 ? context.tr('err_valid_price') : null;
      _qtyErr = q == null || q <= 0 ? context.tr('err_valid_qty') : null;
    });
    if (_priceErr != null || _qtyErr != null) return;
    setState(() => _sending = true);
    final ok = await widget.onSend(p!, q!, _note.text.trim());
    if (!mounted) return;
    if (ok) {
      Navigator.pop(context);
    } else {
      setState(() => _sending = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final number = [FilteringTextInputFormatter.allow(RegExp(r'^\d{0,7}(\.\d{0,2})?'))];
    return ZPage(
      padding: EdgeInsets.only(bottom: 20.h),
      child: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(context.tr('make_offer'), style: ZType.h2),
            Gap(14.h),
            ?widget.header,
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
                    errorText: _priceErr,
                    autofocus: true,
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
                    errorText: _qtyErr,
                  ),
                ),
              ],
            ),
            Gap(14.h),
            ZField(label: context.tr('note_optional'), controller: _note, maxLines: 2),
            Gap(16.h),
            ZButton(label: context.tr('send_offer'), loading: _sending, onPressed: _submit),
          ],
        ),
      ),
    );
  }
}
