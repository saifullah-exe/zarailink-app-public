import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:zarailink_app/features/profile/providers/account_provider.dart';

import '../widgets/thread_inbox.dart';

/// Negotiations tab (marketplace for farmers, dashboard for buyers).
/// Farmer accounts open the voice chat.
class NegotiationInboxScreen extends ConsumerWidget {
  const NegotiationInboxScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final account = ref.watch(accountProvider).valueOrNull;
    return ThreadInbox(farmer: account?.isFarmer == true && account?.isBuyer != true);
  }
}
