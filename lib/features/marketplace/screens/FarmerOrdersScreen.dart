import 'package:flutter/material.dart';

import 'package:zarailink_app/core/l10n/app_strings.dart';
import 'package:zarailink_app/shared/widgets/widgets.dart';

import '../widgets/thread_inbox.dart';

/// The farmer's sales, grouped by stage: negotiating, deal made, closed.
/// Each opens the voice chat (read-only once the thread has ended).
class FarmerOrdersScreen extends StatelessWidget {
  const FarmerOrdersScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return ZScaffold(
      title: context.tr('my_orders'),
      body: const ThreadInbox(
        farmer: true,
        tabKeys: ['tab_active_bids', 'tab_confirmed', 'tab_completed'],
        emptyKeys: ['no_active_neg_yet', 'no_deals_yet', 'no_closed'],
      ),
    );
  }
}
