import 'package:flutter/material.dart';

// ============================================================================
// ZaraiLink design tokens
//
// The palette comes from a Punjab village rather than a UI kit:
//   chuna   limewash walls, cooled with the neel (indigo) farmers mix into it
//   nehar   canal water: the structural colour (bars, boards, primary action)
//   sarson  mustard in flower: the one accent, kept for the voice button and
//           the figures on the mandi board
//   matti   loam: secondary text
//
// Type is Urdu-first, because Urdu is the default language:
//   Gulzar         Nastaliq for every Urdu glyph (bundled, works offline)
//   HankenGrotesk  Latin text
//   BigShoulders   condensed figures for prices, temperatures and counts, the
//                  way rates are painted on mandi boards
// The theme sets HankenGrotesk with Gulzar as fallback, so any Text in either
// language picks the right script without a per-widget font.
// ============================================================================

class ZaraiColors {
  ZaraiColors._();

  static const Color chuna = Color(0xFFEAF0EE); // page
  static const Color chunaDeep = Color(0xFFDCE6E3); // pressed / inset areas
  static const Color surface = Color(0xFFF8FBFA); // panels on the page
  static const Color nehar = Color(0xFF0F4744); // primary
  static const Color neharDeep = Color(0xFF0A3331); // mandi board, splash
  static const Color neharSoft = Color(0xFFD3E5E0); // tinted fills
  static const Color sarson = Color(0xFFE5B31B); // accent
  static const Color sarsonInk = Color(0xFF2B2203); // text on sarson
  static const Color ink = Color(0xFF142624); // body text
  static const Color matti = Color(0xFF6A5747); // secondary text
  static const Color rule = Color(0xFFCAD7D3); // hairlines, borders
  static const Color blight = Color(0xFFA6381F); // disease, errors
  static const Color blightSoft = Color(0xFFF6E3DD);
  static const Color healthy = Color(0xFF3D7536);
  static const Color rain = Color(0xFF2D6E92);
}

/// ZaraiLink app theme
class AppTheme {
  static ThemeData get lightTheme => zaraiLightTheme;

  static ThemeData get darkTheme {
    return ThemeData(
      useMaterial3: true,
      colorSchemeSeed: ZaraiColors.nehar,
      brightness: Brightness.dark,
      fontFamily: ZaraiFonts.text,
      fontFamilyFallback: ZaraiFonts.textFallback,
    );
  }
}

