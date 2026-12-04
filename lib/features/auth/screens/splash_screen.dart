import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:zarailink_app/core/app_startup.dart';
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
  static const _leafGreen = 'assets/images/logo/leaf_green.png';
  static const _leafOrange = 'assets/images/logo/leaf_orange.png';

  late final AnimationController _intro = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1800),
  );
  late final Animation<double> _leavesIn = CurvedAnimation(
    parent: _intro,
    curve: const Interval(0.0, 0.25, curve: Curves.easeOut),
  );
  // The two leaves swing in from opposite corners and lock like chain links.
  late final Animation<double> _link = CurvedAnimation(
    parent: _intro,
    curve: const Interval(0.0, 0.5, curve: Curves.easeOutBack),
  );
  // A small squeeze as they catch.
  late final Animation<double> _catch = TweenSequence<double>([
    TweenSequenceItem(
      tween: Tween(begin: 1.0, end: 1.06)
          .chain(CurveTween(curve: Curves.easeOut)),
      weight: 1,
    ),
    TweenSequenceItem(
      tween: Tween(begin: 1.06, end: 1.0)
          .chain(CurveTween(curve: Curves.easeInOut)),
      weight: 2,
    ),
  ]).animate(CurvedAnimation(
    parent: _intro,
    curve: const Interval(0.45, 0.7),
  ));
  late final Animation<double> _wordmark = CurvedAnimation(
    parent: _intro,
    curve: const Interval(0.55, 0.85, curve: Curves.easeOut),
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
      systemNavigationBarColor: ZaraiColors.board,
    ));

    WidgetsBinding.instance.addPostFrameCallback((_) async {
      if (!mounted) return;
      // Reduced motion: show the finished mark at once.
      if (MediaQuery.of(context).disableAnimations) {
        _intro.value = 1;
        return;
      }
      // Decode both leaves first so neither pops in late.
      await Future.wait([
        precacheImage(const AssetImage(_leafGreen), context),
        precacheImage(const AssetImage(_leafOrange), context),
      ]);
      if (mounted) _intro.forward();
    });

    // Leave once the logo has played and start-up (Supabase, push) is done;
    // skip auth if already logged in.
    Future.wait([Future<void>.delayed(const Duration(milliseconds: 2200)), appStartup]).then((_) async {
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

  // One leaf of the logo. Both PNGs share the full logo frame, so stacked
  // at rest they form the finished mark.
  Widget _leaf(
    String asset, {
    required Offset from,
    required Alignment pivot,
  }) {
    return AnimatedBuilder(
      animation: _intro,
      builder: (_, child) {
        final away = 1 - _link.value;
        return Opacity(
          opacity: _leavesIn.value,
          child: FractionalTranslation(
            translation: from * away,
            child: Transform.rotate(
              angle: -0.35 * away,
              alignment: pivot,
              child: child,
            ),
          ),
        );
      },
      child: Image.asset(asset, fit: BoxFit.contain),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: ZaraiColors.board,
      body: Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ScaleTransition(
              scale: _catch,
              child: SizedBox(
                width: 132.w,
                child: AspectRatio(
                  aspectRatio: 442 / 531, // the leaf PNGs' frame
                  child: Stack(
                    fit: StackFit.expand,
                    children: [
                      _leaf(
                        _leafGreen,
                        from: const Offset(-0.22, 0.18),
                        pivot: const Alignment(-0.32, 0.35),
                      ),
                      _leaf(
                        _leafOrange,
                        from: const Offset(0.22, -0.18),
                        pivot: const Alignment(0.32, -0.35),
                      ),
                    ],
                  ),
                ),
              ),
            ),
            SizedBox(height: 36.h),
            FadeTransition(
              opacity: _wordmark,
              child: SlideTransition(
                position: Tween(begin: const Offset(0, 0.25), end: Offset.zero)
                    .animate(_wordmark),
                child: Column(
                  children: [
                    Text.rich(
                      const TextSpan(children: [
                        TextSpan(text: 'Zarai'),
                        TextSpan(
                          text: 'Link',
                          style: TextStyle(color: ZaraiColors.logoLeaf),
                        ),
                      ]),
                      textDirection: TextDirection.ltr,
                      style: TextStyle(
                        fontFamily: ZaraiFonts.text,
                        fontSize: 40.sp,
                        fontWeight: FontWeight.w700,
                        letterSpacing: -0.5,
                        height: 1.1,
                        color: Colors.white,
                      ),
                    ),
                    Text(
                      'زرعی لنک',
                      textDirection: TextDirection.rtl,
                      style: TextStyle(
                        fontFamily: ZaraiFonts.urdu,
                        fontSize: 26.sp,
                        height: 1.7,
                        color: ZaraiColors.logoMint,
                      ),
                    ),
                  ],
                ),
              ),
            ),
            SizedBox(height: 16.h),
            FadeTransition(
              opacity: _tagline,
              child: Text(
                context.tr('brand_tagline'),
                style: TextStyle(
                  fontSize: 14.sp,
                  height: 1.8,
                  color: ZaraiColors.chuna.withValues(alpha: 0.6),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
