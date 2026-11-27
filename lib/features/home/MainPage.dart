import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:zarailink_app/features/crop/screens/add_crop_screen.dart';
import 'package:zarailink_app/features/crop/screens/crop_hub_screen.dart';
import 'package:zarailink_app/features/crop/screens/planting_advisor_screen.dart';
import 'package:zarailink_app/features/disease_detection/providers/disease_scan_provider.dart';
import 'package:zarailink_app/features/disease_detection/providers/photo_guide_provider.dart';
import 'package:zarailink_app/features/disease_detection/screens/disease_scan_screen.dart';
import 'package:zarailink_app/features/home/HomeScreen.dart';
import 'package:zarailink_app/features/profile/screens/farmer_profile_screen.dart';
import 'package:zarailink_app/features/profile/widgets/account_view.dart' show confirmLogout;
import 'package:zarailink_app/features/marketplace/screens/ListingDetails.dart';
import 'package:zarailink_app/features/reels/providers/reels_providers.dart' show ReelFeedKey;
import 'package:zarailink_app/features/reels/screens/my_reels_screen.dart';
import 'package:zarailink_app/features/reels/screens/reel_explore_screen.dart';
import 'package:zarailink_app/features/reels/screens/reel_grid_screen.dart';
import 'package:zarailink_app/features/reels/screens/reels_screen.dart';
import 'package:zarailink_app/features/reels/screens/upload_reel_screen.dart';
import 'package:zarailink_app/features/soil_analysis/screens/soilanalysis.dart';
import 'package:zarailink_app/features/zarai_bot/screens/askAiScreen.dart' show ZaraiHelpScreen;

import '../../../core/l10n/app_strings.dart';
import '../../../shared/widgets/widgets.dart';
import '../../../core/voice/intent_router.dart';
import '../../../core/voice/offline_intent.dart';
import '../../../core/voice/voice_confirm.dart';
import '../../../core/voice/voice_mic_button.dart';
import '../marketplace/screens/MarketPlacePage.dart';
import '../market_insights/screens/market_insights_screen.dart';
import 'voice_understanding.dart';

/// Selected farmer tab: 0 home, 1 soil, 2 disease, 3 ZaraiReels, 4 profile.
/// Profile is opened from the top bar, not the nav bar. Zarai Help is a
/// page of its own (Home tile, profile, or a question to the mic).
final farmerTabProvider = StateProvider<int>((_) => 0);

class MainPage extends ConsumerWidget {
  const MainPage({super.key});

  static const _tabFor = {
    VoiceIntent.home: 0,
    VoiceIntent.soil: 1,
    VoiceIntent.disease: 2,
    VoiceIntent.reels: 3,
    VoiceIntent.profile: 4,
  };

  // Titles for the top bar (Home draws its own header)
  static const _titleKeys = ['nav_home', 'nav_soil', 'nav_disease', 'nav_reels', 'nav_profile'];

  void _onVoiceIntent(BuildContext context, WidgetRef ref, VoiceIntent intent, {String? crop}) {
    final tab = _tabFor[intent] ?? (intent == VoiceIntent.back ? 0 : null);
    if (tab != null) {
      ref.read(farmerTabProvider.notifier).state = tab;
      return;
    }
    if (intent == VoiceIntent.logout) {
      confirmLogout(context, ref);
      return;
    }
    final Widget screen = switch (intent) {
      VoiceIntent.aiHelp => const ZaraiHelpScreen(),
      // "my crops" = the farmer's listings (first tab of the marketplace)
      VoiceIntent.marketplace || VoiceIntent.crop => const Marketplacepage(),
      VoiceIntent.negotiations => mandiAt(1),
      VoiceIntent.orders => mandiAt(2),
      VoiceIntent.cropHub => const CropHubScreen(),
      VoiceIntent.planting => PlantingAdvisorScreen(initialCrop: crop),
      VoiceIntent.addCrop => AddCropScreen(initialCrop: crop),
      VoiceIntent.reelsSearch => const ReelExploreScreen(),
      VoiceIntent.uploadReel => const UploadReelScreen(),
      VoiceIntent.newListing => const Listingdetails(),
      VoiceIntent.myReels => const MyReelsScreen(),
      VoiceIntent.savedReels => ReelGridScreen(
          title: context.tr('reels_saved'), feed: ReelFeedKey.saved, emptyText: context.tr('reels_saved_empty')),
      _ => MarketInsightsScreen(spokenCrop: crop),
    };
    Navigator.push(context, MaterialPageRoute(builder: (_) => screen));
  }

  /// Mic transcript -> screen. Weak (fuzzy-only) matches are confirmed first,
  /// and every outcome is spoken back (SDS FR11.1, FR11.2).
  Future<void> _onTranscript(BuildContext context, WidgetRef ref, String text) async {
    final heard = understandCommand(text, allowed: farmerIntents);
    final intent = heard.intent;
    if (intent == null) {
      // not a screen name: a farming / app question
      // (an FAQ match, or any real question of 3+ words) goes to ZaraiDost.
      final words = text.trim().split(RegExp(r'\s+')).where((w) => w.isNotEmpty).length;
      if (heard.faq != null || words >= 3) {
        Navigator.push(context, MaterialPageRoute(builder: (_) => ZaraiHelpScreen(question: text)));
        return;
      }
      return sayNotUnderstood(context, text);
    }
    await _act(context, ref, intent, exact: heard.exact, rateCrop: heard.rateCrop, crop: heard.crop);
  }

