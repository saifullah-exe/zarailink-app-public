import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:zarailink_app/features/disease_detection/screens/disease_scan_screen.dart';
import 'package:zarailink_app/features/home/HomeScreen.dart';
import 'package:zarailink_app/features/profile/screens/farmer_profile_screen.dart';
import 'package:zarailink_app/features/soil_analysis/screens/soilanalysis.dart';
import 'package:zarailink_app/features/zarai_bot/screens/askAiScreen.dart';

import '../../../core/l10n/app_strings.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/voice/intent_router.dart';
import '../../../core/voice/voice_confirm.dart';
import '../../../core/voice/voice_mic_button.dart';
import '../../../core/voice/voice_service.dart';
import '../marketplace/screens/MarketPlacePage.dart';
import '../marketplace/screens/InsightsScreen.dart';
import 'voice_understanding.dart';

class MainPage extends StatefulWidget {
  @override
  State<StatefulWidget> createState() => MainState();
}

class MainState extends State<MainPage> {
  int _currentIndex = 0;

  static const _tabFor = {
    VoiceIntent.home: 0,
    VoiceIntent.soil: 1,
    VoiceIntent.disease: 2,
    VoiceIntent.aiHelp: 3,
    VoiceIntent.profile: 4,
  };

  void _onVoiceIntent(VoiceIntent intent, {String? crop}) {
    final tab = _tabFor[intent];
    if (tab != null) return setState(() => _currentIndex = tab);
    final screen = switch (intent) {
      // "my crops" = the farmer's listings (first tab of the marketplace)
      VoiceIntent.marketplace || VoiceIntent.crop => Marketplacepage(),
      _ => Insightscreen(spokenCrop: crop),
    };
    Navigator.push(context, MaterialPageRoute(builder: (_) => screen));
  }

  /// Mic transcript -> screen. Weak (fuzzy-only) matches are confirmed first,
  /// and every outcome is spoken back (SDS FR11.1, FR11.2).
  Future<void> _onTranscript(String text) async {
    final voice = ProviderScope.containerOf(context).read(voiceServiceProvider);
    final heard = understandCommand(text);
    final intent = heard.intent;
    if (intent == null) {
      // not a screen name: a farming / app question goes to Zarai Madad
      if (heard.faq != null) {
        ProviderScope.containerOf(context).read(pendingQuestionProvider.notifier).state = text;
        setState(() => _currentIndex = _tabFor[VoiceIntent.aiHelp]!);
        return;
      }
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text('${context.tr('not_understood')}: $text')));
      unawaited(speakAloud(voice, context.tr('say_again')));
      return;
    }
    final screen = context.tr('screen_${intent.name}');
    if (!heard.exact) {
      final yes = await confirmByVoice(context, context.tr('did_you_mean', {'screen': screen}));
      if (!yes || !mounted) return;
    }
    // the rates screen speaks the asked crop's rate itself
    final crop = heard.rateCrop;
    if (crop == null) unawaited(speakAloud(voice, context.tr('opening', {'screen': screen})));
    _onVoiceIntent(intent, crop: crop);
  }

  // Titles for the top bar (Home draws its own header)
  static const _titleKeys = ['nav_home', 'nav_soil', 'nav_disease', 'nav_ai_assistant', 'nav_profile'];

  void _openTab(int index) => setState(() => _currentIndex = index);

  @override
  Widget build(BuildContext context) {
    final onProfile = _currentIndex == 4;
    return Scaffold(
      backgroundColor: ZaraiColors.chuna,
      appBar: _currentIndex == 0
          ? null
          : AppBar(
              titleSpacing: 20.w,
              title: Text(
                context.tr(_titleKeys[_currentIndex]),
                style: TextStyle(fontSize: 21.sp, fontWeight: FontWeight.w700, height: 1.6),
              ),
              actions: [
                if (!onProfile) _ProfileButton(onTap: () => _openTab(4)),
                SizedBox(width: 12.w),
              ],
            ),
      body: IndexedStack(
        index: _currentIndex,
        children: [
          HomeScreen(onOpenTab: _openTab),
          SoilAnalysis(),
          const DiseaseScanScreen(showAppBar: false), // the top bar above is its app bar
          Askaiscreen(),
          FarmerProfileScreen(),
        ],
      ),
      bottomNavigationBar: _FarmNavBar(
        current: _currentIndex,
        onTap: _openTab,
        mic: VoiceMicButton(
          onTranscript: _onTranscript,
          builder: (context, recording, busy, onTap) =>
              _DockedMic(recording: recording, busy: busy, onTap: onTap),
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
      icon: Icon(Icons.person_rounded, color: ZaraiColors.nehar, size: 22.sp),
    );
  }
}

/// Four destinations around the voice button. Profile lives in the top bar.
class _FarmNavBar extends StatelessWidget {
  final int current;
  final ValueChanged<int> onTap;
  final Widget mic;
  const _FarmNavBar({required this.current, required this.onTap, required this.mic});

  @override
  Widget build(BuildContext context) {
    Widget item(int index, IconData icon, IconData active, String key) => Expanded(
          child: _NavItem(
            selected: current == index,
            icon: current == index ? active : icon,
            label: context.tr(key),
            onTap: () => onTap(index),
          ),
        );
    return DecoratedBox(
      decoration: const BoxDecoration(
        color: ZaraiColors.surface,
        border: Border(top: BorderSide(color: ZaraiColors.rule)),
      ),
      child: SafeArea(
        top: false,
        child: SizedBox(
          height: 70.h,
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              item(0, Icons.home_outlined, Icons.home_rounded, 'nav_home'),
              item(1, Icons.landscape_outlined, Icons.landscape_rounded, 'nav_soil'),
              Expanded(child: mic),
              item(2, Icons.eco_outlined, Icons.eco_rounded, 'nav_disease'),
              item(3, Icons.forum_outlined, Icons.forum_rounded, 'nav_ai'),
            ],
          ),
        ),
      ),
    );
  }
}

