import 'dart:async';

import 'package:zarailink_app/core/l10n/app_strings.dart';
import 'package:zarailink_app/core/voice/voice_service.dart';
import 'package:zarailink_app/core/voice/voice_confirm.dart';
import 'package:zarailink_app/core/voice/voice_mic_button.dart';
import 'package:zarailink_app/core/voice/mandate_parser.dart';
import 'package:zarailink_app/core/voice/intent_router.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import '../../../core/theme/app_theme.dart';
import '../models/negotiation_models.dart';
import '../providers/marketplace_providers.dart';
import '../services/listing_services.dart';


class FarmerChatScreen extends ConsumerStatefulWidget {
  final String threadId;
  final String buyerName;
  final String cropType;
  final bool readOnly;

  const FarmerChatScreen({
    Key? key,
    required this.threadId,
    required this.buyerName,
    required this.cropType,
    this.readOnly = false,
  }) : super(key: key);

  @override
  ConsumerState<FarmerChatScreen> createState() => _FarmerChatScreenState();
}

class _FarmerChatScreenState extends ConsumerState<FarmerChatScreen> {
  static const Color _green    = AppColors.pineGreen;
  static const Color _textDark = AppColors.almostBlack;
  static const Color _textGrey = AppColors.slate500;
  static const Color _border   = AppColors.slate200;
  static const Color _bg       = AppColors.floralWhite;

  final TextEditingController _msgCtrl     = TextEditingController();
  final ScrollController       _scrollCtrl = ScrollController();

  bool _isSending = false;

  @override
  void initState() {
    super.initState();
    // Scroll to bottom after load
    WidgetsBinding.instance.addPostFrameCallback((_) => _scrollToBottom());
  }

  @override
  void dispose() {
    _msgCtrl.dispose();
    _scrollCtrl.dispose();
    super.dispose();
  }

  void _refresh() {
    ref.invalidate(threadDetailProvider(widget.threadId));
    WidgetsBinding.instance.addPostFrameCallback((_) => _scrollToBottom());
  }

  void _scrollToBottom() {
    if (_scrollCtrl.hasClients) {
      _scrollCtrl.animateTo(
        _scrollCtrl.position.maxScrollExtent,
        duration: const Duration(milliseconds: 300),
        curve: Curves.easeOut,
      );
    }
  }

  // ── Send plain text ──────────────────────────────────────────
  Future<void> _sendText() async {
    final text = _msgCtrl.text.trim();
    if (text.isEmpty || _isSending) return;
    setState(() => _isSending = true);
    try {
      await ListingService.sendTextMessage(
          threadId: widget.threadId, text: text);
      _msgCtrl.clear();
      _refresh();
    } catch (e) {
      _showError(e.toString());
    } finally {
      if (mounted) setState(() => _isSending = false);
    }
  }

  // ── Accept pending offer ─────────────────────────────────────
  Future<void> _acceptOffer(String offerId) async {
    setState(() => _isSending = true);
    try {
      await ListingService.acceptOffer(offerId);
      _refresh();
    } catch (e) {
      _showError(e.toString());
    } finally {
      if (mounted) setState(() => _isSending = false);
    }
  }

  // ── Voice (SDS Module 12 FE-6) ───────────────────────────────
  String _offerSpoken(OfferDetail o) => context.tr('offer_spoken', {
        'price': o.offeredPricePkr.toStringAsFixed(0),
        'qty': o.offeredQuantityMaund.toStringAsFixed(0),
      });

