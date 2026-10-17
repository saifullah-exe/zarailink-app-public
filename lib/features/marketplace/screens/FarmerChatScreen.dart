import 'package:flutter/material.dart';

import '../widgets/negotiation_chat.dart';

/// The farmer's side of a negotiation, with voice: say a price to make an
/// offer, or "accept" / "reject" to answer the buyer's offer.
class FarmerChatScreen extends StatelessWidget {
  final String threadId;
  final String buyerName;
  final String cropType;
  final bool readOnly;

  const FarmerChatScreen({
    super.key,
    required this.threadId,
    required this.buyerName,
    required this.cropType,
    this.readOnly = false,
  });

  @override
  Widget build(BuildContext context) => NegotiationChat(
        threadId: threadId,
        myRole: 'farmer',
        voice: true,
        readOnly: readOnly,
        otherNameHint: buyerName,
        cropHint: cropType,
      );
}
