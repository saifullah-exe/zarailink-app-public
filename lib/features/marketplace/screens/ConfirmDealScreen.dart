import 'package:zarailink_app/core/l10n/app_strings.dart';
import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import '../../../core/theme/app_theme.dart';
import '../models/negotiation_models.dart';
import '../models/deal_models.dart';
import '../services/listing_services.dart';

// ============================================================
// ConfirmDealScreen — Buyer fills in logistics to seal the deal
// Calls POST /negotiations/{thread_id}/confirm-deal
// ============================================================

class ConfirmDealScreen extends StatefulWidget {
  final String threadId;
  final OfferDetail offer;
  const ConfirmDealScreen({Key? key, required this.threadId,
    required this.offer}) : super(key: key);

  @override
  State<ConfirmDealScreen> createState() => _ConfirmDealScreenState();
}

class _ConfirmDealScreenState extends State<ConfirmDealScreen> {
  static const Color _green = AppColors.pineGreen;
  static const Color _bg = AppColors.floralWhite;
  static const Color _border = AppColors.slate200;
  static const Color _textDark = AppColors.almostBlack;
  static const Color _textGrey = AppColors.slate500;

  final _formKey = GlobalKey<FormState>();
  final _addressCtrl = TextEditingController();
  final _phoneCtrl = TextEditingController();
  final _instrCtrl = TextEditingController();

  String _paymentMethod = 'cash';
  String? _pickupDate;
  bool _loading = false;

  static const _paymentOptions = [
    {'value': 'cash', 'label': 'Cash', 'icon': Icons.money_rounded},
    {'value': 'bank_transfer', 'label': 'Bank Transfer',
      'icon': Icons.account_balance_rounded},
    {'value': 'jazzcash', 'label': 'JazzCash',
      'icon': Icons.phone_android_rounded},
    {'value': 'easypaisa', 'label': 'Easypaisa',
      'icon': Icons.mobile_friendly_rounded},
  ];

  @override
  void dispose() {
    _addressCtrl.dispose();
    _phoneCtrl.dispose();
    _instrCtrl.dispose();
    super.dispose();
  }

