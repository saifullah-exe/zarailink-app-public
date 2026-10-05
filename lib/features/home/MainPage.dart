import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:zarailink_app/features/disease_detection/screens/dieasedetection.dart';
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
import '../zarai_bot/faq.dart';
import '../marketplace/screens/InsightsScreen.dart';
import '../../../core/voice/mandate_parser.dart';

class MainPage extends StatefulWidget {
  @override
  State<StatefulWidget> createState() => MainState();
}

class MainState extends State<MainPage> {
  int _currentIndex = 0;

  final List<Widget> _screens = [
    HomeScreen(),
    SoilAnalysis(),
    DiseaseDetection(),
    Askaiscreen(),
    FarmerProfileScreen(),
  ];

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
    final match = matchIntentDetailed(text);
    if (match == null) {
      // not a screen name: a farming / app question goes to Zarai Madad
      if (matchFaq(text) != null) {
        ProviderScope.containerOf(context).read(pendingQuestionProvider.notifier).state = text;
        setState(() => _currentIndex = _tabFor[VoiceIntent.aiHelp]!);
        return;
      }
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text('${context.tr('not_understood')}: $text')));
      unawaited(speakAloud(voice, context.tr('say_again')));
      return;
    }
    final screen = context.tr('screen_${match.intent.name}');
    if (!match.exact) {
      final yes = await confirmByVoice(context, context.tr('did_you_mean', {'screen': screen}));
      if (!yes || !mounted) return;
    }
    // the rates screen speaks the asked crop's rate itself
    final crop = match.intent == VoiceIntent.insights ? parseMandate(text).crop : null;
    if (crop == null) unawaited(speakAloud(voice, context.tr('opening', {'screen': screen})));
    _onVoiceIntent(match.intent, crop: crop);
  }

  // Labels synced with bottom nav
  static const _titleKeys = ['nav_home', 'nav_soil', 'nav_disease', 'nav_ai_assistant', 'nav_profile'];

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.backgroundColor,

      appBar: AppBar(
        backgroundColor: AppColors.backgroundColor,
        elevation: 0,
        title: Padding(
          padding: const EdgeInsets.all(8.0),
          child: Text(
            context.tr(_titleKeys[_currentIndex]),
            style: TextStyle(
              fontSize: 18.sp,
              color: AppColors.textPrimary,
              fontWeight: FontWeight.w600,
            ),
          ),
        ),
      ),

      floatingActionButton: VoiceMicButton(onTranscript: _onTranscript),

      body: IndexedStack(
        index: _currentIndex,
        children: _screens,
      ),

      bottomNavigationBar: Container(
        decoration: BoxDecoration(
          boxShadow: [
            BoxShadow(
              color: AppColors.matBlack.withOpacity(0.06),
              blurRadius: 16,
              offset: const Offset(0, -2),
            ),
          ],
        ),
        child: BottomNavigationBar(
          currentIndex: _currentIndex,
          backgroundColor: AppColors.matWhite,
          selectedItemColor: AppColors.forestGreen,
          unselectedItemColor: AppColors.gray700,
          type: BottomNavigationBarType.fixed,
          selectedLabelStyle: TextStyle(
            fontSize: 11.sp,
            fontWeight: FontWeight.w600,
          ),
          unselectedLabelStyle: TextStyle(fontSize: 11.sp),
          onTap: (index) => setState(() => _currentIndex = index),
          items: [
            BottomNavigationBarItem(
              icon: const Icon(Icons.home_outlined),
              activeIcon: Icon(Icons.home_rounded),
              label: context.tr('nav_home'),
            ),
            BottomNavigationBarItem(
              icon: const Icon(Icons.landscape_outlined),
              activeIcon: Icon(Icons.landscape_rounded),
              label: context.tr('nav_soil'),
            ),
            BottomNavigationBarItem(
              icon: const Icon(Icons.eco_outlined),
              activeIcon: Icon(Icons.eco_rounded),
              label: context.tr('nav_disease'),
            ),
            BottomNavigationBarItem(
              icon: const Icon(Icons.smart_toy_outlined),
              activeIcon: Icon(Icons.smart_toy_rounded),
              label: context.tr('nav_ai'),
            ),
            BottomNavigationBarItem(
              icon: const Icon(Icons.person_outline_rounded),
              activeIcon: Icon(Icons.person_rounded),
              label: context.tr('nav_profile'),
            ),
          ],
        ),
      ),
    );
  }
}
