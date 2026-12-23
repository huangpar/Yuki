import 'package:flutter/material.dart';

/// JobsNow Design System - Themeable
/// All colors, spacing, and typography in one place
/// Easy to rebrand by changing these values

class AppColors {
  // The brand palette: forest, sage, pale sage, cream, charcoal
  static const Color forest = Color(0xFF244B3A);
  static const Color sage = Color(0xFF6F9275);
  static const Color paleSage = Color(0xFFE8EDE5);
  static const Color cream = Color(0xFFF8F6EF);
  static const Color charcoal = Color(0xFF303B35);

  // Primary brand color
  static const Color primary = forest;
  static const Color primaryLight = sage;
  static const Color primaryDark = charcoal;

  // Secondary color (avatars, map pins)
  static const Color secondary = sage;
  static const Color secondaryLight = sage;
  static const Color secondaryDark = forest;

  // Accent color (waiting/new states and rating stars). Deliberately outside the
  // palette: a muted terracotta, so "waiting" doesn't look like "accepted".
  static const Color accent = Color(0xFFA4582B);
  static const Color accentLight = Color(0xFFD29A74);
  static const Color accentDark = Color(0xFF8F4A22);

  // Neutral colors
  static const Color background = paleSage;
  static const Color surface = cream;
  static const Color error = Color(0xFFD32F2F);
  static const Color warning = Color(0xFFFBC02D);
  static const Color success = forest;

  // Text colors (the greys are tints of charcoal)
  static const Color textPrimary = charcoal;
  static const Color textSecondary = Color(0xFF5C665F);
  static const Color textHint = Color(0xFFA3ABA4);
  static const Color textInverse = cream;

  // Borders and dividers
  static const Color border = Color(0xFFCFD8CC);
  static const Color divider = Color(0xFFDCE3D9);

  // Shadows
  static const Color shadowLight = Color(0x0D000000);
  static const Color shadowMedium = Color(0x1A000000);
}

class AppSpacing {
  // Spacing scale
  static const double xs = 4;
  static const double sm = 8;
  static const double md = 16;
  static const double lg = 24;
  static const double xl = 32;
  static const double xxl = 48;

  // Common padding/margin
  static const EdgeInsets paddingXs = EdgeInsets.all(xs);
  static const EdgeInsets paddingSm = EdgeInsets.all(sm);
  static const EdgeInsets paddingMd = EdgeInsets.all(md);
  static const EdgeInsets paddingLg = EdgeInsets.all(lg);

  static const EdgeInsets paddingHorizontalMd = EdgeInsets.symmetric(horizontal: md);
  static const EdgeInsets paddingVerticalMd = EdgeInsets.symmetric(vertical: md);
}

class AppTypography {
  // Font family. Loaded at startup by brand_fonts.dart; falls back to the platform font until then.
  static const String fontFamily = 'Museo Sans';

  // Pick from the weights the font kit actually has (Museo Sans: 100, 300, 500, 700, 900);
  // anything else gets swapped for the nearest one.
  static const FontWeight headingWeight = FontWeight.w700;
  static const FontWeight bodyWeight = FontWeight.w300;
  static const FontWeight buttonWeight = FontWeight.w500;

  // Heading styles
  static const TextStyle h1 = TextStyle(
    fontFamily: fontFamily,
    fontSize: 32,
    fontWeight: headingWeight,
    color: AppColors.textPrimary,
  );

  static const TextStyle h2 = TextStyle(
    fontFamily: fontFamily,
    fontSize: 24,
    fontWeight: headingWeight,
    color: AppColors.textPrimary,
  );

  static const TextStyle h3 = TextStyle(
    fontFamily: fontFamily,
    fontSize: 20,
    fontWeight: headingWeight,
    color: AppColors.textPrimary,
  );

  // Body styles
  static const TextStyle bodyLarge = TextStyle(
    fontFamily: fontFamily,
    fontSize: 16,
    fontWeight: bodyWeight,
    color: AppColors.textPrimary,
  );

  static const TextStyle bodyMedium = TextStyle(
    fontFamily: fontFamily,
    fontSize: 14,
    fontWeight: bodyWeight,
    color: AppColors.textPrimary,
  );

  static const TextStyle bodySmall = TextStyle(
    fontFamily: fontFamily,
    fontSize: 12,
    fontWeight: bodyWeight,
    color: AppColors.textSecondary,
  );

  // Caption
  static const TextStyle caption = TextStyle(
    fontFamily: fontFamily,
    fontSize: 12,
    fontWeight: bodyWeight,
    color: AppColors.textSecondary,
  );

  // Button text
  static const TextStyle button = TextStyle(
    fontFamily: fontFamily,
    fontSize: 16,
    fontWeight: buttonWeight,
    color: AppColors.textInverse,
  );
}

class AppBorderRadius {
  static const double sm = 4;
  static const double md = 8;
  static const double lg = 12;
  static const double full = 999;
}

// Theme data for ThemeData
ThemeData get appTheme {
  return ThemeData(
    useMaterial3: true,
    fontFamily: AppTypography.fontFamily,
    // Built-in widgets (text fields, list tiles, snackbars, dialogs) read these,
    // so they match AppTypography's weights instead of Material's default 400.
    textTheme: const TextTheme(
      headlineLarge: TextStyle(fontWeight: AppTypography.headingWeight),
      headlineMedium: TextStyle(fontWeight: AppTypography.headingWeight),
      headlineSmall: TextStyle(fontWeight: AppTypography.headingWeight),
      titleLarge: TextStyle(fontWeight: AppTypography.headingWeight),
      bodyLarge: TextStyle(fontWeight: AppTypography.bodyWeight),
      bodyMedium: TextStyle(fontWeight: AppTypography.bodyWeight),
      bodySmall: TextStyle(fontWeight: AppTypography.bodyWeight),
    ),
    colorScheme: ColorScheme.light(
      primary: AppColors.primary,
      onPrimary: AppColors.textInverse,
      secondary: AppColors.secondary,
      error: AppColors.error,
      surface: AppColors.surface,
      onSurface: AppColors.textPrimary,
      background: AppColors.background,
    ),
    scaffoldBackgroundColor: AppColors.background,
    appBarTheme: AppBarTheme(
      // Same color as the page, including once content scrolls under it
      // (Material 3 would otherwise tint it).
      backgroundColor: AppColors.background,
      surfaceTintColor: Colors.transparent,
      foregroundColor: AppColors.textPrimary,
      elevation: 0,
      scrolledUnderElevation: 0,
      centerTitle: false,
    ),
    buttonTheme: ButtonThemeData(
      buttonColor: AppColors.primary,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(AppBorderRadius.md),
      ),
    ),
    elevatedButtonTheme: ElevatedButtonThemeData(
      style: ElevatedButton.styleFrom(
        backgroundColor: AppColors.primary,
        foregroundColor: AppColors.textInverse,
        padding: EdgeInsets.symmetric(
          horizontal: AppSpacing.lg,
          vertical: AppSpacing.md,
        ),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppBorderRadius.md),
        ),
        textStyle: AppTypography.button,
      ),
    ),
    outlinedButtonTheme: OutlinedButtonThemeData(
      style: OutlinedButton.styleFrom(
        foregroundColor: AppColors.primary,
        side: BorderSide(color: AppColors.primary),
        padding: EdgeInsets.symmetric(
          horizontal: AppSpacing.lg,
          vertical: AppSpacing.md,
        ),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppBorderRadius.md),
        ),
        textStyle: AppTypography.button,
      ),
    ),
  );
}