/// Legacy colour names used across the screens. The greens and neutrals now
/// resolve to the palette above, so older screens match the redesigned ones;
/// status colours (red, orange, blue) keep their meaning.
class AppColors {
  // Hex Colors
  static const Color accentColor = Color(0xFFFFA500);
  static const Color accentDark = Color(0xFFCC8400);
  static const Color accentLight = Color(0xFFFFB84D);
  static const Color backgroundColor = ZaraiColors.chuna;
  static const Color borderColor = ZaraiColors.rule;
  static const Color borderDark = Color(0xFFB4C4BF);
  static const Color borderLight = ZaraiColors.chunaDeep;
  static const Color buttonbg = ZaraiColors.nehar;
  static const Color cropGreen = ZaraiColors.healthy;
  static const Color dividerColor = ZaraiColors.rule;
  static const Color errorColor = ZaraiColors.blight;
  static const Color gray500 = Color(0xFF8E9996);
  static const Color gray700 = Color(0xFF55615E);
  static const Color gray800 = Color(0xFF3B4744);
  static const Color veryDarkGreen = ZaraiColors.neharDeep;
  static const Color blue800 = Color(0xFF1565C0);
  static const Color almostBlack = ZaraiColors.ink;
  static const Color deepGreen = ZaraiColors.nehar;
  static const Color forestGreen = ZaraiColors.nehar;
  static const Color pineGreen = ZaraiColors.nehar;
  static const Color seaGreen = Color(0xFF2B6B66);
  static const Color green800 = ZaraiColors.healthy;
  static const Color slate700 = Color(0xFF34413E);
  static const Color mutedGreen = Color(0xFF5B827B);
  static const Color slate500 = Color(0xFF5E6B68);
  static const Color slate400 = Color(0xFF8E9996);
  static const Color lightMint = Color(0xFFB7D0CA);
  static const Color red800 = ZaraiColors.blight;
  static const Color slate300 = Color(0xFFC3CFCB);
  static const Color platinum = ZaraiColors.chunaDeep;
  static const Color slate200 = ZaraiColors.rule;
  static const Color orange800 = Color(0xFFB25A0B);
  static const Color green50 = ZaraiColors.neharSoft;
  static const Color wheat = Color(0xFFEDD9B8);
  static const Color bone = ZaraiColors.chunaDeep;
  static const Color mintCream = Color(0xFFE2EDEA);
  static const Color slate100 = ZaraiColors.chunaDeep;
  static const Color amber500 = ZaraiColors.sarson;
  static const Color orangeAccent = Color(0xFFF5A623);
  static const Color ivory = ZaraiColors.chuna;
  static const Color whiteSmoke = ZaraiColors.chuna;
  static const Color floralWhite = ZaraiColors.chuna;
  static const Color snow = ZaraiColors.surface;
  static const Color slate50 = ZaraiColors.surface;
  static const Color red50 = ZaraiColors.blightSoft;
  static const Color orange50 = Color(0xFFFBEBD6);
  static const Color infoColor = ZaraiColors.rain;
  static const Color labelColor = Color(0xFF3AD942);
  static const Color primaryColor = ZaraiColors.nehar;
  static const Color primaryDark = ZaraiColors.neharDeep;
  static const Color primaryLight = Color(0xFF2B6B66);
  static const Color roboticblueColor = Color(0xFF52A6F6);
  static const Color secondaryColor = Color(0xFF2B6B66);
  static const Color secondaryLight = Color(0xFF6E9C95);
  static const Color shadowColor = Color(0x1F000000);
  static const Color soilBrown = ZaraiColors.matti;
  static const Color successColor = ZaraiColors.healthy;
  static const Color sunYellow = ZaraiColors.sarson;
  static const Color surfaceColor = ZaraiColors.surface;
  static const Color textHint = Color(0xFF97A39F);
  static const Color textPrimary = ZaraiColors.ink;
  static const Color textSecondary = Color(0xFF5E6B68);
  static const Color warningColor = Color(0xFFFFC107);
  static const Color waterBlue = ZaraiColors.rain;

  // Material Colors
  static const Color matBlack = Colors.black;
  static const Color matBlack87 = Colors.black87;
  static const Color matBlue = Colors.blue;
  static const Color matBrown = Colors.brown;
  static const Color matDeeppurple = Colors.deepPurple;
  static const Color matGreen = Colors.green;
  static final Color matGreen600 = Colors.green.shade600;
  static final Color matGreen700 = Colors.green.shade700;
  static final Color matGreenaccent100 = Colors.greenAccent.shade100;
  static const Color matGrey = Colors.grey;
  static final Color matGrey100 = Colors.grey.shade100;
  static final Color matGrey200 = Colors.grey.shade200;
  static final Color matGrey300 = Colors.grey.shade300;
  static final Color matGrey400 = Colors.grey.shade400;
  static final Color matGrey500 = Colors.grey.shade500;
  static final Color matGrey600 = Colors.grey.shade600;
  static final Color matGrey700 = Colors.grey.shade700;
  static final Color matOrange700 = Colors.orange.shade700;
  static const Color matRed = Colors.red;
  static final Color matRed400 = Colors.red.shade400;
  static const Color matTransparent = Colors.transparent;
  static const Color matWhite = Colors.white;
}

class ZaraiFonts {
  ZaraiFonts._();

  static const String urdu = 'Gulzar';
  static const String text = 'HankenGrotesk';
  static const String figures = 'BigShoulders';