  /// A spoken price/quantity opens the counter-offer sheet pre-filled; "accept" /
  /// "reject" act on the buyer's pending offer after an on-screen confirmation.
  Future<void> _onVoice(String text, OfferDetail? offer) async {
    final voice = ref.read(voiceServiceProvider);
    final d = parseMandate(text);
    final price = d.counterPrice ?? d.preferredPrice ?? d.reservationPrice;
    if (price != null || d.quantityKg != null) {
      _showCounterOfferSheet(offer,
          price: price == null ? null : d.perMaund(price),
          qty: d.quantityKg == null ? null : d.quantityKg! / 40);
      return;
    }
    final pending = offer != null && offer.status == 'pending' && offer.proposedBy == 'buyer';
    final reply = offerReply(text);
    if (!pending || reply == null) {
      _showError('${context.tr('not_understood')}: $text');
      unawaited(speakAloud(voice, context.tr('say_again')));
      return;
    }
    final question =
        context.tr(reply == OfferReply.accept ? 'accept_offer_q' : 'reject_offer_q',
            {'offer': _offerSpoken(offer)});
    if (!await confirmByVoice(context, question) || !mounted) return;
    reply == OfferReply.accept ? await _acceptOffer(offer.id) : await _rejectOffer(offer.id);
  }

  // ── Reject pending offer ─────────────────────────────────────
  Future<void> _rejectOffer(String offerId) async {
    setState(() => _isSending = true);
    try {
      await ListingService.rejectOffer(offerId);
      _refresh();
    } catch (e) {
      _showError(e.toString());
    } finally {
      if (mounted) setState(() => _isSending = false);
    }
  }

