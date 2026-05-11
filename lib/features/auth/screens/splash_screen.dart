import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:zarailink_app/core/services/storage_service.dart';
import 'package:zarailink_app/features/auth/screens/welcome_screen.dart';
import 'package:zarailink_app/features/home/MainPage.dart';
import 'package:zarailink_app/features/marketplace/buyerside/MainPage.dart';

// ============================================================
// Screen 1.1a — Splash Screen
// Modern: gradient bg + decorative circles + staggered anim
// Auto-navigates to Welcome after 3s
// ============================================================

class SplashScreen extends StatefulWidget {
  const SplashScreen({super.key});

  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen>
    with TickerProviderStateMixin {
  // Main intro animation
  late AnimationController _introController;

  // Looping dots animation
  late AnimationController _dotsController;

  // Intro intervals
  late Animation<double> _bgFade;
  late Animation<double> _iconScale;
  late Animation<double> _iconFade;
  late Animation<double> _wordmarkFade;
  late Animation<Offset> _wordmarkSlide;
  late Animation<double> _taglineFade;
  late Animation<double> _dotsFade;

  @override
  void initState() {
    super.initState();

    SystemChrome.setSystemUIOverlayStyle(const SystemUiOverlayStyle(
      statusBarColor: Colors.transparent,
      statusBarIconBrightness: Brightness.light,
      systemNavigationBarColor: Color(0xFF0D3320),
    ));

    // ── Intro controller (1200ms, plays once)
    _introController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1200),
    );

    _bgFade = Tween<double>(begin: 0.0, end: 1.0).animate(
      CurvedAnimation(
        parent: _introController,
        curve: const Interval(0.0, 0.35, curve: Curves.easeOut),
      ),
    );

    _iconScale = Tween<double>(begin: 0.60, end: 1.0).animate(
      CurvedAnimation(
        parent: _introController,
        curve: const Interval(0.15, 0.55, curve: Curves.easeOutBack),
      ),
    );

    _iconFade = Tween<double>(begin: 0.0, end: 1.0).animate(
      CurvedAnimation(
        parent: _introController,
        curve: const Interval(0.15, 0.50, curve: Curves.easeOut),
      ),
    );

    _wordmarkFade = Tween<double>(begin: 0.0, end: 1.0).animate(
      CurvedAnimation(
        parent: _introController,
        curve: const Interval(0.40, 0.70, curve: Curves.easeOut),
      ),
    );

    _wordmarkSlide = Tween<Offset>(
      begin: const Offset(0, 0.4),
      end: Offset.zero,
    ).animate(
      CurvedAnimation(
        parent: _introController,
        curve: const Interval(0.40, 0.70, curve: Curves.easeOut),
      ),
    );

    _taglineFade = Tween<double>(begin: 0.0, end: 1.0).animate(
      CurvedAnimation(
        parent: _introController,
        curve: const Interval(0.60, 0.90, curve: Curves.easeOut),
      ),
    );

    _dotsFade = Tween<double>(begin: 0.0, end: 1.0).animate(
      CurvedAnimation(
        parent: _introController,
        curve: const Interval(0.75, 1.0, curve: Curves.easeOut),
      ),
    );

    // ── Dots controller (900ms, loops forever)
    _dotsController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 900),
    )..repeat();

    // Start intro
    _introController.forward();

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
      final isBuyer = await storage.isBuyer();
      final isFarmer = await storage.isFarmer();
      if (!mounted) return;

      Widget destination;
      if (isFarmer) {
        destination = MainPage();          // farmer dashboard
      } else if (isBuyer) {
        destination = MainPageBuyer();    // buyer dashboard
      } else {
        destination = const WelcomeScreen(); // unknown role — re-auth
      }

      Navigator.pushReplacement(
        context,
        MaterialPageRoute(builder: (_) => destination),
      );
    });
  }

  @override
  void dispose() {
    _introController.dispose();
    _dotsController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: AnimatedBuilder(
        animation: _introController,
        builder: (context, _) {
          return Container(
            width: double.infinity,
            height: double.infinity,
            decoration: const BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [
                  Color(0xFF1A4433), // primary-ish
                  Color(0xFF0D3320), // deeper green
                  Color(0xFF061A10), // near-black green
                ],
                stops: [0.0, 0.55, 1.0],
              ),
            ),
            child: Stack(
              children: [
                // ── Decorative background circles
                FadeTransition(
                  opacity: _bgFade,
                  child: const _DecorativeCircles(),
                ),

                // ── Center content
                Center(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      // Icon badge
                      FadeTransition(
                        opacity: _iconFade,
                        child: ScaleTransition(
                          scale: _iconScale,
                          child: _IconBadge(),
                        ),
                      ),

                      SizedBox(height: 20.h),

                      // Wordmark
                      FadeTransition(
                        opacity: _wordmarkFade,
                        child: SlideTransition(
                          position: _wordmarkSlide,
                          child: _Wordmark(),
                        ),
                      ),

                      SizedBox(height: 10.h),

                      // Urdu tagline
                      FadeTransition(
                        opacity: _taglineFade,
                        child: Text(
                          'کسانوں کی طاقت، منڈیوں کا ساتھ',
                          style: GoogleFonts.notoNastaliqUrdu(
                            fontSize: 13.sp,
                            color: Colors.white.withValues(alpha: 0.60),
                            height: 2.0,
                          ),
                          textAlign: TextAlign.center,
                          textDirection: TextDirection.rtl,
                        ),
                      ),
                    ],
                  ),
                ),

                // ── Bottom loading dots
                Positioned(
                  bottom: 52.h,
                  left: 0,
                  right: 0,
                  child: FadeTransition(
                    opacity: _dotsFade,
                    child: _LoadingDots(controller: _dotsController),
                  ),
                ),

                // ── Version label
                Positioned(
                  bottom: 28.h,
                  left: 0,
                  right: 0,
                  child: FadeTransition(
                    opacity: _dotsFade,
                    child: Text(
                      'v1.0.0',
                      textAlign: TextAlign.center,
                      style: GoogleFonts.inter(
                        fontSize: 11.sp,
                        color: Colors.white.withValues(alpha: 0.25),
                        letterSpacing: 0.5,
                      ),
                    ),
                  ),
                ),
              ],
            ),
          );
        },
      ),
    );
  }
}

