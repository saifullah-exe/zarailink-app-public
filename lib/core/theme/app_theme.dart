import 'package:flutter/material.dart';

class ZaraiColors {
  ZaraiColors._();

  // Ground: near-white page, white cards, cool slate text.
  static const Color chuna = Color(0xFFF6F8FA); // page
  static const Color chunaDeep = Color(0xFFEEF2F5); // quiet fills
  static const Color surface = Color(0xFFFFFFFF); // cards
  // Emerald crop green: primary actions and structure.
  static const Color nehar = Color(0xFF0E8A5F);
  static const Color neharDeep = Color(0xFF0A5C40);
  static const Color neharSoft = Color(0xFFDDF5EA);
  static const Color board = Color(0xFF073B2B); // mandi board
  static const Color sarson = Color(0xFFF5A524); // marigold
  static const Color sarsonInk = Color(0xFF3A2600);
  static const Color ink = Color(0xFF101828);
  static const Color matti = Color(0xFF5B6474); // secondary text
  static const Color rule = Color(0xFFE4E7EC);
  static const Color blight = Color(0xFFD92D20);
  static const Color blightSoft = Color(0xFFFEE4E2);
  static const Color healthy = Color(0xFF039855);
  static const Color rain = Color(0xFF2E90FA);
  // Farm accents.
  static const Color leaf = Color(0xFF12B76A);
  static const Color soil = Color(0xFFA15C38);
  static const Color harvest = Color(0xFFF2711C);
  static const Color sky = Color(0xFF2E90FA);
  static const Color wheat = Color(0xFFE0A91C);
  static const Color berry = Color(0xFFD6336C);
  static const Color selectedTint = Color(0xFFECFDF3);
  // Leaf-link logo on the board green (splash, app icon).
  static const Color logoLeaf = Color(0xFF32D583);
  static const Color logoMint = Color(0xFFA6F4C5);
}

/// ZaraiLink app theme
class AppTheme {
  static ThemeData get lightTheme => zaraiLightTheme;

  /// Light theme for Urdu: Gulzar Nastaliq needs taller lines than Latin
  /// and no letter-spacing (tracking breaks the joined letters apart).
  static final ThemeData urduTheme = () {
    TextStyle? nastaliq(TextStyle? s) {
      if (s == null) return null;
      final h = s.height ?? 1.0;
      return s.copyWith(letterSpacing: 0, height: h < 1.6 ? 1.6 : h);
    }

    final t = zaraiLightTheme.textTheme;
    return zaraiLightTheme.copyWith(
      textTheme: TextTheme(
        displayLarge: nastaliq(t.displayLarge),
        displayMedium: nastaliq(t.displayMedium),
        displaySmall: nastaliq(t.displaySmall),
        headlineLarge: nastaliq(t.headlineLarge),
        headlineMedium: nastaliq(t.headlineMedium),
        headlineSmall: nastaliq(t.headlineSmall),
        titleLarge: nastaliq(t.titleLarge),
        titleMedium: nastaliq(t.titleMedium),
        titleSmall: nastaliq(t.titleSmall),
        bodyLarge: nastaliq(t.bodyLarge),
        bodyMedium: nastaliq(t.bodyMedium),
        bodySmall: nastaliq(t.bodySmall),
        labelLarge: nastaliq(t.labelLarge),
        labelMedium: nastaliq(t.labelMedium),
        labelSmall: nastaliq(t.labelSmall),
      ),
      appBarTheme: zaraiLightTheme.appBarTheme.copyWith(
        titleTextStyle: nastaliq(zaraiLightTheme.appBarTheme.titleTextStyle),
      ),
    );
  }();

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

class AppColors {
  // Hex Colors
  static const Color accentColor = Color(0xFFFFA500);
  static const Color accentDark = Color(0xFFCC8400);
  static const Color accentLight = Color(0xFFFFB84D);
  static const Color backgroundColor = ZaraiColors.chuna;
  static const Color borderColor = ZaraiColors.rule;
  static const Color borderDark = Color(0xFFD0D5DD);
  static const Color borderLight = ZaraiColors.chunaDeep;
  static const Color buttonbg = ZaraiColors.nehar;
  static const Color cropGreen = ZaraiColors.healthy;
  static const Color dividerColor = ZaraiColors.rule;
  static const Color errorColor = ZaraiColors.blight;
  static const Color gray500 = Color(0xFF98A2B3);
  static const Color gray700 = Color(0xFF475467);
  static const Color gray800 = Color(0xFF344054);
  static const Color veryDarkGreen = ZaraiColors.neharDeep;
  static const Color blue800 = Color(0xFF1565C0);
  static const Color almostBlack = ZaraiColors.ink;
  static const Color deepGreen = ZaraiColors.nehar;
  static const Color forestGreen = ZaraiColors.nehar;
  static const Color pineGreen = ZaraiColors.nehar;
  static const Color seaGreen = Color(0xFF0E8A5F);
  static const Color green800 = ZaraiColors.healthy;
  static const Color slate700 = Color(0xFF344054);
  static const Color mutedGreen = Color(0xFF32D583);
  static const Color slate500 = Color(0xFF667085);
  static const Color slate400 = Color(0xFF98A2B3);
  static const Color lightMint = Color(0xFFA6F4C5);
  static const Color red800 = ZaraiColors.blight;
  static const Color slate300 = Color(0xFFD0D5DD);
  static const Color platinum = ZaraiColors.chunaDeep;
  static const Color slate200 = ZaraiColors.rule;
  static const Color orange800 = Color(0xFFB25A0B);
  static const Color green50 = ZaraiColors.neharSoft;
  static const Color wheat = Color(0xFFEDD9B8);
  static const Color bone = ZaraiColors.chunaDeep;
  static const Color mintCream = Color(0xFFECFDF3);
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
  static const Color primaryLight = Color(0xFF12B76A);
  static const Color roboticblueColor = Color(0xFF52A6F6);
  static const Color secondaryColor = Color(0xFF12B76A);
  static const Color secondaryLight = Color(0xFF6CE9A6);
  static const Color shadowColor = Color(0x1F000000);
  static const Color soilBrown = ZaraiColors.matti;
  static const Color successColor = ZaraiColors.healthy;
  static const Color sunYellow = ZaraiColors.sarson;
  static const Color surfaceColor = ZaraiColors.surface;
  static const Color textHint = Color(0xFF98A2B3);
  static const Color textPrimary = ZaraiColors.ink;
  static const Color textSecondary = Color(0xFF667085);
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

  static const double card     = 14.0;
  static const double button   = 28.0;
  static const double input    = 12.0;
  static const double chip     = 20.0;
  static const double modal    = 22.0;
  static const double small    = 8.0;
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
    unselectedItemColor: Color(0xFF667085),
    selectedLabelStyle: TextStyle(fontSize: 12, fontWeight: FontWeight.w600),
    unselectedLabelStyle: TextStyle(fontSize: 12, fontWeight: FontWeight.w400),
    elevation: 0,
    type: BottomNavigationBarType.fixed,
    showUnselectedLabels: true,
  ),

  tabBarTheme: const TabBarThemeData(
    labelColor: ZaraiColors.nehar,
    unselectedLabelColor: Color(0xFF667085),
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