  /// Arabic-script glyphs fall through to Nastaliq.
  static const List<String> textFallback = [urdu];
}

/// Corners vary with what a shape is: boards and panels are nearly square
/// like painted signboards, things you press are round.
class ZaraiRadius {
  ZaraiRadius._();

  static const double card     = 6.0;
  static const double button   = 28.0;
  static const double input    = 10.0;
  static const double chip     = 20.0;
  static const double modal    = 18.0;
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

  static const TextStyle _base = TextStyle(
    fontFamily: ZaraiFonts.text,
    fontFamilyFallback: ZaraiFonts.textFallback,
    color: ZaraiColors.ink,
  );

  // Display sizes follow a 1.2 ratio from 16: 16, 19, 23, 28, 33.
  static final TextStyle displayLarge = _base.copyWith(
    fontSize: 33,
    fontWeight: FontWeight.w700,
    height: 1.2,
    letterSpacing: -0.6,
  );

  static final TextStyle displayMedium = _base.copyWith(
    fontSize: 28,
    fontWeight: FontWeight.w700,
    height: 1.25,
    letterSpacing: -0.4,
  );

  static final TextStyle headingLarge = _base.copyWith(
    fontSize: 23,
    fontWeight: FontWeight.w700,
    height: 1.3,
    letterSpacing: -0.2,
  );

  static final TextStyle headingMedium = _base.copyWith(
    fontSize: 19,
    fontWeight: FontWeight.w600,
    height: 1.35,
  );

  static final TextStyle headingSmall = _base.copyWith(
    fontSize: 16,
    fontWeight: FontWeight.w600,
    height: 1.45,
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
    fontWeight: FontWeight.w600,
    height: 1.4,
  );

  static final TextStyle labelMedium = _base.copyWith(
    fontSize: 12,
    fontWeight: FontWeight.w500,
    height: 1.4,
  );

  static final TextStyle buttonText = _base.copyWith(
    fontSize: 16,
    fontWeight: FontWeight.w600,
    height: 1.2,
  );

  static final TextStyle caption = _base.copyWith(
    fontSize: 12,
    fontWeight: FontWeight.w400,
    color: ZaraiColors.matti,
    height: 1.4,
  );

  /// Condensed figures: prices, temperatures, counts.
  static const TextStyle figure = TextStyle(
    fontFamily: ZaraiFonts.figures,
    fontWeight: FontWeight.w800,
    height: 1.0,
    letterSpacing: 0.2,
    fontFeatures: [FontFeature.tabularFigures()],
  );

  // Urdu text style (Nastaliq). Kept for screens that set Urdu explicitly.
  static const TextStyle urduBase = TextStyle(
    fontFamily: ZaraiFonts.urdu,
    color: ZaraiColors.ink,
  );

  static final TextStyle urduLarge = urduBase.copyWith(
    fontSize: 20,
    height: 1.9,
  );

  static final TextStyle urduMedium = urduBase.copyWith(
    fontSize: 16,
    height: 1.9,
  );

  static final TextStyle urduSmall = urduBase.copyWith(
    fontSize: 14,
    height: 1.9,
  );
}

final _shape = RoundedRectangleBorder(
  borderRadius: BorderRadius.circular(ZaraiRadius.button),
);

OutlineInputBorder _inputBorder(Color c, [double w = 1]) => OutlineInputBorder(
      borderRadius: BorderRadius.circular(ZaraiRadius.input),
      borderSide: BorderSide(color: c, width: w),
    );

