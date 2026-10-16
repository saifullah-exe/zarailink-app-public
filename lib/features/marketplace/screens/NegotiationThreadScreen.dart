import 'package:zarailink_app/core/l10n/app_strings.dart';
import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import '../../../core/services/storage_service.dart';
import '../../../core/theme/app_theme.dart';
import '../models/negotiation_models.dart';
import '../services/listing_services.dart';
import 'ConfirmDealScreen.dart';


class NegotiationThreadScreen extends StatefulWidget {
  final String threadId;
  const NegotiationThreadScreen({Key? key, required this.threadId})
      : super(key: key);

  @override
  State<NegotiationThreadScreen> createState() =>
      _NegotiationThreadScreenState();
}

class _NegotiationThreadScreenState extends State<NegotiationThreadScreen> {
  static const Color _green = AppColors.pineGreen;
  static const Color _bg = AppColors.floralWhite;
  static const Color _border = AppColors.slate200;
  static const Color _textDark = AppColors.almostBlack;
  static const Color _textGrey = AppColors.slate500;

  final TextEditingController _msgCtrl = TextEditingController();
  final ScrollController _scrollCtrl = ScrollController();

  ThreadDetail? _thread;
  bool _loading = true;
  bool _sending = false;
  String? _error;
  String _myRole = 'buyer';
  Timer? _pollTimer;

  @override
  void initState() {
    super.initState();
    _init();
  }

  Future<void> _init() async {
    final roles = await StorageService.instance.getUserRoles();
    _myRole = roles.contains('farmer') && !roles.contains('buyer')
        ? 'farmer'
        : 'buyer';
    await _load();
    _pollTimer = Timer.periodic(
        const Duration(seconds: 10), (_) => _loadSilent());
  }

  @override
  void dispose() {
    _pollTimer?.cancel();
    _msgCtrl.dispose();
    _scrollCtrl.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    setState(() { _loading = true; _error = null; });
    try {
      final t = await ListingService.getThread(widget.threadId);
      setState(() { _thread = t; _loading = false; });
      _scrollToBottom();
    } catch (e) {
      setState(() { _error = e.toString(); _loading = false; });
    }
  }

  Future<void> _loadSilent() async {
    try {
      final t = await ListingService.getThread(widget.threadId);
      if (mounted) { setState(() => _thread = t); _scrollToBottom(); }
    } catch (_) {}
  }

