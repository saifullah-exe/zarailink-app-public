import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:zarailink_app/core/l10n/app_strings.dart';
import 'package:zarailink_app/features/auth/repositories/user_repository.dart';
import 'package:zarailink_app/features/marketplace/providers/marketplace_providers.dart';
import 'package:zarailink_app/features/marketplace/screens/NegotiationInboxScreen.dart';
import 'package:zarailink_app/features/marketplace/screens/OrdersScreen.dart';
import 'package:zarailink_app/features/marketplace/screens/SellScreen.dart';
import 'package:zarailink_app/shared/widgets/widgets.dart';

/// Selected marketplace tab: 0 sell, 1 negotiations, 2 orders.
final marketplaceTabProvider = StateProvider.autoDispose<int>((_) => 0);

/// Older installs may have stored only the buyer role. When the backend
/// says this user is a farmer, store that, so farmer features unlock.
final marketRoleSyncProvider = FutureProvider.autoDispose<void>((ref) async {
  final prefs = await SharedPreferences.getInstance();
  final roles = (prefs.getString('user_roles') ?? '').split(',').map((r) => r.trim());
  if (roles.contains('farmer')) return;
  try {
    final raw = await UserRepository.instance.getUserProfile();
    final profile = raw.containsKey('data') ? raw['data'] : raw;
    final isFarmer = profile['role'] == 'farmer' || (profile['roles'] is List && (profile['roles'] as List).contains('farmer'));
    if (isFarmer) await prefs.setString('user_roles', 'farmer');
  } catch (e) {
    debugPrint('[ZaraiLink] Role sync failed: $e');
  }
});

/// The farmer Mandi opened on tab [tab] (1 negotiations, 2 orders), e.g. by voice.
Widget mandiAt(int tab) => ProviderScope(
      overrides: [marketplaceTabProvider.overrideWith((_) => tab)],
      child: const Marketplacepage(),
    );

/// Farmer marketplace: Sell | Negotiations | Orders.
class Marketplacepage extends ConsumerWidget {
  const Marketplacepage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    ref.watch(marketRoleSyncProvider);
    final tab = ref.watch(marketplaceTabProvider);
    return ZScaffold(
      title: context.tr('marketplace'),
      body: IndexedStack(
        index: tab,
        children: const [Sellscreen(), NegotiationInboxScreen(), OrderScreen()],
      ),
      bottomBar: ZNavBar(
        current: tab,
        onTap: (i) {
          if (i != tab && i > 0) refreshMarketActivity(ref.invalidate);
          ref.read(marketplaceTabProvider.notifier).state = i;
        },
        items: [
          ZNavItem(ZIcons.sell, context.tr('sell')),
          ZNavItem(ZIcons.chat, context.tr('negotiate')),
          ZNavItem(ZIcons.orders, context.tr('orders')),
        ],
      ),
    );
  }
}
