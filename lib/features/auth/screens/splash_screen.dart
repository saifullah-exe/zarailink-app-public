import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:zarailink_app/core/l10n/app_strings.dart';
import 'package:zarailink_app/core/services/storage_service.dart';
import 'package:zarailink_app/core/theme/app_theme.dart';
import 'package:zarailink_app/features/auth/screens/welcome_screen.dart';
import 'package:zarailink_app/features/home/MainPage.dart';
import 'package:zarailink_app/features/marketplace/buyerside/MainPage.dart';
import 'package:zarailink_app/features/notifications/push_service.dart';

class SplashScreen extends StatefulWidget {
  const SplashScreen({super.key});

  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen>
    with SingleTickerProviderStateMixin {
  late final AnimationController _intro = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1400),
  );
  late final Animation<double> _mark = CurvedAnimation(
    parent: _intro,
    curve: const Interval(0.0, 0.45, curve: Curves.easeOut),
  );
  late final Animation<double> _furrow = CurvedAnimation(
    parent: _intro,
    curve: const Interval(0.35, 0.85, curve: Curves.easeInOutCubic),
  );
  late final Animation<double> _tagline = CurvedAnimation(
    parent: _intro,
    curve: const Interval(0.7, 1.0, curve: Curves.easeOut),
  );

  @override
  void initState() {
    super.initState();

    SystemChrome.setSystemUIOverlayStyle(const SystemUiOverlayStyle(
      statusBarColor: Colors.transparent,
      statusBarIconBrightness: Brightness.light,
      systemNavigationBarColor: ZaraiColors.neharDeep,
    ));

    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      // Reduced motion: show the finished mark at once.
      if (MediaQuery.of(context).disableAnimations) {
        _intro.value = 1;
      } else {
        _intro.forward();
      }
    });

    // Navigate after 3s — skip auth if already logged in
    Future.delayed(const Duration(milliseconds: 3000), () async {
      if (!mounted) return;
      final storage     = StorageService.instance;
      final isLoggedIn  = await storage.isLoggedIn();
      if (!mounted) return;

      if (!isLoggedIn) {
        Navigator.pushReplacement(
          context,
          MaterialPageRoute(builder: (_) => const WelcomeScreen()),
        );
        return;
      }

      // Determine role-specific dashboard
      final activeRole = await storage.getActiveRole();
      if (!mounted) return;

      Widget destination;
      if (activeRole == 'farmer') {
        destination = MainPage();          // farmer dashboard
      } else if (activeRole == 'buyer') {
        destination = MainPageBuyer();    // buyer dashboard
      } else {
        destination = const WelcomeScreen(); // unknown role — re-auth
      }

      Navigator.pushReplacement(
        context,
        MaterialPageRoute(builder: (_) => destination),
      );
      if (destination is! WelcomeScreen) {
        // Keep this phone's push token current, and open the push that
        // launched the app (if any) over the dashboard.
        unawaited(PushService.instance.register());
        PushService.instance.openPendingTap();
      }
    });
  }

  @override
  void dispose() {
    _intro.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: ZaraiColors.neharDeep,
      body: Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            FadeTransition(
              opacity: _mark,
              child: Text(
                'زرعی لنک',
                textDirection: TextDirection.rtl,
                style: TextStyle(
                  fontFamily: ZaraiFonts.urdu,
                  fontSize: 54.sp,
                  height: 1.6,
                  color: ZaraiColors.chuna,
                ),
              ),
            ),
            SizedBox(height: 4.h),
            SizedBox(
              width: 168.w,
              height: 3,
              child: AnimatedBuilder(
                animation: _furrow,
                // Draws from the reading start: right in Urdu, left in English.
                builder: (_, __) => FractionallySizedBox(
                  alignment: AlignmentDirectional.centerStart,
                  widthFactor: _furrow.value,
                  child: const DecoratedBox(
                    decoration: BoxDecoration(
                      color: ZaraiColors.sarson,
                      borderRadius: BorderRadius.all(Radius.circular(2)),
                    ),
                  ),
                ),
              ),
            ),
            SizedBox(height: 18.h),
            FadeTransition(
              opacity: _tagline,
              child: Column(
                children: [
                  Text(
                    'ZaraiLink',
                    style: TextStyle(
                      fontFamily: ZaraiFonts.text,
                      fontSize: 17.sp,
                      fontWeight: FontWeight.w600,
                      letterSpacing: 0.4,
                      color: ZaraiColors.chuna.withValues(alpha: 0.85),
                    ),
                  ),
                  SizedBox(height: 6.h),
                  Text(
                    context.tr('brand_tagline'),
                    style: TextStyle(
                      fontSize: 15.sp,
                      height: 1.8,
                      color: ZaraiColors.chuna.withValues(alpha: 0.6),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