  // ── Show counter-offer bottom sheet ─────────────────────────
  void _showCounterOfferSheet(OfferDetail? currentOffer, {double? price, double? qty}) {
    String fmt(double v) => v == v.roundToDouble() ? v.toInt().toString() : v.toStringAsFixed(1);
    // spoken values (voice counter-offer) win over the buyer's current offer
    final priceCtrl = TextEditingController(
      text: price != null ? fmt(price) : currentOffer?.offeredPricePkr.toStringAsFixed(0) ?? '',
    );
    final qtyCtrl = TextEditingController(
      text: qty != null ? fmt(qty) : currentOffer?.offeredQuantityMaund.toStringAsFixed(0) ?? '',
    );
    final noteCtrl = TextEditingController();

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: AppColors.matWhite,
      shape: RoundedRectangleBorder(
        borderRadius:
            BorderRadius.vertical(top: Radius.circular(20.r)),
      ),
      builder: (ctx) {
        return Padding(
          padding: EdgeInsets.only(
            left: 20.w,
            right: 20.w,
            top: 20.h,
            bottom: MediaQuery.of(ctx).viewInsets.bottom + 24.h,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Center(
                child: Container(
                  width: 40.w,
                  height: 4.h,
                  decoration: BoxDecoration(
                    color: AppColors.matGrey300,
                    borderRadius: BorderRadius.circular(4.r),
                  ),
                ),
              ),
              SizedBox(height: 16.h),
              Text(
                context.tr('send_counter'),
                style: TextStyle(
                  fontSize: 17.sp,
                  fontWeight: FontWeight.w800,
                  color: _textDark,
                ),
              ),
              SizedBox(height: 16.h),
              _SheetField(
                label: context.tr('your_price'),
                controller: priceCtrl,
                hint: context.tr('price_hint'),
                isNumber: true,
              ),
              SizedBox(height: 12.h),
              _SheetField(
                label: context.tr('qty_maunds_label'),
                controller: qtyCtrl,
                hint: context.tr('qty_hint'),
                isNumber: true,
              ),
              SizedBox(height: 12.h),
              _SheetField(
                label: context.tr('message_optional'),
                controller: noteCtrl,
                hint: context.tr('note_hint'),
                maxLines: 2,
              ),
              SizedBox(height: 20.h),
              SizedBox(
                width: double.infinity,
                height: 50.h,
                child: ElevatedButton(
                  onPressed: () async {
                    final price = double.tryParse(priceCtrl.text);
                    final qty   = double.tryParse(qtyCtrl.text);
                    if (price == null || qty == null) {
                      ScaffoldMessenger.of(ctx).showSnackBar(
                        SnackBar(
                            content: Text(
                                context.tr('enter_valid_offer'))),
                      );
                      return;
                    }
                    Navigator.pop(ctx);
                    setState(() => _isSending = true);
                    try {
                      await ListingService.sendOffer(
                        threadId: widget.threadId,
                        offeredPricePkr: price,
                        offeredQuantityMaund: qty,
                        messageToOtherParty: noteCtrl.text.trim(),
                      );
                      _refresh();
                    } catch (e) {
                      _showError(e.toString());
                    } finally {
                      if (mounted) setState(() => _isSending = false);
                    }
                  },
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppColors.forestGreen,
                    elevation: 0,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12.r),
                    ),
                  ),
                  child: Text(
                    context.tr('send_offer'),
                    style: TextStyle(
                      fontSize: 15.sp,
                      fontWeight: FontWeight.w700,
                      color: AppColors.matWhite,
                    ),
                  ),
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  // ── Close thread ─────────────────────────────────────────────
  Future<void> _closeThread() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (_) => AlertDialog(
        title: Text(context.tr('close_neg_q')),
        content: Text(
            context.tr('close_neg_body')),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(context, false),
              child: Text(context.tr('cancel'))),
          TextButton(
              onPressed: () => Navigator.pop(context, true),
              child: Text(context.tr('close'),
                  style: TextStyle(color: Colors.red))),
        ],
      ),
    );
    if (confirmed != true) return;
    setState(() => _isSending = true);
    try {
      await ListingService.closeThread(widget.threadId);
      if (mounted) Navigator.pop(context);
    } catch (e) {
      _showError(e.toString());
    } finally {
      if (mounted) setState(() => _isSending = false);
    }
  }

  void _showError(String msg) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(
      content: Text(msg),
      backgroundColor: AppColors.red800,
      behavior: SnackBarBehavior.floating,
    ));
  }

  // ────────────────────────────────────────────────────────────
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: _bg,
      appBar: _buildAppBar(),
      body: ref.watch(threadDetailProvider(widget.threadId)).when(
        data: (thread) {
          return Column(
            children: [
              // ── Active offer banner (pending, proposed by buyer) ──
              if (thread.activeOffer != null &&
                  thread.activeOffer!.status == 'pending' &&
                  thread.activeOffer!.proposedBy == 'buyer' &&
                  !widget.readOnly && thread.listingStatus != 'sold')
                _ActiveOfferBanner(
                  offer: thread.activeOffer!,
                  onAccept: () => _acceptOffer(thread.activeOffer!.id),
                  onReject: () => _rejectOffer(thread.activeOffer!.id),
                  onSpeak: () => speakAloud(
                      ref.read(voiceServiceProvider), _offerSpoken(thread.activeOffer!)),
                  isBusy: _isSending,
                ),

              // ── Messages list ─────────────────────────────────────
              Expanded(
                child: ListView.builder(
                  controller: _scrollCtrl,
                  padding: EdgeInsets.symmetric(
                      horizontal: 16.w, vertical: 12.h),
                  itemCount: thread.messages.length + 1,
                  itemBuilder: (_, i) {
                    if (i == 0) return _dateBadge(context.tr('today'));
                    final msg = thread.messages[i - 1];
                    return _buildMessage(msg);
                  },
                ),
              ),

              // ── Input bar (hidden in readOnly) ────────────────────
              if (!widget.readOnly && thread.listingStatus != 'sold')
                _buildInputBar(thread.activeOffer),
              if (widget.readOnly || thread.listingStatus == 'sold')
                _lockedBar(thread),
            ],
          );
        },
        loading: () => const Center(
            child: CircularProgressIndicator(
                color: AppColors.forestGreen)),
        error: (err, stack) => Center(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(Icons.error_outline,
                  size: 44.sp, color: AppColors.matGrey400),
              SizedBox(height: 10.h),
              Text(err.toString(),
                  textAlign: TextAlign.center,
                  style: TextStyle(
                      fontSize: 13.sp,
                      color: AppColors.matGrey600)),
              TextButton(
                  onPressed: _refresh,
                  child: Text(context.tr('retry'))),
            ],
          ),
        ),
      ),
    );
  }

  // ── AppBar ───────────────────────────────────────────────────
  PreferredSizeWidget _buildAppBar() {
    return AppBar(
      backgroundColor: AppColors.matWhite,
      elevation: 0,
      scrolledUnderElevation: 1,
      shadowColor: _border,
      leading: IconButton(
        icon: Icon(Icons.arrow_back, color: _textDark, size: 22.sp),
        onPressed: () => Navigator.pop(context),
      ),
      title: Column(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          Text(
            widget.buyerName,
            style: TextStyle(
                fontSize: 16.sp,
                fontWeight: FontWeight.w700,
                color: _textDark),
          ),
          Text(
            widget.cropType,
            style: TextStyle(fontSize: 11.sp, color: _textGrey),
          ),
        ],
      ),
      centerTitle: true,
      actions: [
        if (!widget.readOnly)
          PopupMenuButton<String>(
            icon: Icon(Icons.more_vert, color: _textDark, size: 22.sp),
            onSelected: (val) {
              if (val == 'close') _closeThread();
            },
            itemBuilder: (_) => [
              PopupMenuItem(
                value: 'close',
                child: Text(context.tr('close_neg'),
                    style: TextStyle(color: Colors.red)),
              ),
            ],
          ),
      ],
    );
  }

  // ── Date badge ───────────────────────────────────────────────
  Widget _dateBadge(String label) => Padding(
        padding: EdgeInsets.symmetric(vertical: 12.h),
        child: Center(
          child: Container(
            padding:
                EdgeInsets.symmetric(horizontal: 14.w, vertical: 5.h),
            decoration: BoxDecoration(
              color: AppColors.slate200,
              borderRadius: BorderRadius.circular(20.r),
            ),
            child: Text(label,
                style: TextStyle(
                    fontSize: 11.sp,
                    color: _textGrey,
                    fontWeight: FontWeight.w500)),
          ),
        ),
      );

  // ── Message bubble ───────────────────────────────────────────
  Widget _buildMessage(ThreadMessage msg) {
    // Farmer is always the sender on the right
    final bool isFarmer = msg.senderRole == 'farmer';
    final bool isSystem = msg.senderRole == 'system' || msg.senderRole == 'agent';

    if (isSystem) {
      return Padding(
        padding: EdgeInsets.symmetric(vertical: 6.h),
        child: Center(
          child: Container(
            padding:
                EdgeInsets.symmetric(horizontal: 14.w, vertical: 6.h),
            decoration: BoxDecoration(
              color: AppColors.mintCream,
              borderRadius: BorderRadius.circular(12.r),
              border: Border.all(color: AppColors.lightMint),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(Icons.smart_toy_outlined,
                    size: 13.sp, color: AppColors.pineGreen),
                SizedBox(width: 6.w),
                Flexible(
                  child: Text(
                    msg.textContent ?? '—',
                    style: TextStyle(
                        fontSize: 12.sp, color: AppColors.pineGreen),
                    textAlign: TextAlign.center,
                  ),
                ),
              ],
            ),
          ),
        ),
      );
    }

    // Offer message
    if (msg.messageType == 'offer' && msg.offer != null) {
      return _OfferBubble(
          offer: msg.offer!, isFarmer: isFarmer);
    }

    // Text message
    return Align(
      alignment:
          isFarmer ? Alignment.centerRight : Alignment.centerLeft,
      child: Container(
        margin: EdgeInsets.only(
          bottom: 10.h,
          left: isFarmer ? 60.w : 0,
          right: isFarmer ? 0 : 60.w,
        ),
        child: Column(
          crossAxisAlignment: isFarmer
              ? CrossAxisAlignment.end
              : CrossAxisAlignment.start,
          children: [
            Container(
              padding: EdgeInsets.symmetric(
                  horizontal: 14.w, vertical: 10.h),
              decoration: BoxDecoration(
                color: isFarmer ? _green : AppColors.matWhite,
                borderRadius: BorderRadius.only(
                  topLeft: Radius.circular(16.r),
                  topRight: Radius.circular(16.r),
                  bottomLeft:
                      Radius.circular(isFarmer ? 16.r : 4.r),
                  bottomRight:
                      Radius.circular(isFarmer ? 4.r : 16.r),
                ),
                border: isFarmer
                    ? null
                    : Border.all(color: _border),
                boxShadow: [
                  BoxShadow(
                    color: AppColors.matBlack.withOpacity(0.04),
                    blurRadius: 6,
                    offset: const Offset(0, 1),
                  ),
                ],
              ),
              child: Text(
                msg.textContent ?? '',
                style: TextStyle(
                  fontSize: 13.sp,
                  color:
                      isFarmer ? AppColors.matWhite : _textDark,
                  height: 1.4,
                ),
              ),
            ),
            SizedBox(height: 3.h),
            Text(
              _formatTime(msg.createdAt),
              style: TextStyle(fontSize: 10.sp, color: _textGrey),
            ),
          ],
        ),
      ),
    );
  }

  // ── Input bar ────────────────────────────────────────────────
  Widget _buildInputBar(OfferDetail? activeOffer) {
    return Container(
      padding: EdgeInsets.symmetric(horizontal: 12.w, vertical: 10.h),
      decoration: BoxDecoration(
        color: AppColors.matWhite,
        border: Border(top: BorderSide(color: _border)),
      ),
      child: SafeArea(
        child: Row(
          children: [
            // Voice: counter-offer / accept / reject (SDS Module 12 FE-6)
            VoiceMicButton(
              compact: true,
              tooltip: context.tr('voice_offer_hint'),
              onTranscript: (t) => _onVoice(t, activeOffer),
            ),
            SizedBox(width: 10.w),
            // Counter-offer button
            IconButton(
              onPressed: () => _showCounterOfferSheet(activeOffer),
              icon: Icon(Icons.local_offer_outlined,
                  color: _textGrey, size: 22.sp),
              tooltip: context.tr('send_offer'),
              padding: EdgeInsets.zero,
              constraints: const BoxConstraints(),
            ),
            SizedBox(width: 10.w),
            // Text input
            Expanded(
              child: TextField(
                controller: _msgCtrl,
                style: TextStyle(fontSize: 14.sp, color: _textDark),
                decoration: InputDecoration(
                  hintText: context.tr('message_to', {'name': widget.buyerName}),
                  hintStyle:
                      TextStyle(fontSize: 13.sp, color: _textGrey),
                  border: InputBorder.none,
                  isDense: true,
                  contentPadding: EdgeInsets.zero,
                ),
                onSubmitted: (_) => _sendText(),
                textInputAction: TextInputAction.send,
              ),
            ),
            SizedBox(width: 10.w),
            // Send button
            GestureDetector(
              onTap: _isSending ? null : _sendText,
              child: _isSending
                  ? SizedBox(
                      width: 22.sp,
                      height: 22.sp,
                      child: CircularProgressIndicator(
                          strokeWidth: 2,
                          color: _green),
                    )
                  : Icon(Icons.send_rounded, color: _green, size: 24.sp),
            ),
          ],
        ),
      ),
    );
  }

  Widget _lockedBar(ThreadDetail thread) {
    String label;
    IconData icon;
    if (thread.listingStatus == 'sold') {
      label = context.tr('chat_sold'); icon = Icons.lock_outline;
    } else if (thread.status == 'deal_made') {
      label = context.tr('chat_deal'); icon = Icons.check_circle_outline;
    } else {
      label = context.tr('chat_closed'); icon = Icons.lock_outline;
    }
    return Container(
      padding: EdgeInsets.symmetric(horizontal: 16.w, vertical: 14.h),
      decoration: BoxDecoration(color: AppColors.slate50,
          border: Border(top: BorderSide(color: _border))),
      child: SafeArea(child: Row(
          mainAxisAlignment: MainAxisAlignment.center, children: [
        Icon(icon, size: 16.sp, color: _textGrey),
        SizedBox(width: 8.w),
        Text(label, style: TextStyle(fontSize: 13.sp, color: _textGrey)),
      ])),
    );
  }

  String _formatTime(String iso) {
    if (iso.isEmpty) return '';
    try {
      final dt = DateTime.parse(iso).toLocal();
      final h  = dt.hour.toString().padLeft(2, '0');
      final m  = dt.minute.toString().padLeft(2, '0');
      return '$h:$m';
    } catch (_) {
      return '';
    }
  }
}

