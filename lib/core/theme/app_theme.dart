import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

// ============================================================
// ZaraiLink — App Theme
// Fonts: Inter (English) + Noto Nastaliq Urdu
// Border radius: Slightly rounded (8px cards, 6px buttons)
// ============================================================

class ZaraiColors {
  ZaraiColors._();

  // Primary
  static const Color primary        = Color(0xFF1B4332);
  static const Color primaryHover   = Color(0xFF2D6A4F);
  static const Color primaryTint    = Color(0xFFD1FAE5);
  static const Color primaryDark    = Color(0xFF065F46);

  // Background & Surface
  static const Color pageBg         = Color(0xFFF5F5F0);
  static const Color cardSurface    = Color(0xFFFFFFFF);
  static const Color subtleSurface  = Color(0xFFF9FAFB);
  static const Color divider        = Color(0xFFE5E7EB);

  // Status — Success
  static const Color successBg      = Color(0xFFD1FAE5);
  static const Color successText    = Color(0xFF065F46);

  // Status — Warning
  static const Color warningBg      = Color(0xFFFEF3C7);
  static const Color warningText    = Color(0xFF92400E);

  // Status — Neutral
  static const Color neutralBg      = Color(0xFFE5E7EB);
  static const Color neutralText    = Color(0xFF374151);

  // Text
  static const Color textPrimary    = Color(0xFF111827);
  static const Color textSecondary  = Color(0xFF6B7280);
  static const Color textHint       = Color(0xFF9CA3AF);
  static const Color textOnPrimary  = Color(0xFFFFFFFF);

  // Error
  static const Color error          = Color(0xFFDC2626);
  static const Color errorBg        = Color(0xFFFEE2E2);
}

class ZaraiRadius {
  ZaraiRadius._();

  static const double card     = 8.0;
  static const double button   = 6.0;
  static const double input    = 8.0;
  static const double chip     = 20.0;
  static const double modal    = 12.0;
  static const double small    = 4.0;
}

class ZaraiSpacing {
  ZaraiSpacing._();

  static const double xs   = 4.0;
  static const double sm   = 8.0;
  static const double md   = 16.0;
  static const double lg   = 24.0;
  static const double xl   = 32.0;
  static const double xxl  = 48.0;
  static const double pagePadding = 20.0;
}

class ZaraiTextStyles {
  ZaraiTextStyles._();

  // Base Inter text style
  static final TextStyle _base = GoogleFonts.inter(
    color: ZaraiColors.textPrimary,
  );

  static final TextStyle displayLarge = _base.copyWith(
    fontSize: 28,
    fontWeight: FontWeight.w700,
    height: 1.25,
    letterSpacing: -0.5,
  );

  static final TextStyle displayMedium = _base.copyWith(
    fontSize: 24,
    fontWeight: FontWeight.w700,
    height: 1.3,
    letterSpacing: -0.3,
  );

  static final TextStyle headingLarge = _base.copyWith(
    fontSize: 20,
    fontWeight: FontWeight.w600,
    height: 1.4,
  );

  static final TextStyle headingMedium = _base.copyWith(
    fontSize: 18,
    fontWeight: FontWeight.w600,
    height: 1.4,
  );

  static final TextStyle headingSmall = _base.copyWith(
    fontSize: 16,
    fontWeight: FontWeight.w600,
    height: 1.5,
  );

  static final TextStyle bodyLarge = _base.copyWith(
    fontSize: 16,
    fontWeight: FontWeight.w400,
    height: 1.5,
  );

  static final TextStyle bodyMedium = _base.copyWith(
    fontSize: 14,
    fontWeight: FontWeight.w400,
    height: 1.5,
  );

  static final TextStyle bodySmall = _base.copyWith(
    fontSize: 12,
    fontWeight: FontWeight.w400,
    height: 1.5,
  );

  static final TextStyle labelLarge = _base.copyWith(
    fontSize: 14,
    fontWeight: FontWeight.w500,
    height: 1.4,
  );

  static final TextStyle labelMedium = _base.copyWith(
    fontSize: 12,
    fontWeight: FontWeight.w500,
    height: 1.4,
  );

