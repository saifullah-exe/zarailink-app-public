import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:zarailink_app/features/disease_detection/providers/photo_guide_provider.dart';
import 'package:zarailink_app/features/disease_detection/screens/disease_scan_screen.dart';
import 'package:zarailink_app/features/auth/screens/splash_screen.dart';
import 'package:zarailink_app/features/auth/screens/welcome_screen.dart';
import 'package:zarailink_app/features/auth/screens/farmer_login_screen.dart';
import 'package:zarailink_app/features/auth/screens/otp_verification_screen.dart';



class ZaraiRoutes {
  ZaraiRoutes._();


  static const String splash        = '/';
  static const String welcome       = '/welcome';
  static const String farmerLogin    = '/farmer-login';
  static const String otpVerify     = '/otp-verify';
  static const String profileSetup  = '/profile-setup';
  static const String diseaseScan   = '/disease-scan';


  static final Map<String, WidgetBuilder> routes = {
    splash:       (_) => const SplashScreen(),
    welcome:      (_) => const WelcomeScreen(),
    farmerLogin:  (_) => const FarmerLoginScreen(),
    otpVerify:    (_) => const OtpVerificationScreen(),
    diseaseScan:  (_) => const DiseaseScanScreen(),

  };


  static void toWelcome(BuildContext context) =>
      Navigator.pushReplacementNamed(context, welcome);

  static void toFarmerLogin(BuildContext context) =>
      Navigator.pushNamed(context, farmerLogin);

  static void toOtpVerification(BuildContext context, {String? phone}) =>
      Navigator.pushNamed(context, otpVerify, arguments: phone);

  static void toProfileSetup(BuildContext context) =>
      Navigator.pushNamed(context, profileSetup);

  /// Opens the leaf scanner as its own page (with a back button). MaterialApp
  /// has no named routes (it starts from `home:`), so this must not use
  /// pushNamed: that failed silently and the button did nothing.
  static void toDiseaseScan(BuildContext context, WidgetRef ref) {
    Navigator.push(context, MaterialPageRoute(builder: (_) => const DiseaseScanScreen()));
    maybeOpenPhotoGuide(context, ref);
  }
}