  Future<void> _pickDate() async {
    final d = await showDatePicker(context: context,
        initialDate: DateTime.now().add(const Duration(days: 3)),
        firstDate: DateTime.now(),
        lastDate: DateTime.now().add(const Duration(days: 90)));
    if (d != null) {
      setState(() =>
      _pickupDate = '${d.year}-${d.month.toString().padLeft(2, '0')}'
          '-${d.day.toString().padLeft(2, '0')}');
    }
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() => _loading = true);
    final nav = Navigator.of(context);
    final messenger = ScaffoldMessenger.of(context);
    try {
      final deal = await ListingService.confirmDeal(
        threadId: widget.threadId,
        pickupAddress: _addressCtrl.text.trim(),
        paymentMethod: _paymentMethod,
        buyerPhoneForCoordination: _phoneCtrl.text.trim(),
        preferredPickupDate: _pickupDate,
        specialInstructions: _instrCtrl.text.trim(),
      );
      if (mounted) {
        nav.pop(); // pop ConfirmDealScreen
        nav.pop(); // pop ThreadScreen
        _showSuccess(deal);
      }
    } catch (e) {
      final msg = e.toString().replaceFirst('Exception: ', '');
      messenger.showSnackBar(SnackBar(
        content: Text(msg), backgroundColor: AppColors.red800,
        behavior: SnackBarBehavior.floating));
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  void _showSuccess(DealConfirmation deal) {
    showDialog(context: context, barrierDismissible: false,
        builder: (_) => AlertDialog(
          title: Text(context.tr('deal_confirmed_title')),
          content: Text(context.tr('deal_confirmed_body', {
            'crop': context.trValue(deal.cropType),
            'price': deal.agreedPricePkr.toStringAsFixed(0),
            'qty': deal.agreedQuantityMaund.toStringAsFixed(0),
          })),
          actions: [TextButton(onPressed: () => Navigator.pop(context),
              child: const Text('OK'))],
        ));
  }

  @override
  Widget build(BuildContext context) {
    final offer = widget.offer;
    final total = offer.offeredPricePkr * offer.offeredQuantityMaund;

    return Scaffold(
      backgroundColor: _bg,
      appBar: AppBar(backgroundColor: AppColors.matWhite, elevation: 0,
          title: Text(context.tr('confirm_your_deal'), style: TextStyle(
              fontSize: 17.sp, fontWeight: FontWeight.w700,
              color: _textDark))),
      body: Form(
        key: _formKey,
        child: SingleChildScrollView(
          padding: EdgeInsets.all(16.w),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start,
              children: [
            // ── Offer summary card ──
            Container(padding: EdgeInsets.all(16.w),
                decoration: BoxDecoration(color: AppColors.green50,
                    borderRadius: BorderRadius.circular(14.r),
                    border: Border.all(color: AppColors.lightMint)),
                child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                  Text(context.tr('offer_summary'), style: TextStyle(fontSize: 13.sp,
                      fontWeight: FontWeight.w700,
                      color: AppColors.forestGreen)),
                  SizedBox(height: 8.h),
                  _offerRow(context.tr('price'),
                      context.tr('price_per_maund_short', {'price': offer.offeredPricePkr.toStringAsFixed(0)})),
                  _offerRow(context.tr('quantity'),
                      context.tr('qty_maund', {'qty': offer.offeredQuantityMaund.toStringAsFixed(0)})),
                  Divider(color: AppColors.lightMint, height: 16.h),
                  _offerRow(context.tr('total'), context.tr('total_rs', {'total': total.toStringAsFixed(0)}),
                      bold: true),
                ])),
            SizedBox(height: 20.h),

            // ── Pickup address ──
            _label(context.tr('pickup_address')),
            TextFormField(controller: _addressCtrl,
                maxLines: 2,
                decoration: InputDecoration(
                    hintText: context.tr('pickup_hint')),
                validator: (v) => v == null || v.trim().isEmpty
                    ? context.tr('pickup_required') : null),
            SizedBox(height: 16.h),

            // ── Payment method ──
            _label(context.tr('payment_method')),
            ...(_paymentOptions.map((opt) => RadioListTile<String>(
              value: opt['value'] as String,
              groupValue: _paymentMethod,
              onChanged: (v) => setState(() => _paymentMethod = v!),
              title: Row(children: [
                Icon(opt['icon'] as IconData, size: 18.sp,
                    color: _green),
                SizedBox(width: 8.w),
                Text(context.trValue(opt['label'] as String),
                    style: TextStyle(fontSize: 14.sp, color: _textDark)),
              ]),
              activeColor: _green,
              contentPadding: EdgeInsets.zero,
              dense: true,
            ))),
            SizedBox(height: 8.h),

            // ── Phone ──
            _label(context.tr('your_phone')),
            TextFormField(controller: _phoneCtrl,
                keyboardType: TextInputType.phone,
                decoration: const InputDecoration(hintText: '+923001234567'),
                validator: (v) => v == null || v.trim().isEmpty
                    ? context.tr('phone_required') : null),
            SizedBox(height: 16.h),

            // ── Pickup date ──
            _label(context.tr('pickup_date')),
            GestureDetector(onTap: _pickDate,
                child: Container(height: 50.h,
                    padding: EdgeInsets.symmetric(horizontal: 14.w),
                    decoration: BoxDecoration(color: AppColors.matWhite,
                        borderRadius: BorderRadius.circular(8.r),
                        border: Border.all(color: _border)),
                    child: Row(children: [
                      Icon(Icons.calendar_today_outlined, size: 18.sp,
                          color: _textGrey),
                      SizedBox(width: 10.w),
                      Text(_pickupDate ?? context.tr('select_date'),
                          style: TextStyle(fontSize: 14.sp,
                              color: _pickupDate != null
                                  ? _textDark : _textGrey)),
                    ]))),
            SizedBox(height: 16.h),

            // ── Special instructions ──
            _label(context.tr('special_instructions')),
            TextFormField(controller: _instrCtrl, maxLines: 3, maxLength: 1000,
                decoration: InputDecoration(
                    hintText: context.tr('instructions_hint'))),
            SizedBox(height: 24.h),

            // ── Submit ──
            SizedBox(width: double.infinity, height: 52.h,
                child: ElevatedButton(onPressed: _loading ? null : _submit,
                    style: ElevatedButton.styleFrom(
                        backgroundColor: _green, elevation: 0,
                        shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(14.r))),
                    child: _loading
                        ? const CircularProgressIndicator(
                        color: AppColors.matWhite)
                        : Text(context.tr('confirm_deal'), style: TextStyle(
                        fontSize: 16.sp, fontWeight: FontWeight.w700,
                        color: AppColors.matWhite)))),
            SizedBox(height: 20.h),
          ]),
        ),
      ),
    );
  }

  Widget _label(String text) => Padding(
    padding: EdgeInsets.only(bottom: 8.h),
    child: Text(text, style: TextStyle(fontSize: 13.sp,
        fontWeight: FontWeight.w600, color: AppColors.slate700)),
  );

  Widget _offerRow(String label, String value, {bool bold = false}) =>
      Padding(padding: EdgeInsets.only(bottom: 4.h),
          child: Row(mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
            Text(label, style: TextStyle(fontSize: 13.sp,
                color: AppColors.seaGreen)),
            Text(value, style: TextStyle(fontSize: 13.sp,
                fontWeight: bold ? FontWeight.w800 : FontWeight.w600,
                color: AppColors.forestGreen)),
          ]));
}
