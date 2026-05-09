// chatPage.dart — redirects to the real NegotiationInboxScreen.
// Kept as a thin wrapper so the MainPage bottom nav import still compiles.
export '../screens/NegotiationInboxScreen.dart' show NegotiationInboxScreen;

import 'package:flutter/material.dart';
import '../screens/NegotiationInboxScreen.dart';

// ChatPage is now an alias for NegotiationInboxScreen
class ChatPage extends NegotiationInboxScreen {
  const ChatPage({Key? key}) : super(key: key);
}