  void _scrollToBottom() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (_scrollCtrl.hasClients) {
        _scrollCtrl.animateTo(_scrollCtrl.position.maxScrollExtent,
            duration: const Duration(milliseconds: 300), curve: Curves.easeOut);
      }
    });
  }

  bool get _isActive =>
      _thread?.status == 'open' || _thread?.status == 'active';

  // ── Send text ──────────────────────────────────────────────
  Future<void> _sendText() async {
    final text = _msgCtrl.text.trim();
    if (text.isEmpty || _sending) return;
    setState(() => _sending = true);
    try {
      await ListingService.sendTextMessage(
          threadId: widget.threadId, text: text);
      _msgCtrl.clear();
      await _loadSilent();
    } catch (e) {
      _showSnack(e.toString(), isError: true);
    } finally {
      if (mounted) setState(() => _sending = false);
    }
  }

  // ── Accept offer ───────────────────────────────────────────
  Future<void> _acceptOffer(String offerId) async {
    setState(() => _sending = true);
    try {
      await ListingService.acceptOffer(offerId);
      await _loadSilent();
    } catch (e) {
      _showSnack(e.toString(), isError: true);
    } finally {
      if (mounted) setState(() => _sending = false);
    }
  }

  // ── Reject offer ───────────────────────────────────────────
  Future<void> _rejectOffer(String offerId) async {
    setState(() => _sending = true);
    try {
      await ListingService.rejectOffer(offerId);
      await _loadSilent();
    } catch (e) {
      _showSnack(e.toString(), isError: true);
    } finally {
      if (mounted) setState(() => _sending = false);
    }
  }

  // ── Close thread ───────────────────────────────────────────
  Future<void> _closeThread() async {
    final ok = await showDialog<bool>(context: context,
        builder: (_) => AlertDialog(
          title: Text(context.tr('close_neg_q')),
          content: Text(
              context.tr('close_chat_body')),
          actions: [
            TextButton(onPressed: () => Navigator.pop(context, false),
                child: Text(context.tr('cancel'))),
            TextButton(onPressed: () => Navigator.pop(context, true),
                child: Text(context.tr('close'),
                    style: TextStyle(color: Colors.red))),
          ],
        ));
    if (ok != true) return;
    setState(() => _sending = true);
    try {
      await ListingService.closeThread(widget.threadId);
      await _loadSilent();
    } catch (e) {
      _showSnack(e.toString(), isError: true);
    } finally {
      if (mounted) setState(() => _sending = false);
    }
  }

  // ── Make offer bottom sheet ────────────────────────────────
  void _showMakeOfferSheet() {
    final priceCtrl = TextEditingController();
    final qtyCtrl = TextEditingController();
    final noteCtrl = TextEditingController();
    String? priceErr, qtyErr;

    showModalBottomSheet(context: context, isScrollControlled: true,
        backgroundColor: AppColors.matWhite,
        shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.vertical(top: Radius.circular(20.r))),
        builder: (ctx) => StatefulBuilder(builder: (ctx, setModal) {
          Future<void> submit() async {
            final price = double.tryParse(priceCtrl.text);
            final qty = double.tryParse(qtyCtrl.text);
            if (price == null || price <= 0) {
              setModal(() => priceErr = context.tr('err_valid_price'));
              return;
            }
            if (qty == null || qty <= 0) {
              setModal(() => qtyErr = context.tr('err_valid_qty'));
              return;
            }
            Navigator.pop(ctx);
            setState(() => _sending = true);
            try {
              await ListingService.sendOffer(threadId: widget.threadId,
                  offeredPricePkr: price, offeredQuantityMaund: qty,
                  messageToOtherParty: noteCtrl.text.trim());
              await _loadSilent();
            } catch (e) {
              _showSnack(e.toString(), isError: true);
            } finally {
              if (mounted) setState(() => _sending = false);
            }
          }

          return Padding(
            padding: EdgeInsets.only(left: 20.w, right: 20.w, top: 20.h,
                bottom: MediaQuery.of(ctx).viewInsets.bottom + 24.h),
            child: Column(mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start, children: [
              Center(child: Container(width: 40.w, height: 4.h,
                  decoration: BoxDecoration(color: AppColors.matGrey300,
                      borderRadius: BorderRadius.circular(4.r)))),
              SizedBox(height: 16.h),
              Text(context.tr('make_offer'), style: TextStyle(fontSize: 18.sp,
                  fontWeight: FontWeight.w800, color: _textDark)),
              SizedBox(height: 16.h),
              Text(context.tr('price_per_maund_rs'), style: TextStyle(
                  fontSize: 13.sp, fontWeight: FontWeight.w600,
                  color: AppColors.slate700)),
              SizedBox(height: 6.h),
              TextField(controller: priceCtrl, keyboardType:
              TextInputType.number,
                  decoration: InputDecoration(hintText: 'e.g. 2800',
                      errorText: priceErr,
                      prefixIcon: Padding(padding: EdgeInsets.only(
                          left: 14.w, right: 8.w),
                          child: Text(context.tr('rs'), style: TextStyle(fontSize: 14.sp,
                              color: _textDark,
                              fontWeight: FontWeight.w600))),
                      prefixIconConstraints: const BoxConstraints(
                          minWidth: 0, minHeight: 0))),
              SizedBox(height: 12.h),
              Text(context.tr('qty_maunds_label'), style: TextStyle(fontSize: 13.sp,
                  fontWeight: FontWeight.w600, color: AppColors.slate700)),
              SizedBox(height: 6.h),
              TextField(controller: qtyCtrl, keyboardType:
              TextInputType.number,
                  decoration: InputDecoration(
                      hintText: 'e.g. 20', errorText: qtyErr)),
              SizedBox(height: 12.h),
              Text(context.tr('note_optional'), style: TextStyle(fontSize: 13.sp,
                  color: _textGrey)),
              SizedBox(height: 6.h),
              TextField(controller: noteCtrl, maxLines: 2,
                  decoration: InputDecoration(
                      hintText: context.tr('note_other_hint'))),
              SizedBox(height: 20.h),
              SizedBox(width: double.infinity, height: 50.h,
                  child: ElevatedButton(onPressed: submit,
                      style: ElevatedButton.styleFrom(
                          backgroundColor: AppColors.forestGreen, elevation: 0,
                          shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(12.r))),
                      child: Text(context.tr('send_offer'), style: TextStyle(
                          fontSize: 15.sp, fontWeight: FontWeight.w700,
                          color: AppColors.matWhite)))),
            ]),
          );
        }));
  }

  void _showSnack(String msg, {bool isError = false}) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(
      content: Text(msg),
      backgroundColor: isError ? AppColors.red800 : AppColors.forestGreen,
      behavior: SnackBarBehavior.floating,
    ));
  }

  String _fmtTime(String iso) {
    if (iso.isEmpty) return '';
    try {
      final dt = DateTime.parse(iso).toLocal();
      return '${dt.hour.toString().padLeft(2, '0')}:'
          '${dt.minute.toString().padLeft(2, '0')}';
    } catch (_) { return ''; }
  }

  // ────────────────────────────────────────────────────────────
  @override
  Widget build(BuildContext context) {
    if (_loading) return const Scaffold(
        body: Center(child: CircularProgressIndicator(
            color: AppColors.forestGreen)));
    if (_error != null) return Scaffold(body: Center(
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          Text(_error!), TextButton(onPressed: _load, child: Text(context.tr('retry'))),
        ])));

    final thread = _thread!;
    final otherName = _myRole == 'buyer'
        ? thread.farmerName : thread.buyerName;
    final acceptedOffer = _myRole == 'buyer' && thread.status == 'active'
        ? _findAcceptedOffer(thread) : null;

    return Scaffold(
      backgroundColor: _bg,
      appBar: _buildAppBar(thread, otherName),
      body: Column(children: [
        // Accepted offer banner (buyer only)
        if (acceptedOffer != null)
          _AcceptedOfferBanner(offer: acceptedOffer,
              onConfirm: () => Navigator.push(context,
                  MaterialPageRoute(builder: (_) =>
                      ConfirmDealScreen(
                          threadId: thread.id, offer: acceptedOffer)))),

        // Messages
        Expanded(child: ListView.builder(
          controller: _scrollCtrl,
          padding: EdgeInsets.symmetric(horizontal: 16.w, vertical: 12.h),
          itemCount: thread.messages.length,
          itemBuilder: (_, i) => _buildMessage(thread.messages[i]),
        )),

        // Input bar (active threads only)
        if (_isActive) _buildInputBar(),
        if (!_isActive) _lockedBar(thread.status),
      ]),
    );
  }

  OfferDetail? _findAcceptedOffer(ThreadDetail thread) {
    for (final msg in thread.messages.reversed) {
      if (msg.messageType == 'offer' && msg.offer?.status == 'accepted') {
        return msg.offer;
      }
    }
    if (thread.activeOffer?.status == 'accepted') return thread.activeOffer;
    return null;
  }

  PreferredSizeWidget _buildAppBar(ThreadDetail thread, String otherName) {
    return AppBar(
      backgroundColor: AppColors.matWhite,
      elevation: 0,
      shadowColor: _border,
      leading: IconButton(icon: Icon(Icons.arrow_back, color: _textDark),
          onPressed: () => Navigator.pop(context)),
      title: Column(crossAxisAlignment: CrossAxisAlignment.center, children: [
        Text(otherName, style: TextStyle(fontSize: 16.sp,
            fontWeight: FontWeight.w700, color: _textDark)),
        Text(thread.cropType,
            style: TextStyle(fontSize: 11.sp, color: _textGrey)),
      ]),
      centerTitle: true,
      actions: [
        if (_isActive)
          PopupMenuButton<String>(
            icon: Icon(Icons.more_vert, color: _textDark, size: 22.sp),
            onSelected: (v) { if (v == 'close') _closeThread(); },
            itemBuilder: (_) => [PopupMenuItem(value: 'close',
                child: Text(context.tr('close_neg'),
                    style: TextStyle(color: Colors.red)))],
          ),
      ],
    );
  }

  Widget _buildMessage(ThreadMessage msg) {
    final isMe = msg.senderRole == _myRole;
    final isSystem = msg.senderRole == 'system' ||
        msg.senderRole == 'agent';

    // System / event messages
    if (isSystem || msg.messageType == 'offer_accepted' ||
        msg.messageType == 'offer_rejected' ||
        msg.messageType == 'deal_confirmed' ||
        msg.messageType == 'thread_closed') {
      return _SystemMsg(msg: msg);
    }

    // Offer card
    if (msg.messageType == 'offer' && msg.offer != null) {
      return _OfferCard(offer: msg.offer!, isMe: isMe,
          myRole: _myRole,
          senderRole: msg.senderRole,
          isBusy: _sending,
          onAccept: () => _acceptOffer(msg.offer!.id),
          onReject: () => _rejectOffer(msg.offer!.id));
    }

    // Text bubble
    return Align(
      alignment: isMe ? Alignment.centerRight : Alignment.centerLeft,
      child: Container(
        margin: EdgeInsets.only(bottom: 10.h,
            left: isMe ? 60.w : 0, right: isMe ? 0 : 60.w),
        child: Column(
            crossAxisAlignment: isMe
                ? CrossAxisAlignment.end : CrossAxisAlignment.start,
            children: [
              Container(
                padding: EdgeInsets.symmetric(
                    horizontal: 14.w, vertical: 10.h),
                decoration: BoxDecoration(
                  color: isMe ? _green : AppColors.matWhite,
                  borderRadius: BorderRadius.only(
                    topLeft: Radius.circular(16.r),
                    topRight: Radius.circular(16.r),
                    bottomLeft: Radius.circular(isMe ? 16.r : 4.r),
                    bottomRight: Radius.circular(isMe ? 4.r : 16.r),
                  ),
                  border: isMe ? null : Border.all(color: _border),
                ),
                child: Text(msg.textContent ?? '',
                    style: TextStyle(fontSize: 13.sp, height: 1.4,
                        color: isMe ? AppColors.matWhite : _textDark)),
              ),
              SizedBox(height: 3.h),
              Text(_fmtTime(msg.createdAt),
                  style: TextStyle(fontSize: 10.sp, color: _textGrey)),
            ]),
      ),
    );
  }

  Widget _buildInputBar() {
    return Container(
      padding: EdgeInsets.symmetric(horizontal: 12.w, vertical: 10.h),
      decoration: BoxDecoration(color: AppColors.matWhite,
          border: Border(top: BorderSide(color: _border))),
      child: SafeArea(child: Row(children: [
        IconButton(icon: Icon(Icons.local_offer_outlined,
            color: _textGrey, size: 22.sp),
            onPressed: _showMakeOfferSheet,
            tooltip: context.tr('make_offer_short'), padding: EdgeInsets.zero,
            constraints: const BoxConstraints()),
        SizedBox(width: 10.w),
        Expanded(child: TextField(controller: _msgCtrl,
            style: TextStyle(fontSize: 14.sp, color: _textDark),
            decoration: InputDecoration(hintText: context.tr('type_message'),
                hintStyle: TextStyle(fontSize: 13.sp, color: _textGrey),
                border: InputBorder.none, isDense: true,
                contentPadding: EdgeInsets.zero),
            onSubmitted: (_) => _sendText(),
            textInputAction: TextInputAction.send)),
        SizedBox(width: 10.w),
        GestureDetector(onTap: _sending ? null : _sendText,
            child: _sending
                ? SizedBox(width: 22.sp, height: 22.sp,
                child: CircularProgressIndicator(
                    strokeWidth: 2, color: _green))
                : Icon(Icons.send_rounded, color: _green, size: 24.sp)),
      ])),
    );
  }

  Widget _lockedBar(String status) {
    String label;
    IconData icon;
    if (status == 'deal_made') {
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
}

// ── Accepted offer banner ──────────────────────────────────────
class _AcceptedOfferBanner extends StatelessWidget {
  final OfferDetail offer;
  final VoidCallback onConfirm;
  const _AcceptedOfferBanner({required this.offer, required this.onConfirm});

  @override
  Widget build(BuildContext context) {
    final total = offer.offeredPricePkr * offer.offeredQuantityMaund;
    return Container(
      width: double.infinity,
      padding: EdgeInsets.symmetric(horizontal: 16.w, vertical: 12.h),
      decoration: BoxDecoration(color: AppColors.green50,
          border: Border(bottom: BorderSide(color: AppColors.lightMint))),
      child: Row(children: [
        Expanded(child: Column(
            crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(context.tr('offer_accepted_confirm'),
              style: TextStyle(fontSize: 13.sp, fontWeight: FontWeight.w700,
                  color: AppColors.forestGreen)),
          SizedBox(height: 2.h),
          Text(context.tr('offer_line', {
                'price': offer.offeredPricePkr.toStringAsFixed(0),
                'qty': offer.offeredQuantityMaund.toStringAsFixed(0),
                'total': total.toStringAsFixed(0),
              }),
              style: TextStyle(fontSize: 12.sp, color: AppColors.seaGreen)),
        ])),
        ElevatedButton(onPressed: onConfirm,
            style: ElevatedButton.styleFrom(
                backgroundColor: AppColors.forestGreen, elevation: 0,
                padding: EdgeInsets.symmetric(horizontal: 12.w, vertical: 8.h),
                shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(8.r))),
            child: Text(context.tr('confirm_deal_arrow'),
                style: TextStyle(fontSize: 12.sp, fontWeight: FontWeight.w700,
                    color: AppColors.matWhite))),
      ]),
    );
  }
}

