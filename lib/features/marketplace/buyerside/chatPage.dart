import 'package:flutter/material.dart';

import '../screens/NegotiationInboxScreen.dart';

export '../screens/NegotiationInboxScreen.dart' show NegotiationInboxScreen;

/// Buyer chats: the negotiation inbox under its older name.
class ChatPage extends StatelessWidget {
  const ChatPage({super.key});

  @override
  Widget build(BuildContext context) => const NegotiationInboxScreen();
}
