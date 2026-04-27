import 'package:flutter/material.dart';
import 'package:zarailink_app/features/auth/screens/splash_screen.dart';
import 'package:zarailink_app/features/auth/screens/welcome_screen.dart';
import 'package:zarailink_app/features/auth/screens/phone_entry_screen.dart';
import 'package:zarailink_app/features/auth/screens/otp_verification_screen.dart';

// ============================================================
// ZaraiLink — App Routes
// ============================================================

class ZaraiRoutes {
  ZaraiRoutes._();

  // ── Route name constants ─────────────────────────────────
  static const String splash        = '/';
  static const String welcome       = '/welcome';
  static const String phoneEntry    = '/phone-entry';
  static const String otpVerify     = '/otp-verify';
  static const String profileSetup  = '/profile-setup';

  // ── Routes map ──────────────────────────────────────────
  static final Map<String, WidgetBuilder> routes = {
    splash:       (_) => const SplashScreen(),
    welcome:      (_) => const WelcomeScreen(),
    phoneEntry:   (_) => const PhoneEntryScreen(),
    otpVerify:    (ctx) {
      final phone = ModalRoute.of(ctx)?.settings.arguments as String?;
      return OtpVerificationScreen(phoneNumber: phone ?? '+92 300 1234567');
    },
    // profileSetup registered when ProfileSetupScreen is built
  };

  // ── Navigation helpers ───────────────────────────────────
  static void toWelcome(BuildContext context) =>
      Navigator.pushReplacementNamed(context, welcome);

  static void toPhoneEntry(BuildContext context) =>
      Navigator.pushNamed(context, phoneEntry);

  static void toOtpVerification(BuildContext context, {String? phone}) =>
      Navigator.pushNamed(context, otpVerify, arguments: phone);

  static void toProfileSetup(BuildContext context) =>
      Navigator.pushNamed(context, profileSetup);
}
