import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';

import 'package:zarailink_app/core/l10n/app_strings.dart';
import 'package:zarailink_app/shared/widgets/widgets.dart';

import '../models/deal_models.dart';
import '../models/negotiation_models.dart';
import '../providers/thread_provider.dart';
import '../widgets/market_widgets.dart';

/// Buyer seals an accepted offer: pickup place, payment, phone, date.
/// Calls POST /negotiations/{thread_id}/confirm-deal, then shows the deal.
class ConfirmDealScreen extends ConsumerStatefulWidget {
  final String threadId;
  final OfferDetail offer;
  const ConfirmDealScreen({super.key, required this.threadId, required this.offer});

  @override
  ConsumerState<ConfirmDealScreen> createState() => _ConfirmDealScreenState();
}

class _ConfirmDealScreenState extends ConsumerState<ConfirmDealScreen> {
  final _form = GlobalKey<FormState>();
  final _address = TextEditingController();
  final _phone = TextEditingController();
  final _notes = TextEditingController();

  static const _payments = {
    'cash': ('Cash', ZIcons.money),
    'bank_transfer': ('Bank Transfer', ZIcons.price),
    'jazzcash': ('JazzCash', ZIcons.phone),
    'easypaisa': ('Easypaisa', ZIcons.phone),
  };

  @override
  void dispose() {
    _address.dispose();
    _phone.dispose();
    _notes.dispose();
    super.dispose();
  }

  String? _apiDate(DateTime? d) =>
      d == null ? null : '${d.year}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';

  Future<void> _submit() async {
    if (!_form.currentState!.validate()) return;
    final choices = ref.read(dealFormProvider(widget.threadId));
    await ref.read(confirmDealProvider(widget.threadId).notifier).confirm(
          pickupAddress: _address.text.trim(),
          paymentMethod: choices.payment,
          phone: _phone.text.trim(),
          pickupDate: _apiDate(choices.pickup),
          instructions: _notes.text.trim(),
        );
  }

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(confirmDealProvider(widget.threadId));
    ref.listen(confirmDealProvider(widget.threadId), (_, next) {
      if (next.hasError && !next.isLoading) {
        showZSnack(context, '${next.error}'.replaceFirst('Exception: ', ''), tone: ZTone.bad);
      }
    });
    final deal = state.valueOrNull;
    if (deal != null) return _Done(deal: deal);

    final o = widget.offer;
    final busy = state.isLoading;
    final choices = ref.watch(dealFormProvider(widget.threadId));
    final form = ref.read(dealFormProvider(widget.threadId).notifier);
    return ZScaffold(
      title: context.tr('confirm_your_deal'),
      body: Form(
        key: _form,
        child: ZScrollBody(
          children: [
            ZPanel(
              padding: EdgeInsets.all(16.w),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text(context.tr('offer_summary'), style: ZType.caption),
                  Row(
                    children: [
                      Expanded(child: PriceCell(label: context.tr('price'), value: o.offeredPricePkr)),
                      Expanded(
                        child: PriceCell(
                          label: context.tr('total'),
                          value: o.offeredPricePkr * o.offeredQuantityMaund,
                          highlight: true,
                        ),
                      ),
                    ],
                  ),
                  Gap(6.h),
                  Text(context.tr('qty_maunds', {'qty': qty(o.offeredQuantityMaund)}), style: ZType.bodySm),
                ],
              ),
            ),
            Gap(20.h),
            ZField(
              label: context.tr('pickup_address'),
              controller: _address,
              hint: context.tr('pickup_hint'),
              icon: ZIcons.location,
              maxLines: 2,
              validator: (v) => v == null || v.trim().isEmpty ? context.tr('pickup_required') : null,
            ),
            Gap(18.h),
            Text(context.tr('payment_method'), style: ZType.label),
            Gap(8.h),
            ZChoiceChips<String>(
              options: _payments.keys.toList(),
              selected: choices.payment,
              labelOf: (k) => context.trValue(_payments[k]!.$1),
              onSelected: form.setPayment,
            ),
            Gap(18.h),
            ZField(
              label: context.tr('your_phone'),
              controller: _phone,
              hint: '+923001234567',
              icon: ZIcons.phone,
              keyboardType: TextInputType.phone,
              textDirection: TextDirection.ltr,
              validator: (v) => v == null || v.trim().isEmpty ? context.tr('phone_required') : null,
            ),
            Gap(18.h),
            ZField(
              key: ValueKey(choices.pickup),
              label: context.tr('pickup_date'),
              initialValue: choices.pickup == null ? '' : MaterialLocalizations.of(context).formatMediumDate(choices.pickup!),
              hint: context.tr('select_date'),
              icon: ZIcons.calendar,
              readOnly: true,
              onTap: () async {
                final now = DateTime.now();
                final d = await showDatePicker(
                  context: context,
                  initialDate: choices.pickup ?? now.add(const Duration(days: 3)),
                  firstDate: now,
                  lastDate: now.add(const Duration(days: 90)),
                );
                if (d != null) form.setPickup(d);
              },
            ),
            Gap(18.h),
            ZField(
              label: context.tr('special_instructions'),
              controller: _notes,
              hint: context.tr('instructions_hint'),
              maxLines: 3,
            ),
          ],
        ),
      ),
      bottomBar: ZBottomBar(children: [ZButton(label: context.tr('confirm_deal'), loading: busy, onPressed: _submit)]),
    );
  }
}

/// Shown once the deal is sealed. "Done" leaves both this screen and the chat.
class _Done extends StatelessWidget {
  final DealConfirmation deal;
  const _Done({required this.deal});

  @override
  Widget build(BuildContext context) {
    return ZScaffold(
      showBack: false,
      title: '',
      body: ZScrollBody(
        children: [
          Gap(24.h),
          Icon(ZIcons.ok, size: 60.sp, color: ZaraiColors.healthy),
          Gap(12.h),
          Text(context.tr('deal_confirmed_title').replaceAll('🎉', '').trim(), textAlign: TextAlign.center, style: ZType.h1),
          Gap(6.h),
          Text(
            context.tr('deal_confirmed_body', {
              'crop': context.trValue(deal.cropType),
              'price': rs(deal.agreedPricePkr),
              'qty': qty(deal.agreedQuantityMaund),
            }),
            textAlign: TextAlign.center,
            style: ZType.body.copyWith(color: ZaraiColors.matti),
          ),
        ],
      ),
      bottomBar: ZBottomBar(
        children: [
          ZButton(
            label: context.tr('done'),
            onPressed: () {
              final nav = Navigator.of(context);
              nav.pop(); // this screen
              if (nav.canPop()) nav.pop(); // the chat
            },
          ),
        ],
      ),
    );
  }
}
