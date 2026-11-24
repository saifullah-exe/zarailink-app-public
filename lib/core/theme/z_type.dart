import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';

import '../l10n/app_strings.dart';
import 'app_theme.dart';

class ZType {
  ZType._();

  /// Negative tracking tightens Latin headings but pulls joined Nastaliq
  /// letters into each other, so Urdu gets none.
  static double _track(double v) => currentLang == 'ur' ? 0 : v;

  static TextStyle get display => TextStyle(
        fontSize: 33.sp,
        height: 1.4,
        fontWeight: FontWeight.w700,
        letterSpacing: _track(-0.6),
        color: ZaraiColors.ink,
        fontFamily: ZaraiFonts.text,
        fontFamilyFallback: ZaraiFonts.textFallback,
      );

  static TextStyle get h1 => TextStyle(
        fontSize: 28.sp,
        height: 1.45,
        fontWeight: FontWeight.w700,
        letterSpacing: _track(-0.4),
        color: ZaraiColors.ink,
        fontFamily: ZaraiFonts.text,
        fontFamilyFallback: ZaraiFonts.textFallback,
      );

  static TextStyle get h2 => TextStyle(
        fontSize: 21.sp,
        height: 1.55,
        fontWeight: FontWeight.w700,
        letterSpacing: _track(-0.2),
        color: ZaraiColors.ink,
        fontFamily: ZaraiFonts.text,
        fontFamilyFallback: ZaraiFonts.textFallback,
      );

  static TextStyle get h3 => TextStyle(
        fontSize: 17.sp,
        height: 1.6,
        fontWeight: FontWeight.w700,
        color: ZaraiColors.ink,
        fontFamily: ZaraiFonts.text,
        fontFamilyFallback: ZaraiFonts.textFallback,
      );

  static TextStyle get body => TextStyle(
        fontSize: 16.sp,
        height: 1.7,
        color: ZaraiColors.ink,
        fontFamily: ZaraiFonts.text,
        fontFamilyFallback: ZaraiFonts.textFallback,
      );

  static TextStyle get bodySm => TextStyle(
        fontSize: 14.sp,
        height: 1.7,
        color: ZaraiColors.ink,
        fontFamily: ZaraiFonts.text,
        fontFamilyFallback: ZaraiFonts.textFallback,
      );

  static TextStyle get label => TextStyle(
        fontSize: 14.sp,
        height: 1.6,
        fontWeight: FontWeight.w600,
        color: ZaraiColors.ink,
        fontFamily: ZaraiFonts.text,
        fontFamilyFallback: ZaraiFonts.textFallback,
      );

  static TextStyle get caption => TextStyle(
        fontSize: 12.sp,
        height: 1.65,
        color: ZaraiColors.matti,
        fontFamily: ZaraiFonts.text,
        fontFamilyFallback: ZaraiFonts.textFallback,
      );

  /// Condensed figures for prices, quantities, temperatures.
  static TextStyle figure(double size, {Color color = ZaraiColors.ink}) =>
      ZaraiTextStyles.figure.copyWith(fontSize: size.sp, color: color);
}
