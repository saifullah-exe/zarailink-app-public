import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';


/// ZaraiLink app theme
class AppTheme {
  static ThemeData get lightTheme => zaraiLightTheme;

  static ThemeData get darkTheme {
    return ThemeData(
      useMaterial3: true,
      colorSchemeSeed: AppColors.green800,
      brightness: Brightness.dark,
    );
  }
}

class AppColors {
  // Hex Colors
  static const Color accentColor = Color(0xFFFFA500);
  static const Color accentDark = Color(0xFFCC8400);
  static const Color accentLight = Color(0xFFFFB84D);
  static const Color backgroundColor = Color(0xFFFAFAFA);
  static const Color borderColor = Color(0xFFE0E0E0);
  static const Color borderDark = Color(0xFFCCCCCC);
  static const Color borderLight = Color(0xFFF5F5F5);
  static const Color buttonbg = Color(0xFF218A17);
  static const Color cropGreen = Color(0xFF388E3C);
  static const Color dividerColor = Color(0xFFEEEEEE);
  static const Color errorColor = Color(0xFFE53935);
  static const Color gray500 = Color(0xFF9E9E9E);
  static const Color gray700 = Color(0xFF616161);
  static const Color gray800 = Color(0xFF424242);
  static const Color veryDarkGreen = Color(0xFF0D3E2A);
  static const Color blue800 = Color(0xFF1565C0);
  static const Color almostBlack = Color(0xFF1A1A1A);
  static const Color deepGreen = Color(0xFF1B3A2D);
  static const Color forestGreen = Color(0xFF1B4332);
  static const Color pineGreen = Color(0xFF1E4D2B);
  static const Color seaGreen = Color(0xFF2D6A4F);
  static const Color green800 = Color(0xFF2E7D32);
  static const Color slate700 = Color(0xFF374151);
  static const Color mutedGreen = Color(0xFF5C8A6B);
  static const Color slate500 = Color(0xFF6B7280);
  static const Color slate400 = Color(0xFF9CA3AF);
  static const Color lightMint = Color(0xFFB2D8C4);
  static const Color red800 = Color(0xFFC62828);
  static const Color slate300 = Color(0xFFD1D5DB);
  static const Color platinum = Color(0xFFE4E4E4);
  static const Color slate200 = Color(0xFFE5E7EB);
  static const Color orange800 = Color(0xFFE65100);
  static const Color green50 = Color(0xFFE8F5E9);
  static const Color wheat = Color(0xFFEDD9B8);
  static const Color bone = Color(0xFFF0EDE6);
  static const Color mintCream = Color(0xFFF0F7F3);
  static const Color slate100 = Color(0xFFF3F4F6);
  static const Color amber500 = Color(0xFFF59E0B);
  static const Color orangeAccent = Color(0xFFF5A623);
  static const Color ivory = Color(0xFFF5F5F0);
  static const Color whiteSmoke = Color(0xFFF6F6F6);
  static const Color floralWhite = Color(0xFFF9F9F6);
  static const Color snow = Color(0xFFF9FAF8);
  static const Color slate50 = Color(0xFFF9FAFB);
  static const Color red50 = Color(0xFFFFEBEE);
  static const Color orange50 = Color(0xFFFFF3E0);
  static const Color infoColor = Color(0xFF2196F3);
  static const Color labelColor = Color(0xFF3AD942);
  static const Color primaryColor = Color(0xFF2D5016);
  static const Color primaryDark = Color(0xFF1A3009);
  static const Color primaryLight = Color(0xFF4A7C1E);
  static const Color roboticblueColor = Color(0xFF52A6F6);
  static const Color secondaryColor = Color(0xFF6C9B2E);
  static const Color secondaryLight = Color(0xFF8AB85C);
  static const Color shadowColor = Color(0x1F000000);
  static const Color soilBrown = Color(0xFF795548);
  static const Color successColor = Color(0xFF4CAF50);
  static const Color sunYellow = Color(0xFFFBC02D);
  static const Color surfaceColor = Color(0xFFFFFFFF);
  static const Color textHint = Color(0xFFBDBDBD);
  static const Color textPrimary = Color(0xFF212121);
  static const Color textSecondary = Color(0xFF757575);
  static const Color warningColor = Color(0xFFFFC107);
  static const Color waterBlue = Color(0xFF1976D2);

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
    color: AppColors.textPrimary,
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
    color: AppColors.textSecondary,
    height: 1.4,
  );

  // Urdu text style (Noto Nastaliq Urdu)
  static final TextStyle urduBase = GoogleFonts.notoNastaliqUrdu(
    color: AppColors.textPrimary,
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
  scaffoldBackgroundColor: AppColors.backgroundColor,
  colorScheme: const ColorScheme(
    brightness: Brightness.light,
    primary:              AppColors.primaryColor,
    onPrimary:            AppColors.matWhite,
    primaryContainer:     AppColors.green50,
    onPrimaryContainer:   AppColors.primaryDark,
    secondary:            AppColors.secondaryColor,
    onSecondary:          AppColors.matWhite,
    secondaryContainer:   AppColors.green50,
    onSecondaryContainer: AppColors.primaryDark,
    surface:              AppColors.surfaceColor,
    onSurface:            AppColors.textPrimary,
    error:                AppColors.errorColor,
    onError:              AppColors.matWhite,
    outline:              AppColors.dividerColor,
    outlineVariant:       AppColors.slate200,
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
    backgroundColor: AppColors.surfaceColor,
    foregroundColor: AppColors.textPrimary,
    elevation: 0,
    scrolledUnderElevation: 1,
    shadowColor: AppColors.dividerColor,
    titleTextStyle: ZaraiTextStyles.headingMedium,
    iconTheme: const IconThemeData(color: AppColors.textPrimary, size: 22),
    centerTitle: false,
  ),

  // ElevatedButton (Primary)
  elevatedButtonTheme: ElevatedButtonThemeData(
    style: ElevatedButton.styleFrom(
      backgroundColor: AppColors.primaryColor,
      foregroundColor: AppColors.matWhite,
      disabledBackgroundColor: AppColors.slate200,
      disabledForegroundColor: AppColors.textHint,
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
      foregroundColor: AppColors.primaryColor,
      side: const BorderSide(color: AppColors.primaryColor, width: 1.5),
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
      foregroundColor: AppColors.primaryColor,
      textStyle: ZaraiTextStyles.labelLarge.copyWith(
        decoration: TextDecoration.underline,
        decorationColor: AppColors.primaryColor,
      ),
    ),
  ),

  // Input fields
  inputDecorationTheme: InputDecorationTheme(
    filled: true,
    fillColor: AppColors.surfaceColor,
    contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
    hintStyle: ZaraiTextStyles.bodyMedium.copyWith(color: AppColors.textHint),
    labelStyle: ZaraiTextStyles.labelMedium.copyWith(color: AppColors.textSecondary),
    floatingLabelStyle: ZaraiTextStyles.labelMedium.copyWith(color: AppColors.primaryColor),
    border: OutlineInputBorder(
      borderRadius: BorderRadius.circular(ZaraiRadius.input),
      borderSide: const BorderSide(color: AppColors.dividerColor, width: 1),
    ),
    enabledBorder: OutlineInputBorder(
      borderRadius: BorderRadius.circular(ZaraiRadius.input),
      borderSide: const BorderSide(color: AppColors.dividerColor, width: 1),
    ),
    focusedBorder: OutlineInputBorder(
      borderRadius: BorderRadius.circular(ZaraiRadius.input),
      borderSide: const BorderSide(color: AppColors.primaryColor, width: 1.5),
    ),
    errorBorder: OutlineInputBorder(
      borderRadius: BorderRadius.circular(ZaraiRadius.input),
      borderSide: const BorderSide(color: AppColors.errorColor, width: 1),
    ),
    focusedErrorBorder: OutlineInputBorder(
      borderRadius: BorderRadius.circular(ZaraiRadius.input),
      borderSide: const BorderSide(color: AppColors.errorColor, width: 1.5),
    ),
  ),

  // Card
  cardTheme: CardThemeData(
    color: AppColors.surfaceColor,
    elevation: 0,
    shadowColor: Colors.transparent,
    shape: RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(ZaraiRadius.card),
      side: const BorderSide(color: AppColors.dividerColor, width: 1),
    ),
    margin: EdgeInsets.zero,
  ),

  // Chip
  chipTheme: ChipThemeData(
    backgroundColor: AppColors.slate100,
    selectedColor: AppColors.green50,
    labelStyle: ZaraiTextStyles.labelMedium,
    side: const BorderSide(color: AppColors.dividerColor),
    shape: RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(ZaraiRadius.chip),
    ),
    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
  ),

  // Divider
  dividerTheme: const DividerThemeData(
    color: AppColors.dividerColor,
    thickness: 1,
    space: 1,
  ),

  // BottomNavigationBar
  bottomNavigationBarTheme: const BottomNavigationBarThemeData(
    backgroundColor: AppColors.surfaceColor,
    selectedItemColor: AppColors.primaryColor,
    unselectedItemColor: AppColors.textSecondary,
    selectedLabelStyle: TextStyle(fontSize: 11, fontWeight: FontWeight.w600),
    unselectedLabelStyle: TextStyle(fontSize: 11, fontWeight: FontWeight.w400),
    elevation: 8,
    type: BottomNavigationBarType.fixed,
    showUnselectedLabels: true,
  ),

  // SnackBar
  snackBarTheme: SnackBarThemeData(
    backgroundColor: AppColors.primaryDark,
    contentTextStyle: ZaraiTextStyles.bodyMedium.copyWith(
      color: AppColors.matWhite,
    ),
    shape: RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(ZaraiRadius.button),
    ),
    behavior: SnackBarBehavior.floating,
  ),

  // ProgressIndicator
  progressIndicatorTheme: const ProgressIndicatorThemeData(
    color: AppColors.primaryColor,
    linearTrackColor: AppColors.green50,
  ),
);