class _NavItem extends StatelessWidget {
  final bool selected;
  final IconData icon;
  final String label;
  final VoidCallback onTap;
  const _NavItem({required this.selected, required this.icon, required this.label, required this.onTap});

  @override
  Widget build(BuildContext context) {
    final color = selected ? ZaraiColors.nehar : AppColors.textSecondary;
    return Semantics(
      selected: selected,
      button: true,
      child: InkWell(
        onTap: onTap,
        child: Column(
          children: [
            // A short canal-coloured mark on the bar's top edge, like a tab
            // pulled up from a ledger.
            AnimatedContainer(
              duration: const Duration(milliseconds: 180),
              height: 3,
              width: selected ? 28.w : 0,
              decoration: const BoxDecoration(
                color: ZaraiColors.nehar,
                borderRadius: BorderRadius.vertical(bottom: Radius.circular(3)),
              ),
            ),
            const Spacer(),
            Icon(icon, color: color, size: 24.sp),
            Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontSize: 12.sp,
                height: 1.7,
                color: color,
                fontWeight: selected ? FontWeight.w600 : FontWeight.w400,
              ),
            ),
            const Spacer(),
          ],
        ),
      ),
    );
  }
}

/// The voice button, raised out of the bar: mustard at rest, blight-red with a
/// stop icon while listening.
class _DockedMic extends StatelessWidget {
  final bool recording, busy;
  final VoidCallback onTap;
  const _DockedMic({required this.recording, required this.busy, required this.onTap});

  @override
  Widget build(BuildContext context) {
    final fill = recording ? ZaraiColors.blight : ZaraiColors.sarson;
    final ink = recording ? Colors.white : ZaraiColors.sarsonInk;
    return Semantics(
      button: true,
      label: context.tr(recording ? 'tap_to_stop' : 'speak'),
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: onTap,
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
                        ? SizedBox(
                            width: 22.w,
                            height: 22.w,
                            child: CircularProgressIndicator(strokeWidth: 2.5, color: ink),
                          )
                        : Icon(recording ? Icons.stop_rounded : Icons.mic_rounded, color: ink, size: 28.sp),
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