// ── Offer card ────────────────────────────────────────────────
class _OfferCard extends StatelessWidget {
  final OfferDetail offer;
  final bool isMe;
  final String myRole, senderRole;
  final bool isBusy;
  final VoidCallback onAccept, onReject;
  const _OfferCard({required this.offer, required this.isMe,
    required this.myRole, required this.senderRole, required this.isBusy,
    required this.onAccept, required this.onReject});

  Color get _borderColor {
    switch (offer.status) {
      case 'accepted': return AppColors.forestGreen;
      case 'rejected': return AppColors.red800;
      case 'superseded': return AppColors.slate400;
      default: return AppColors.orange800;
    }
  }

  String get _statusBadge {
    switch (offer.status) {
      case 'accepted': return 'st_offer_accepted';
      case 'rejected': return 'st_offer_rejected';
      case 'superseded': return 'st_superseded';
      default: return '';
    }
  }

  bool get _canRespond =>
      offer.status == 'pending' && senderRole != myRole;

  @override
  Widget build(BuildContext context) {
    final total = offer.offeredPricePkr * offer.offeredQuantityMaund;
    return Align(
      alignment: isMe ? Alignment.centerRight : Alignment.centerLeft,
      child: Container(
        margin: EdgeInsets.only(bottom: 10.h,
            left: isMe ? 40.w : 0, right: isMe ? 0 : 40.w),
        padding: EdgeInsets.all(12.w),
        decoration: BoxDecoration(color: AppColors.matWhite,
            borderRadius: BorderRadius.circular(14.r),
            border: Border.all(color: _borderColor, width: 1.5)),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min, children: [
          Row(children: [
            Icon(Icons.local_offer_rounded, size: 13.sp, color: _borderColor),
            SizedBox(width: 5.w),
            Text(isMe ? context.tr('your_offer') : context.tr('counter_offer'),
                style: TextStyle(fontSize: 12.sp, fontWeight: FontWeight.w700,
                    color: _borderColor)),
            if (_statusBadge.isNotEmpty) ...[
              const Spacer(),
              Text(context.tr(_statusBadge), style: TextStyle(fontSize: 11.sp,
                  color: _borderColor, fontWeight: FontWeight.w600)),
            ],
          ]),
          SizedBox(height: 6.h),
          Text(context.tr('price_per_maund_short', {'price': offer.offeredPricePkr.toStringAsFixed(0)}),
              style: TextStyle(fontSize: 16.sp, fontWeight: FontWeight.w800,
                  color: AppColors.almostBlack)),
          Text(context.tr('qty_label_maund', {'qty': offer.offeredQuantityMaund.toStringAsFixed(0)}),
              style: TextStyle(fontSize: 12.sp, color: AppColors.matGrey600)),
          Text(context.tr('total_rs', {'total': total.toStringAsFixed(0)}),
              style: TextStyle(fontSize: 12.sp, fontWeight: FontWeight.w600,
                  color: AppColors.seaGreen)),
          if (_canRespond) ...[
            SizedBox(height: 10.h),
            Row(children: [
              Expanded(child: OutlinedButton(onPressed: isBusy ? null : onReject,
                  style: OutlinedButton.styleFrom(
                      side: const BorderSide(color: AppColors.red800),
                      padding: EdgeInsets.symmetric(vertical: 6.h),
                      shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(8.r))),
                  child: Text(context.tr('reject'), style: TextStyle(fontSize: 13.sp,
                      color: AppColors.red800, fontWeight: FontWeight.w600)))),
              SizedBox(width: 10.w),
              Expanded(child: ElevatedButton(onPressed: isBusy ? null : onAccept,
                  style: ElevatedButton.styleFrom(
                      backgroundColor: AppColors.forestGreen, elevation: 0,
                      padding: EdgeInsets.symmetric(vertical: 6.h),
                      shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(8.r))),
                  child: Text(context.tr('accept'), style: TextStyle(fontSize: 13.sp,
                      color: AppColors.matWhite, fontWeight: FontWeight.w600)))),
            ]),
          ],
        ]),
      ),
    );
  }
}

// ── System message ─────────────────────────────────────────────
class _SystemMsg extends StatelessWidget {
  final ThreadMessage msg;
  const _SystemMsg({required this.msg});

  String _text(BuildContext context) {
    switch (msg.messageType) {
      case 'offer_accepted': return context.tr('sys_offer_accepted');
      case 'offer_rejected': return context.tr('sys_offer_rejected');
      case 'deal_confirmed': return context.tr('sys_deal_confirmed');
      case 'thread_closed': return context.tr('sys_thread_closed');
      default: return msg.textContent ?? '—';
    }
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.symmetric(vertical: 6.h),
      child: Center(child: Container(
        padding: EdgeInsets.symmetric(horizontal: 14.w, vertical: 6.h),
        decoration: BoxDecoration(color: AppColors.mintCream,
            borderRadius: BorderRadius.circular(12.r),
            border: Border.all(color: AppColors.lightMint)),
        child: Text(_text(context),
            style: TextStyle(fontSize: 12.sp, color: AppColors.pineGreen,
                fontStyle: FontStyle.italic),
            textAlign: TextAlign.center),
      )),
    );
  }
}