// ============================================================
// Active Offer Banner (appears above messages)
// ============================================================

class _ActiveOfferBanner extends StatelessWidget {
  final OfferDetail offer;
  final VoidCallback onAccept;
  final VoidCallback onReject;
  final VoidCallback onSpeak;
  final bool isBusy;

  const _ActiveOfferBanner({
    required this.offer,
    required this.onAccept,
    required this.onReject,
    required this.onSpeak,
    required this.isBusy,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: EdgeInsets.symmetric(horizontal: 16.w, vertical: 12.h),
      decoration: BoxDecoration(
        color: AppColors.green50,
        border: Border(
            bottom: BorderSide(color: AppColors.lightMint, width: 1)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(Icons.local_offer_rounded,
                  size: 14.sp, color: AppColors.forestGreen),
              SizedBox(width: 6.w),
              Text(
                context.tr('pending_offer'),
                style: TextStyle(
                  fontSize: 13.sp,
                  fontWeight: FontWeight.w700,
                  color: AppColors.forestGreen,
                ),
              ),
              const Spacer(),
              IconButton(
                onPressed: onSpeak,
                icon: Icon(Icons.volume_up_rounded, size: 20.sp, color: AppColors.forestGreen),
                tooltip: context.tr('listen'),
                padding: EdgeInsets.zero,
                constraints: const BoxConstraints(),
              ),
            ],
          ),
          SizedBox(height: 6.h),
          Text(
            '${context.tr('price_per_maund', {'price': offer.offeredPricePkr.toStringAsFixed(0)})}  •  '
            '${context.tr('qty_maunds', {'qty': offer.offeredQuantityMaund.toStringAsFixed(0)})}',
            style: TextStyle(
                fontSize: 14.sp,
                fontWeight: FontWeight.w700,
                color: AppColors.almostBlack),
          ),
          SizedBox(height: 10.h),
          Row(
            children: [
              Expanded(
                child: OutlinedButton(
                  onPressed: isBusy ? null : onReject,
                  style: OutlinedButton.styleFrom(
                    side: const BorderSide(color: AppColors.red800),
                    shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(8.r)),
                    padding: EdgeInsets.symmetric(vertical: 8.h),
                  ),
                  child: Text(context.tr('reject'),
                      style: TextStyle(
                          fontSize: 13.sp,
                          fontWeight: FontWeight.w600,
                          color: AppColors.red800)),
                ),
              ),
              SizedBox(width: 12.w),
              Expanded(
                child: ElevatedButton(
                  onPressed: isBusy ? null : onAccept,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppColors.forestGreen,
                    elevation: 0,
                    shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(8.r)),
                    padding: EdgeInsets.symmetric(vertical: 8.h),
                  ),
                  child: Text(context.tr('accept'),
                      style: TextStyle(
                          fontSize: 13.sp,
                          fontWeight: FontWeight.w600,
                          color: AppColors.matWhite)),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

// ============================================================
// Offer Bubble (inside message list)
// ============================================================

class _OfferBubble extends StatelessWidget {
  final OfferDetail offer;
  final bool isFarmer;

  const _OfferBubble({required this.offer, required this.isFarmer});

  Color get _borderColor {
    switch (offer.status) {
      case 'accepted':
        return AppColors.forestGreen;
      case 'rejected':
        return AppColors.red800;
      default:
        return AppColors.orange800;
    }
  }

  String get _statusLabel {
    switch (offer.status) {
      case 'accepted':
        return 'st_offer_accepted';
      case 'rejected':
        return 'st_offer_rejected';
      default:
        return 'st_offer_pending';
    }
  }

  @override
  Widget build(BuildContext context) {
    return Align(
      alignment:
          isFarmer ? Alignment.centerRight : Alignment.centerLeft,
      child: Container(
        margin: EdgeInsets.only(
          bottom: 10.h,
          left: isFarmer ? 40.w : 0,
          right: isFarmer ? 0 : 40.w,
        ),
        padding: EdgeInsets.all(12.w),
        decoration: BoxDecoration(
          color: AppColors.matWhite,
          borderRadius: BorderRadius.circular(14.r),
          border: Border.all(color: _borderColor, width: 1.5),
          boxShadow: [
            BoxShadow(
              color: AppColors.matBlack.withOpacity(0.04),
              blurRadius: 6,
              offset: const Offset(0, 2),
            ),
          ],
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(Icons.local_offer_rounded,
                    size: 13.sp, color: _borderColor),
                SizedBox(width: 5.w),
                Text(
                  isFarmer ? context.tr('your_offer') : context.tr('buyers_offer'),
                  style: TextStyle(
                    fontSize: 12.sp,
                    fontWeight: FontWeight.w600,
                    color: _borderColor,
                  ),
                ),
              ],
            ),
            SizedBox(height: 6.h),
            Text(
              context.tr('price_per_maund', {'price': offer.offeredPricePkr.toStringAsFixed(0)}),
              style: TextStyle(
                fontSize: 15.sp,
                fontWeight: FontWeight.w800,
                color: AppColors.almostBlack,
              ),
            ),
            Text(
              context.tr('qty_maunds', {'qty': offer.offeredQuantityMaund.toStringAsFixed(0)}),
              style: TextStyle(
                  fontSize: 12.sp, color: AppColors.matGrey600),
            ),
            SizedBox(height: 6.h),
            Text(
              context.tr(_statusLabel),
              style: TextStyle(
                fontSize: 11.sp,
                fontWeight: FontWeight.w600,
                color: _borderColor,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// ============================================================
// Sheet field helper
// ============================================================

class _SheetField extends StatelessWidget {
  final String label;
  final TextEditingController controller;
  final String hint;
  final bool isNumber;
  final int maxLines;

  const _SheetField({
    required this.label,
    required this.controller,
    required this.hint,
    this.isNumber = false,
    this.maxLines = 1,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label,
            style: TextStyle(
                fontSize: 13.sp,
                fontWeight: FontWeight.w600,
                color: AppColors.almostBlack)),
        SizedBox(height: 6.h),
        Container(
          decoration: BoxDecoration(
            color: AppColors.ivory,
            borderRadius: BorderRadius.circular(10.r),
            border: Border.all(color: AppColors.slate200),
          ),
          child: TextField(
            controller: controller,
            maxLines: maxLines,
            keyboardType: isNumber
                ? const TextInputType.numberWithOptions(decimal: true)
                : TextInputType.text,
            inputFormatters: isNumber
                ? [FilteringTextInputFormatter.allow(RegExp(r'[\d.]'))]
                : null,
            style: TextStyle(
                fontSize: 14.sp, color: AppColors.almostBlack),
            decoration: InputDecoration(
              hintText: hint,
              hintStyle: TextStyle(
                  fontSize: 13.sp, color: AppColors.matGrey400),
              border: InputBorder.none,
              contentPadding: EdgeInsets.symmetric(
                  horizontal: 12.w, vertical: 10.h),
            ),
          ),
        ),
      ],
    );
  }
}