ThemeData zaraiLightTheme = ThemeData(
  useMaterial3: true,
  scaffoldBackgroundColor: ZaraiColors.chuna,
  colorScheme: const ColorScheme(
    brightness: Brightness.light,
    primary:              ZaraiColors.nehar,
    onPrimary:            Colors.white,
    primaryContainer:     ZaraiColors.neharSoft,
    onPrimaryContainer:   ZaraiColors.neharDeep,
    secondary:            ZaraiColors.sarson,
    onSecondary:          ZaraiColors.sarsonInk,
    secondaryContainer:   ZaraiColors.neharSoft,
    onSecondaryContainer: ZaraiColors.neharDeep,
    tertiary:             ZaraiColors.matti,
    onTertiary:           Colors.white,
    surface:              ZaraiColors.surface,
    onSurface:            ZaraiColors.ink,
    onSurfaceVariant:     ZaraiColors.matti,
    surfaceContainerLowest:  Colors.white,
    surfaceContainerLow:     ZaraiColors.surface,
    surfaceContainer:        ZaraiColors.surface,
    surfaceContainerHigh:    ZaraiColors.chunaDeep,
    surfaceContainerHighest: ZaraiColors.chunaDeep,
    error:                ZaraiColors.blight,
    onError:              Colors.white,
    outline:              ZaraiColors.rule,
    outlineVariant:       ZaraiColors.rule,
  ),

  // Typography: Latin in Hanken Grotesk, Urdu falls back to Gulzar Nastaliq.
  fontFamily: ZaraiFonts.text,
  fontFamilyFallback: ZaraiFonts.textFallback,
  textTheme: TextTheme(
    displayLarge:   ZaraiTextStyles.displayLarge,
    displayMedium:  ZaraiTextStyles.displayMedium,
    headlineLarge:  ZaraiTextStyles.headingLarge,
    headlineMedium: ZaraiTextStyles.headingMedium,
    headlineSmall:  ZaraiTextStyles.headingSmall,
    titleLarge:     ZaraiTextStyles.headingMedium,
    titleMedium:    ZaraiTextStyles.headingSmall,
    titleSmall:     ZaraiTextStyles.labelLarge,
    bodyLarge:      ZaraiTextStyles.bodyLarge,
    bodyMedium:     ZaraiTextStyles.bodyMedium,
    bodySmall:      ZaraiTextStyles.bodySmall,
    labelLarge:     ZaraiTextStyles.labelLarge,
    labelMedium:    ZaraiTextStyles.labelMedium,
    labelSmall:     ZaraiTextStyles.caption,
  ),

  appBarTheme: AppBarTheme(
    backgroundColor: ZaraiColors.chuna,
    foregroundColor: ZaraiColors.ink,
    surfaceTintColor: Colors.transparent,
    elevation: 0,
    scrolledUnderElevation: 0,
    titleTextStyle: ZaraiTextStyles.headingMedium,
    iconTheme: const IconThemeData(color: ZaraiColors.ink, size: 22),
    centerTitle: false,
  ),

  elevatedButtonTheme: ElevatedButtonThemeData(
    style: ElevatedButton.styleFrom(
      backgroundColor: ZaraiColors.nehar,
      foregroundColor: Colors.white,
      disabledBackgroundColor: ZaraiColors.chunaDeep,
      disabledForegroundColor: AppColors.textHint,
      elevation: 0,
      minimumSize: const Size(64, 54),
      padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 14),
      shape: _shape,
      textStyle: ZaraiTextStyles.buttonText,
    ),
  ),

  filledButtonTheme: FilledButtonThemeData(
    style: FilledButton.styleFrom(
      backgroundColor: ZaraiColors.nehar,
      foregroundColor: Colors.white,
      minimumSize: const Size(64, 54),
      shape: _shape,
      textStyle: ZaraiTextStyles.buttonText,
    ),
  ),

  outlinedButtonTheme: OutlinedButtonThemeData(
    style: OutlinedButton.styleFrom(
      foregroundColor: ZaraiColors.nehar,
      side: const BorderSide(color: ZaraiColors.nehar, width: 1.5),
      minimumSize: const Size(64, 54),
      padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 14),
      shape: _shape,
      textStyle: ZaraiTextStyles.buttonText,
    ),
  ),

  textButtonTheme: TextButtonThemeData(
    style: TextButton.styleFrom(
      foregroundColor: ZaraiColors.nehar,
      textStyle: ZaraiTextStyles.labelLarge,
    ),
  ),

  floatingActionButtonTheme: const FloatingActionButtonThemeData(
    backgroundColor: ZaraiColors.sarson,
    foregroundColor: ZaraiColors.sarsonInk,
    elevation: 0,
    highlightElevation: 0,
    shape: CircleBorder(),
  ),

  inputDecorationTheme: InputDecorationTheme(
    filled: true,
    fillColor: Colors.white,
    contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
    hintStyle: ZaraiTextStyles.bodyMedium.copyWith(color: AppColors.textHint),
    labelStyle: ZaraiTextStyles.labelMedium.copyWith(color: ZaraiColors.matti),
    floatingLabelStyle: ZaraiTextStyles.labelMedium.copyWith(color: ZaraiColors.nehar),
    border: _inputBorder(ZaraiColors.rule),
    enabledBorder: _inputBorder(ZaraiColors.rule),
    focusedBorder: _inputBorder(ZaraiColors.nehar, 2),
    errorBorder: _inputBorder(ZaraiColors.blight),
    focusedErrorBorder: _inputBorder(ZaraiColors.blight, 2),
  ),

  cardTheme: CardThemeData(
    color: ZaraiColors.surface,
    elevation: 0,
    shadowColor: Colors.transparent,
    surfaceTintColor: Colors.transparent,
    shape: RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(ZaraiRadius.card),
      side: const BorderSide(color: ZaraiColors.rule, width: 1),
    ),
    margin: EdgeInsets.zero,
  ),

  chipTheme: ChipThemeData(
    backgroundColor: ZaraiColors.surface,
    selectedColor: ZaraiColors.neharSoft,
    labelStyle: ZaraiTextStyles.labelMedium,
    side: const BorderSide(color: ZaraiColors.rule),
    shape: RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(ZaraiRadius.chip),
    ),
    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
  ),

  dividerTheme: const DividerThemeData(
    color: ZaraiColors.rule,
    thickness: 1,
    space: 1,
  ),

  bottomNavigationBarTheme: const BottomNavigationBarThemeData(
    backgroundColor: ZaraiColors.surface,
    selectedItemColor: ZaraiColors.nehar,
    unselectedItemColor: Color(0xFF5E6B68),
    selectedLabelStyle: TextStyle(fontSize: 12, fontWeight: FontWeight.w600),
    unselectedLabelStyle: TextStyle(fontSize: 12, fontWeight: FontWeight.w400),
    elevation: 0,
    type: BottomNavigationBarType.fixed,
    showUnselectedLabels: true,
  ),

  tabBarTheme: const TabBarThemeData(
    labelColor: ZaraiColors.nehar,
    unselectedLabelColor: Color(0xFF5E6B68),
    indicatorColor: ZaraiColors.nehar,
    dividerColor: ZaraiColors.rule,
  ),

  bottomSheetTheme: const BottomSheetThemeData(
    backgroundColor: ZaraiColors.surface,
    surfaceTintColor: Colors.transparent,
    shape: RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(ZaraiRadius.modal)),
    ),
  ),

  dialogTheme: DialogThemeData(
    backgroundColor: ZaraiColors.surface,
    surfaceTintColor: Colors.transparent,
    shape: RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(ZaraiRadius.modal),
    ),
  ),

  snackBarTheme: SnackBarThemeData(
    backgroundColor: ZaraiColors.neharDeep,
    contentTextStyle: ZaraiTextStyles.bodyMedium.copyWith(color: Colors.white),
    actionTextColor: ZaraiColors.sarson,
    shape: RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(ZaraiRadius.card),
    ),
    behavior: SnackBarBehavior.floating,
  ),

  progressIndicatorTheme: const ProgressIndicatorThemeData(
    color: ZaraiColors.nehar,
    linearTrackColor: ZaraiColors.neharSoft,
  ),
);
