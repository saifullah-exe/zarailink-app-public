import 'package:flutter/material.dart';

import '../models/deal_models.dart';
import '../models/order_models.dart';
import '../widgets/negotiation_card.dart';

/// A buyer's deal from GET /market/my-orders: who sold it, price and total,
/// where it stands. Opens the deal (payment, farmer's number, pickup).
class ConfirmedOrderCard extends StatelessWidget {
  final ConfirmedOrder order;
  const ConfirmedOrderCard({super.key, required this.order});

  @override
  Widget build(BuildContext context) {
    return DealCard(
      dealId: order.id,
      crop: order.cropType,
      otherName: order.farmerName,
      status: order.status,
      price: order.agreedPrice,
      quantity: order.agreedQuantity,
      stepsDone: Deal.stepsFor(order.status),
    );
  }
}
