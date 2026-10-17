import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';

import 'package:zarailink_app/core/l10n/app_strings.dart';
import 'package:zarailink_app/core/services/storage_service.dart';
import 'package:zarailink_app/shared/widgets/widgets.dart';

import '../models/deal_models.dart';
import '../models/negotiation_models.dart';
import '../providers/thread_provider.dart';
import '../widgets/market_widgets.dart';
import 'DealScreen.dart';

/// Farmer seals an accepted offer: where to pick up, how the buyer pays (and
/// into which account), the farmer's phone, and a date. Calls
/// POST /negotiations/{thread_id}/confirm-deal (farmer only), which shares
/// these details with the buyer.
class ConfirmDealScreen extends ConsumerStatefulWidget {
  final String threadId;
  final OfferDetail offer;
  final String? buyerName;
  const ConfirmDealScreen({super.key, required this.threadId, required this.offer, this.buyerName});

  @override
  ConsumerState<ConfirmDealScreen> createState() => _ConfirmDealScreenState();
}

class _ConfirmDealScreenState extends ConsumerState<ConfirmDealScreen> {
  final _form = GlobalKey<FormState>();
  final _address = TextEditingController();
  final _phone = TextEditingController();
  final _account = TextEditingController();
  final _notes = TextEditingController();

  @override
  void initState() {
    super.initState();
    // The number the farmer signed up with is the usual one to call.
    StorageService.instance.getPhoneNumber().then((p) {
      if (mounted && p != null && _phone.text.isEmpty) _phone.text = p.startsWith('92') ? '+$p' : p;
    });
  }

  @override
  void dispose() {
    for (final c in [_address, _phone, _account, _notes]) {
      c.dispose();
    }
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
          paymentAccount: choices.payment == 'cash' ? null : _account.text.trim(),
          instructions: _notes.text.trim(),
        );
  }

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(confirmDealProvider(widget.threadId));
    ref.listen(confirmDealProvider(widget.threadId), (_, next) {
      if (!next.hasError || next.isLoading) return;
      // This phone is not the seller here (e.g. a buyer account): nothing to
      // fill in, the farmer confirms and the deal then appears.
      if ('${next.error}'.toLowerCase().contains('only the farmer')) {
        showZAlert(
          context,
          tone: ZTone.info,
          title: context.tr('err_t_not_allowed'),
          message: context.tr('only_farmer_confirms'),
        ).then((_) {
          if (context.mounted) Navigator.pop(context);
        });
        return;
      }
      showZErrorDialog(context, next.error!, onRetry: _submit);
    });
    final deal = state.valueOrNull;
    if (deal != null) return _Done(deal: deal);

    final o = widget.offer;
    final busy = state.isLoading;
    final choices = ref.watch(dealFormProvider(widget.threadId));
    final form = ref.read(dealFormProvider(widget.threadId).notifier);
    final cash = choices.payment == 'cash';
    return ZScaffold(
      title: context.tr('confirm_your_deal'),
      body: Form(
        key: _form,
        child: ZScrollBody(
          children: [
            ZBanner(tone: ZTone.good, icon: ZIcons.deal, message: context.tr('confirm_deal_intro')),
            Gap(14.h),
            ZPanel(
              padding: EdgeInsets.all(16.w),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text(
                    widget.buyerName == null || widget.buyerName!.isEmpty
                        ? context.tr('offer_summary')
                        : context.tr('deal_with', {'name': widget.buyerName!}),
                    style: ZType.caption,
                  ),
                  Row(
                    children: [
                      Expanded(child: PriceCell(label: context.tr('price'), value: o.offeredPricePkr)),
                      Expanded(child: PriceCell(label: context.tr('total'), value: o.total, highlight: true)),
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
              options: paymentMethods.keys.toList(),
              selected: choices.payment,
              labelOf: (k) => paymentLabel(context, k),
              onSelected: form.setPayment,
            ),
            if (!cash) ...[
              Gap(14.h),
              ZField(
                key: const ValueKey('account'),
                label: context.tr('payment_account'),
                controller: _account,
                hint: context.tr(choices.payment == 'bank_transfer' ? 'payment_account_hint_bank' : 'payment_account_hint_wallet'),
                icon: ZIcons.money,
                helper: context.tr('payment_account_help'),
                validator: (v) => v == null || v.trim().isEmpty ? context.tr('payment_account_required') : null,
              ),
            ],
            Gap(18.h),
            ZField(
              label: context.tr('your_phone'),
              controller: _phone,
              hint: '+923001234567',
              icon: ZIcons.phone,
              keyboardType: TextInputType.phone,
              textDirection: TextDirection.ltr,
              helper: context.tr('phone_shared_help'),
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

/// Shown once the deal is sealed. Leads to the deal, where pickup and
/// completion are tracked.
class _Done extends StatelessWidget {
  final Deal deal;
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
            context.tr('deal_confirmed_farmer_body', {
              'price': rs(deal.agreedPrice),
              'qty': qty(deal.agreedQuantity),
              'total': rs(deal.total),
            }),
            textAlign: TextAlign.center,
            style: ZType.body.copyWith(color: ZaraiColors.matti),
          ),
        ],
      ),
      bottomBar: ZBottomBar(
        children: [
          ZButton.secondary(label: context.tr('done'), onPressed: () => Navigator.pop(context)),
          ZButton(
            label: context.tr('view_deal'),
            icon: ZIcons.deal,
            onPressed: () => Navigator.pushReplacement(
              context,
              MaterialPageRoute(builder: (_) => DealScreen(dealId: deal.id)),
            ),
          ),
        ],
      ),
    );
  }
}
