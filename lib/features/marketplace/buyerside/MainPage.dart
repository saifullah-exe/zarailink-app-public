import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:zarailink_app/core/l10n/app_strings.dart';
import 'package:zarailink_app/features/marketplace/buyerside/BidsPage.dart';
import 'package:zarailink_app/features/marketplace/buyerside/HomePage.dart';
import 'package:zarailink_app/features/marketplace/buyerside/MarketPage.dart';
import 'package:zarailink_app/features/marketplace/buyerside/ProfilePage.dart';
import 'package:zarailink_app/features/marketplace/providers/marketplace_providers.dart';
import 'package:zarailink_app/features/marketplace/screens/NegotiationInboxScreen.dart';
import 'package:zarailink_app/shared/widgets/widgets.dart';

/// Selected buyer tab: 0 home, 1 market, 2 negotiations, 3 bids, 4 profile.
final buyerTabProvider = StateProvider<int>((_) => 0);

/// Buyer dashboard. Tabs stay alive (IndexedStack) so scroll and search are
/// kept when switching.
class MainPageBuyer extends ConsumerWidget {
  const MainPageBuyer({super.key});

  static const _titles = ['nav_home', 'nav_market', 'nav_negotiate', 'nav_my_bids', 'nav_profile'];

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final tab = ref.watch(buyerTabProvider);
    return Scaffold(
      backgroundColor: ZaraiColors.chuna,
      appBar: ZAppBar(title: context.tr(_titles[tab]), showBack: false),
      body: IndexedStack(
        index: tab,
        children: const [HomePage(), MarketPage(), NegotiationInboxScreen(), BidsPage(), ProfilePage()],
      ),
      bottomNavigationBar: ZNavBar(
        current: tab,
        onTap: (i) {
          // Tabs stay alive, so reload what the farmer may have changed meanwhile.
          if (i != tab && i >= 2 && i <= 3) refreshMarketActivity(ref.invalidate);
          ref.read(buyerTabProvider.notifier).state = i;
        },
        items: [
          ZNavItem(ZIcons.home, context.tr('nav_home')),
          ZNavItem(ZIcons.market, context.tr('nav_market')),
          ZNavItem(ZIcons.chat, context.tr('nav_negotiate')),
          ZNavItem(ZIcons.bids, context.tr('nav_bids')),
          ZNavItem(ZIcons.profile, context.tr('nav_profile')),
        ],
      ),
    );
  }
}