  static final TextStyle buttonText = _base.copyWith(
    fontSize: 15,
    fontWeight: FontWeight.w600,
    height: 1.0,
    letterSpacing: 0.1,
  );

  static final TextStyle caption = _base.copyWith(
    fontSize: 11,
    fontWeight: FontWeight.w400,
    color: ZaraiColors.textSecondary,
    height: 1.4,
  );

  // Urdu text style (Noto Nastaliq Urdu)
  static final TextStyle urduBase = GoogleFonts.notoNastaliqUrdu(
    color: ZaraiColors.textPrimary,
  );

  static final TextStyle urduLarge = urduBase.copyWith(
    fontSize: 18,
    height: 2.0, // Nastaliq needs more line height
  );

  static final TextStyle urduMedium = urduBase.copyWith(
    fontSize: 15,
    height: 2.0,
  );

  static final TextStyle urduSmall = urduBase.copyWith(
    fontSize: 13,
    height: 2.0,
  );
}

// ============================================================
// Main Theme
// ============================================================

ThemeData zaraiLightTheme = ThemeData(
  useMaterial3: true,
  scaffoldBackgroundColor: ZaraiColors.pageBg,
  colorScheme: const ColorScheme(
    brightness: Brightness.light,
    primary:              ZaraiColors.primary,
    onPrimary:            ZaraiColors.textOnPrimary,
    primaryContainer:     ZaraiColors.primaryTint,
    onPrimaryContainer:   ZaraiColors.primaryDark,
    secondary:            ZaraiColors.primaryHover,
    onSecondary:          ZaraiColors.textOnPrimary,
    secondaryContainer:   ZaraiColors.primaryTint,
    onSecondaryContainer: ZaraiColors.primaryDark,
    surface:              ZaraiColors.cardSurface,
    onSurface:            ZaraiColors.textPrimary,
    error:                ZaraiColors.error,
    onError:              ZaraiColors.textOnPrimary,
    outline:              ZaraiColors.divider,
    outlineVariant:       ZaraiColors.neutralBg,
  ),

  // Typography
  fontFamily: GoogleFonts.inter().fontFamily,
  textTheme: GoogleFonts.interTextTheme(TextTheme(
    displayLarge:   ZaraiTextStyles.displayLarge,
    displayMedium:  ZaraiTextStyles.displayMedium,
    headlineLarge:  ZaraiTextStyles.headingLarge,
    headlineMedium: ZaraiTextStyles.headingMedium,
    headlineSmall:  ZaraiTextStyles.headingSmall,
    bodyLarge:      ZaraiTextStyles.bodyLarge,
    bodyMedium:     ZaraiTextStyles.bodyMedium,
    bodySmall:      ZaraiTextStyles.bodySmall,
    labelLarge:     ZaraiTextStyles.labelLarge,
    labelMedium:    ZaraiTextStyles.labelMedium,
    labelSmall:     ZaraiTextStyles.caption,
  )),

  // AppBar
  appBarTheme: AppBarTheme(
    backgroundColor: ZaraiColors.cardSurface,
    foregroundColor: ZaraiColors.textPrimary,
    elevation: 0,
    scrolledUnderElevation: 1,
    shadowColor: ZaraiColors.divider,
    titleTextStyle: ZaraiTextStyles.headingMedium,
    iconTheme: const IconThemeData(color: ZaraiColors.textPrimary, size: 22),
    centerTitle: false,
  ),

  // ElevatedButton (Primary)
  elevatedButtonTheme: ElevatedButtonThemeData(
    style: ElevatedButton.styleFrom(
      backgroundColor: ZaraiColors.primary,
      foregroundColor: ZaraiColors.textOnPrimary,
      disabledBackgroundColor: ZaraiColors.neutralBg,
      disabledForegroundColor: ZaraiColors.textHint,
      elevation: 0,
      minimumSize: const Size(double.infinity, 52),
      padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 14),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(ZaraiRadius.button),
      ),
      textStyle: ZaraiTextStyles.buttonText,
    ),
  ),

  // OutlinedButton (Secondary)
  outlinedButtonTheme: OutlinedButtonThemeData(
    style: OutlinedButton.styleFrom(
      foregroundColor: ZaraiColors.primary,
      side: const BorderSide(color: ZaraiColors.primary, width: 1.5),
      minimumSize: const Size(double.infinity, 52),
      padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 14),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(ZaraiRadius.button),
      ),
      textStyle: ZaraiTextStyles.buttonText,
    ),
  ),

  // TextButton
  textButtonTheme: TextButtonThemeData(
    style: TextButton.styleFrom(
      foregroundColor: ZaraiColors.primary,
      textStyle: ZaraiTextStyles.labelLarge.copyWith(
        decoration: TextDecoration.underline,
        decorationColor: ZaraiColors.primary,
      ),
    ),
  ),

  // Input fields
  inputDecorationTheme: InputDecorationTheme(
    filled: true,
    fillColor: ZaraiColors.cardSurface,
    contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
    hintStyle: ZaraiTextStyles.bodyMedium.copyWith(color: ZaraiColors.textHint),
    labelStyle: ZaraiTextStyles.labelMedium.copyWith(color: ZaraiColors.textSecondary),
    floatingLabelStyle: ZaraiTextStyles.labelMedium.copyWith(color: ZaraiColors.primary),
    border: OutlineInputBorder(
      borderRadius: BorderRadius.circular(ZaraiRadius.input),
      borderSide: const BorderSide(color: ZaraiColors.divider, width: 1),
    ),
    enabledBorder: OutlineInputBorder(
      borderRadius: BorderRadius.circular(ZaraiRadius.input),
      borderSide: const BorderSide(color: ZaraiColors.divider, width: 1),
    ),
    focusedBorder: OutlineInputBorder(
      borderRadius: BorderRadius.circular(ZaraiRadius.input),
      borderSide: const BorderSide(color: ZaraiColors.primary, width: 1.5),
    ),
    errorBorder: OutlineInputBorder(
      borderRadius: BorderRadius.circular(ZaraiRadius.input),
      borderSide: const BorderSide(color: ZaraiColors.error, width: 1),
    ),
    focusedErrorBorder: OutlineInputBorder(
      borderRadius: BorderRadius.circular(ZaraiRadius.input),
      borderSide: const BorderSide(color: ZaraiColors.error, width: 1.5),
    ),
  ),

  // Card
  cardTheme: CardThemeData(
    color: ZaraiColors.cardSurface,
    elevation: 0,
    shadowColor: Colors.transparent,
    shape: RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(ZaraiRadius.card),
      side: const BorderSide(color: ZaraiColors.divider, width: 1),
    ),
    margin: EdgeInsets.zero,
  ),

  // Chip
  chipTheme: ChipThemeData(
    backgroundColor: ZaraiColors.subtleSurface,
    selectedColor: ZaraiColors.primaryTint,
    labelStyle: ZaraiTextStyles.labelMedium,
    side: const BorderSide(color: ZaraiColors.divider),
    shape: RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(ZaraiRadius.chip),
    ),
    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
  ),

  // Divider
  dividerTheme: const DividerThemeData(
    color: ZaraiColors.divider,
    thickness: 1,
    space: 1,
  ),

  // BottomNavigationBar
  bottomNavigationBarTheme: const BottomNavigationBarThemeData(
    backgroundColor: ZaraiColors.cardSurface,
    selectedItemColor: ZaraiColors.primary,
    unselectedItemColor: ZaraiColors.textSecondary,
    selectedLabelStyle: TextStyle(fontSize: 11, fontWeight: FontWeight.w600),
    unselectedLabelStyle: TextStyle(fontSize: 11, fontWeight: FontWeight.w400),
    elevation: 8,
    type: BottomNavigationBarType.fixed,
    showUnselectedLabels: true,
  ),

  // SnackBar
  snackBarTheme: SnackBarThemeData(
    backgroundColor: ZaraiColors.primaryDark,
    contentTextStyle: ZaraiTextStyles.bodyMedium.copyWith(
      color: ZaraiColors.textOnPrimary,
    ),
    shape: RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(ZaraiRadius.button),
    ),
    behavior: SnackBarBehavior.floating,
  ),

  // ProgressIndicator
  progressIndicatorTheme: const ProgressIndicatorThemeData(
    color: ZaraiColors.primary,
    linearTrackColor: ZaraiColors.primaryTint,
  ),
);
