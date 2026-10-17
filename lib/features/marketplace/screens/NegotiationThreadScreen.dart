import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:zarailink_app/features/profile/providers/account_provider.dart';

import '../widgets/negotiation_chat.dart';

class NegotiationThreadScreen extends ConsumerWidget {
  final String threadId;
  final String? role;
  const NegotiationThreadScreen({super.key, required this.threadId, this.role});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final account = ref.watch(accountProvider).valueOrNull;
    final myRole = role ?? (account != null && account.isFarmer && !account.isBuyer ? 'farmer' : 'buyer');
    return NegotiationChat(threadId: threadId, myRole: myRole);
  }
}