  /// The on-phone model's guess, used when it is sure or the server can't be reached.
  Future<void> _onOffline(BuildContext context, WidgetRef ref, OfflineGuess? guess) async {
    final intent = offlineCommand(guess);
    if (intent == null) return sayNotUnderstood(context);
    await _act(context, ref, intent, exact: guess!.sure);
  }

  Future<void> _act(BuildContext context, WidgetRef ref, VoiceIntent intent,
      {required bool exact, String? rateCrop, String? crop}) async {
    if (intent == VoiceIntent.guide) return speakGuide(context, 'guide_farmer_${ref.read(farmerTabProvider)}');
    // the whole app flips language: that is the answer, no "opening …"
    if (intent == VoiceIntent.language) {
      toggleAppLanguage(context);
      return;
    }
    // the rates screen speaks the asked crop's rate itself
    await actOnVoice(context, intent,
        exact: exact, speak: rateCrop == null, open: () => _onVoiceIntent(context, ref, intent, crop: rateCrop ?? crop));
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final tab = ref.watch(farmerTabProvider);
    void open(int i) => ref.read(farmerTabProvider.notifier).state = i;
    // Opening the disease check (nav bar, home tile or voice) first shows how to take the photo.
    ref.listen<int>(farmerTabProvider, (prev, next) {
      if (next == 2 && prev != 2) {
        ref.read(diseaseScanProvider.notifier).warmUp();
        maybeOpenPhotoGuide(context, ref);
      }
      // The tab stays alive in the IndexedStack, so drop the old photo on leaving.
      if (prev == 2 && next != 2) ref.read(diseaseScanProvider.notifier).clearPhoto();
    });
    // Nav bar slots: home, soil, [mic], disease, reels -> tab index.
    return Scaffold(
      backgroundColor: ZaraiColors.chuna,
      // Home draws its own header; reels play edge to edge under their own bar.
      appBar: tab == 0 || tab == 3
          ? null
          : ZAppBar(
              title: context.tr(_titleKeys[tab]),
              showBack: false,
              actions: [if (tab != 4) _ProfileButton(onTap: () => open(4))],
            ),
      body: IndexedStack(
        index: tab,
        children: [
          HomeScreen(onOpenTab: open),
          const SoilAnalysis(),
          // the top bar above is its app bar; the model loads when the tab opens
          const DiseaseScanScreen(showAppBar: false, autoLoad: false),
          ReelsScreen(active: tab == 3),
          const FarmerProfileScreen(),
        ],
      ),
      bottomNavigationBar: ZNavBar(
        current: tab == 4 ? -1 : tab,
        onTap: open,
        items: [
          ZNavItem(ZIcons.home, context.tr('nav_home')),
          ZNavItem(ZIcons.soil, context.tr('nav_soil')),
          ZNavItem(ZIcons.disease, context.tr('nav_disease')),
          ZNavItem(ZIcons.reels, context.tr('nav_reels')),
        ],
        center: VoiceMicButton(
          onTranscript: (t) => _onTranscript(context, ref, t),
          offlineLabels: {for (final i in farmerIntents) i.name},
          onOffline: (g) => _onOffline(context, ref, g),
          builder: (context, recording, busy, onTap) => _DockedMic(
              recording: recording,
              busy: busy,
              onTap: onTap,
              onLongPress: () => speakGuide(context, 'guide_farmer_$tab')),
        ),
      ),
    );
  }
}

class _ProfileButton extends StatelessWidget {
  final VoidCallback onTap;
  const _ProfileButton({required this.onTap});

  @override
  Widget build(BuildContext context) {
    return IconButton(
      onPressed: onTap,
      tooltip: context.tr('nav_profile'),
      style: IconButton.styleFrom(
        backgroundColor: ZaraiColors.surface,
        side: const BorderSide(color: ZaraiColors.rule),
      ),
      icon: Icon(ZIcons.profile, color: ZaraiColors.nehar, size: 22.sp),
    );
  }
}

/// The voice button, raised out of the bar: mustard at rest, blight-red with a
/// stop icon while listening.
class _DockedMic extends StatelessWidget {
  final bool recording, busy;
  final VoidCallback onTap, onLongPress;
  const _DockedMic({required this.recording, required this.busy, required this.onTap, required this.onLongPress});

  @override
  Widget build(BuildContext context) {
    final fill = recording ? ZaraiColors.blight : ZaraiColors.sarson;
    final ink = recording ? Colors.white : ZaraiColors.sarsonInk;
    return Semantics(
      button: true,
      label: context.tr(recording ? 'tap_to_stop' : 'mic_hint'),
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: onTap,
        onLongPress: onLongPress,
        child: OverflowBox(
          maxHeight: double.infinity,
          alignment: Alignment.bottomCenter,
          child: Padding(
            padding: EdgeInsets.only(bottom: 10.h),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                AnimatedContainer(
                  duration: const Duration(milliseconds: 200),
                  width: 62.w,
                  height: 62.w,
                  decoration: BoxDecoration(
                    color: fill,
                    shape: BoxShape.circle,
                    border: Border.all(color: ZaraiColors.surface, width: 4),
                  ),
                  child: Center(
                    child: busy
                        ? ZDots(color: ink, size: 5.w)
                        : Icon(recording ? ZIcons.stop : ZIcons.mic, color: ink, size: 26.sp),
                  ),
                ),
                Text(
                  context.tr(recording ? 'listening' : 'speak'),
                  style: TextStyle(
                    fontSize: 12.sp,
                    height: 1.7,
                    fontWeight: FontWeight.w600,
                    color: recording ? ZaraiColors.blight : ZaraiColors.ink,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