// ============================================================
// Decorative Background Circles — depth / glassmorphism feel
// ============================================================

class _DecorativeCircles extends StatelessWidget {
  const _DecorativeCircles();

  @override
  Widget build(BuildContext context) {
    return Stack(
      children: [
        // Top-left large circle
        Positioned(
          top: -80.h,
          left: -60.w,
          child: _Circle(size: 280.w, opacity: 0.07),
        ),
        // Top-right medium circle
        Positioned(
          top: 60.h,
          right: -90.w,
          child: _Circle(size: 220.w, opacity: 0.06),
        ),
        // Bottom-right large circle
        Positioned(
          bottom: -100.h,
          right: -50.w,
          child: _Circle(size: 300.w, opacity: 0.08),
        ),
        // Bottom-left small circle
        Positioned(
          bottom: 80.h,
          left: -40.w,
          child: _Circle(size: 160.w, opacity: 0.05),
        ),
        // Center-right tiny accent
        Positioned(
          top: 1.sh * 0.38,
          right: 30.w,
          child: _Circle(size: 60.w, opacity: 0.12),
        ),
      ],
    );
  }
}

class _Circle extends StatelessWidget {
  final double size;
  final double opacity;
  const _Circle({required this.size, required this.opacity});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        border: Border.all(
          color: Colors.white.withValues(alpha: opacity * 1.5),
          width: 1.5,
        ),
        color: Colors.white.withValues(alpha: opacity),
      ),
    );
  }
}

// ============================================================
// Icon Badge — leaf inside frosted ring
// ============================================================

class _IconBadge extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Container(
      width: 88.w,
      height: 88.w,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        gradient: RadialGradient(
          colors: [
            Colors.white.withValues(alpha: 0.18),
            Colors.white.withValues(alpha: 0.06),
          ],
        ),
        border: Border.all(
          color: Colors.white.withValues(alpha: 0.20),
          width: 1.5,
        ),
      ),
      child: Icon(
        Icons.eco_rounded,
        color: Colors.white,
        size: 44.sp,
      ),
    );
  }
}

// ============================================================
// Wordmark
// ============================================================

class _Wordmark extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        Text(
          'Zarai',
          style: GoogleFonts.inter(
            fontSize: 34.sp,
            fontWeight: FontWeight.w300,
            color: Colors.white,
            letterSpacing: -0.5,
            height: 1.0,
          ),
        ),
        Text(
          'Link',
          style: GoogleFonts.inter(
            fontSize: 34.sp,
            fontWeight: FontWeight.w700,
            color: Colors.white,
            letterSpacing: -0.5,
            height: 1.0,
          ),
        ),
      ],
    );
  }
}

// ============================================================
// Loading Dots — 3 animated dots
// ============================================================

class _LoadingDots extends StatelessWidget {
  final AnimationController controller;
  const _LoadingDots({required this.controller});

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: List.generate(3, (i) {
        // Each dot is offset by 300ms from the previous
        final start = i * 0.25;
        final end = start + 0.6;

        final anim = Tween<double>(begin: 0.3, end: 1.0).animate(
          CurvedAnimation(
            parent: controller,
            curve: Interval(
              start.clamp(0.0, 1.0),
              end.clamp(0.0, 1.0),
              curve: Curves.easeInOut,
            ),
          ),
        );

        return AnimatedBuilder(
          animation: controller,
          builder: (_, __) {
            return Container(
              margin: EdgeInsets.symmetric(horizontal: 4.w),
              width: 6.w,
              height: 6.w,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: Colors.white.withValues(alpha: anim.value),
              ),
            );
          },
        );
      }),
    );
  }
}