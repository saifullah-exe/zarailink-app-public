import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:zarailink_app/core/l10n/app_strings.dart';
import 'package:zarailink_app/core/voice/intent_router.dart';
import 'package:zarailink_app/core/voice/offline_intent.dart';
import 'package:zarailink_app/core/voice/voice_confirm.dart';
import 'package:zarailink_app/core/voice/voice_mic_button.dart';
import 'package:zarailink_app/features/home/voice_understanding.dart';
import 'package:zarailink_app/features/market_insights/screens/market_insights_screen.dart';
import 'package:zarailink_app/features/market_insights/widgets/insight_common.dart' show InsightsSide;
import 'package:zarailink_app/features/profile/widgets/account_view.dart' show confirmLogout;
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

  static const _tabFor = {
    VoiceIntent.home: 0,
    VoiceIntent.back: 0,
    VoiceIntent.marketplace: 1,
    VoiceIntent.negotiations: 2,
    VoiceIntent.bids: 3,
    VoiceIntent.profile: 4,
  };

  void _open(BuildContext context, WidgetRef ref, VoiceIntent intent, String? crop) {
    final tab = _tabFor[intent];
    if (tab != null) {
      ref.read(buyerTabProvider.notifier).state = tab;
    } else if (intent == VoiceIntent.logout) {
      confirmLogout(context, ref);
    } else {
      Navigator.push(context, MaterialPageRoute(
          builder: (_) => MarketInsightsScreen(side: InsightsSide.buyer, spokenCrop: crop)));
    }
  }

  /// Reads what this tab is and what to say (profile shares the farmer's wording).
  void _guide(BuildContext context, WidgetRef ref) {
    final tab = ref.read(buyerTabProvider);
    speakGuide(context, tab == 4 ? 'guide_farmer_4' : 'guide_buyer_$tab');
  }

  /// Buyer mic: tabs, mandi rates, logout (same rules as the farmer mic).
  Future<void> _onTranscript(BuildContext context, WidgetRef ref, String text) async {
    final heard = understandCommand(text, allowed: buyerIntents);
    final intent = heard.intent;
    if (intent == null) return sayNotUnderstood(context, text);
    if (intent == VoiceIntent.guide) return _guide(context, ref);
    if (intent == VoiceIntent.language) {
      toggleAppLanguage(context);
      return;
    }
    await actOnVoice(context, intent,
        exact: heard.exact, speak: heard.rateCrop == null, open: () => _open(context, ref, intent, heard.rateCrop));
  }

  Future<void> _onOffline(BuildContext context, WidgetRef ref, OfflineGuess? guess) async {
    final intent = offlineCommand(guess);
    if (intent == null) return sayNotUnderstood(context);
    if (intent == VoiceIntent.guide) return _guide(context, ref);
    if (intent == VoiceIntent.language) {
      toggleAppLanguage(context);
      return;
    }
    await actOnVoice(context, intent, exact: guess!.sure, open: () => _open(context, ref, intent, null));
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final tab = ref.watch(buyerTabProvider);
    return Scaffold(
      backgroundColor: ZaraiColors.chuna,
      appBar: ZAppBar(title: context.tr(_titles[tab]), showBack: false, actions: [
        // long press: hear where you are and what you can say
        GestureDetector(
          onLongPress: () => _guide(context, ref),
          child: VoiceMicButton(
            compact: true,
            tooltip: context.tr('mic_hint'),
            onTranscript: (t) => _onTranscript(context, ref, t),
            offlineLabels: {for (final i in buyerIntents) i.name},
            onOffline: (g) => _onOffline(context, ref, g),
          ),
        ),
        const SizedBox(width: 12),
      ]),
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
