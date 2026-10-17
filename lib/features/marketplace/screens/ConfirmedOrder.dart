import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:url_launcher/url_launcher.dart';

import 'package:zarailink_app/core/l10n/app_strings.dart';
import 'package:zarailink_app/shared/widgets/widgets.dart';

import '../models/order_models.dart';
import '../widgets/market_widgets.dart';
import 'NegotiationThreadScreen.dart';

/// An agreed deal: who sold it, how much at what total, where it stands,
/// and a button to call the farmer.
class ConfirmedOrderCard extends StatelessWidget {
  final ConfirmedOrder order;
  const ConfirmedOrderCard({super.key, required this.order});

  static const _stepKeys = ['step_confirmed', 'step_ready', 'step_picked_up', 'step_completed'];

  Future<void> _call(BuildContext context) async {
    final uri = Uri(scheme: 'tel', path: order.farmerContact);
    if (await canLaunchUrl(uri)) {
      await launchUrl(uri);
      return;
    }
    await Clipboard.setData(ClipboardData(text: order.farmerContact));
    if (context.mounted) showZSnack(context, context.tr('number_copied', {'phone': order.farmerContact}));
  }

  @override
  Widget build(BuildContext context) {
    return BidCard(
      name: order.farmerName.isEmpty ? context.trValue(order.cropType) : order.farmerName,
      subtitle: '${context.trValue(order.cropType)}${listSep(context)}${shortId(order.id)}',
      status: order.status,
      prices: [
        PriceCell(label: context.tr('per_maund_short'), value: order.agreedPrice),
        PriceCell(label: context.tr('total_price'), value: order.totalPrice, highlight: true),
      ],
      message: context.tr('qty_maunds', {'qty': qty(order.agreedQuantity)}),
      steps: StepTrack(
        labels: [for (final k in _stepKeys) context.tr(k)],
        done: order.status == 'completed' ? 4 : 1,
      ),
      actions: [
        if (order.threadId?.isNotEmpty == true)
          ZButton.tonal(
            label: context.tr('view_thread'),
            icon: ZIcons.chat,
            height: 46,
            onPressed: () => Navigator.push(
              context,
              MaterialPageRoute(builder: (_) => NegotiationThreadScreen(threadId: order.threadId!, role: 'buyer')),
            ),
          ),
        if (order.farmerContact.isNotEmpty)
          ZButton.secondary(
            label: context.tr('call_farmer', {'phone': order.farmerContact}),
            icon: ZIcons.call,
            height: 46,
            onPressed: () => _call(context),
          ),
      ],
    );
  }
}
