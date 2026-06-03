import 'package:flutter/material.dart';
import 'mei_colors.dart';
import 'mei_typography.dart';
import 'mei_spacing.dart';
import 'mei_radius.dart';

class MeiTheme {
  static ThemeData light = ThemeData(
    useMaterial3: true,
    fontFamily: MeiTextStyle.fontFamily,
    brightness: Brightness.light,
    scaffoldBackgroundColor: MeiLight.bgPage,
    colorScheme: ColorScheme.light(
      primary: MeiPrimary.v500,
      onPrimary: MeiLight.textInverse,
      primaryContainer: MeiPrimary.v100,
      onPrimaryContainer: MeiPrimary.v900,
      secondary: MeiBlue.v500,
      onSecondary: MeiLight.textInverse,
      secondaryContainer: MeiBlue.v100,
      onSecondaryContainer: MeiBlue.v900,
      tertiary: MeiPurple.v500,
      onTertiary: MeiLight.textInverse,
      tertiaryContainer: MeiPurple.v100,
      onTertiaryContainer: MeiPurple.v900,
      error: MeiSemantic.error,
      onError: MeiLight.textInverse,
      errorContainer: MeiSemantic.errorLight,
      onErrorContainer: MeiSemantic.errorDark,
      surface: MeiLight.bgSurface,
      onSurface: MeiLight.textPrimary,
      surfaceContainerHighest: MeiNeutral.v200,
      onSurfaceVariant: MeiLight.textSecondary,
      outline: MeiLight.borderDefault,
      outlineVariant: MeiNeutral.v200,
      inverseSurface: MeiNeutral.v900,
      onInverseSurface: MeiLight.textInverse,
      inversePrimary: MeiPrimary.v200,
      shadow: MeiNeutral.v900,
    ),
    appBarTheme: AppBarTheme(
      backgroundColor: MeiPrimary.v500,
      foregroundColor: MeiLight.textInverse,
      elevation: 0,
      centerTitle: true,
      titleTextStyle: MeiTextStyle.lg.copyWith(color: MeiLight.textInverse, fontWeight: MeiFontWeight.semibold),
    ),
    cardTheme: CardThemeData(
      elevation: 0,
      color: MeiLight.bgElevated,
      surfaceTintColor: Colors.transparent,
      shape: RoundedRectangleBorder(
        borderRadius: MeiRadius.lg,
        side: const BorderSide(color: _meiLightBorderDefault),
      ),
      shadowColor: MeiNeutral.v900.withValues(alpha: 0.06),
    ),
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: MeiLight.bgSurface,
      contentPadding: const EdgeInsets.symmetric(horizontal: MeiSpacing.lg, vertical: MeiSpacing.md),
      border: OutlineInputBorder(
        borderRadius: MeiRadius.lg,
        borderSide: const BorderSide(color: Color(0xFFE4E5EF)),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: MeiRadius.lg,
        borderSide: const BorderSide(color: Color(0xFFE4E5EF)),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: MeiRadius.lg,
        borderSide: const BorderSide(color: MeiPrimary.v500, width: 1.5),
      ),
      errorBorder: OutlineInputBorder(
        borderRadius: MeiRadius.lg,
        borderSide: const BorderSide(color: MeiSemantic.error),
      ),
      hintStyle: MeiTextStyle.base.copyWith(color: MeiLight.textTertiary),
      labelStyle: MeiTextStyle.base.copyWith(color: MeiLight.textSecondary),
    ),
    elevatedButtonTheme: ElevatedButtonThemeData(
      style: ElevatedButton.styleFrom(
        backgroundColor: MeiPrimary.v500,
        foregroundColor: MeiLight.textInverse,
        elevation: 0,
        padding: const EdgeInsets.symmetric(horizontal: MeiSpacing.xl, vertical: MeiSpacing.md),
        shape: RoundedRectangleBorder(borderRadius: MeiRadius.lg),
        textStyle: MeiTextStyle.base.copyWith(fontWeight: MeiFontWeight.semibold),
      ),
    ),
    textButtonTheme: TextButtonThemeData(
      style: TextButton.styleFrom(
        foregroundColor: MeiLight.textLink,
        padding: const EdgeInsets.symmetric(horizontal: MeiSpacing.md, vertical: MeiSpacing.sm),
      ),
    ),
    iconTheme: const IconThemeData(color: Color(0xFF5E5F6B)),
    dividerTheme: const DividerThemeData(color: Color(0xFFE4E5EF), thickness: 1, space: 1),
    dialogTheme: DialogThemeData(
      shape: RoundedRectangleBorder(borderRadius: MeiRadius.xl),
      titleTextStyle: MeiTextStyle.h4.copyWith(color: MeiLight.textPrimary),
    ),
    bottomSheetTheme: BottomSheetThemeData(
      shape: RoundedRectangleBorder(
        borderRadius: MeiRadius.only(topLeft: 24, topRight: 24),
      ),
      backgroundColor: MeiLight.bgElevated,
      surfaceTintColor: Colors.transparent,
    ),
    snackBarTheme: SnackBarThemeData(
      behavior: SnackBarBehavior.floating,
      shape: RoundedRectangleBorder(borderRadius: MeiRadius.md),
      backgroundColor: MeiNeutral.v800,
      contentTextStyle: MeiTextStyle.base.copyWith(color: MeiLight.textInverse),
    ),
  );

  static ThemeData dark = ThemeData(
    useMaterial3: true,
    fontFamily: MeiTextStyle.fontFamily,
    brightness: Brightness.dark,
    scaffoldBackgroundColor: MeiDark.bgPage,
    colorScheme: ColorScheme.dark(
      primary: MeiPrimary.v400,
      onPrimary: MeiDark.textInverse,
      primaryContainer: MeiPrimary.v800,
      onPrimaryContainer: MeiPrimary.v200,
      secondary: MeiBlue.v400,
      onSecondary: MeiDark.textInverse,
      secondaryContainer: MeiBlue.v800,
      onSecondaryContainer: MeiBlue.v200,
      tertiary: MeiPurple.v400,
      onTertiary: MeiDark.textInverse,
      tertiaryContainer: MeiPurple.v800,
      onTertiaryContainer: MeiPurple.v200,
      error: MeiSemantic.error,
      onError: MeiDark.textInverse,
      errorContainer: MeiSemantic.errorDark,
      onErrorContainer: MeiSemantic.errorLight,
      surface: MeiDark.bgSurface,
      onSurface: MeiDark.textPrimary,
      surfaceContainerHighest: MeiNeutral.v700,
      onSurfaceVariant: MeiDark.textSecondary,
      outline: MeiDark.borderDefault,
      outlineVariant: MeiNeutral.v700,
      inverseSurface: MeiNeutral.v50,
      onInverseSurface: MeiDark.textInverse,
      inversePrimary: MeiPrimary.v300,
      shadow: Colors.black,
    ),
    appBarTheme: AppBarTheme(
      backgroundColor: MeiDark.bgSurface,
      foregroundColor: MeiDark.textPrimary,
      elevation: 0,
      centerTitle: true,
      titleTextStyle: MeiTextStyle.lg.copyWith(color: MeiDark.textPrimary, fontWeight: MeiFontWeight.semibold),
    ),
    cardTheme: CardThemeData(
      elevation: 0,
      color: MeiDark.bgElevated,
      surfaceTintColor: Colors.transparent,
      shape: RoundedRectangleBorder(
        borderRadius: MeiRadius.lg,
        side: const BorderSide(color: _meiDarkBorderDefault),
      ),
      shadowColor: Colors.black.withValues(alpha: 0.30),
    ),
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: MeiDark.bgSurface,
      contentPadding: const EdgeInsets.symmetric(horizontal: MeiSpacing.lg, vertical: MeiSpacing.md),
      border: OutlineInputBorder(
        borderRadius: MeiRadius.lg,
        borderSide: const BorderSide(color: Color(0xFF2A2B38)),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: MeiRadius.lg,
        borderSide: const BorderSide(color: Color(0xFF2A2B38)),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: MeiRadius.lg,
        borderSide: const BorderSide(color: MeiPrimary.v400, width: 1.5),
      ),
      errorBorder: OutlineInputBorder(
        borderRadius: MeiRadius.lg,
        borderSide: const BorderSide(color: MeiSemantic.error),
      ),
      hintStyle: MeiTextStyle.base.copyWith(color: MeiDark.textTertiary),
      labelStyle: MeiTextStyle.base.copyWith(color: MeiDark.textSecondary),
    ),
    elevatedButtonTheme: ElevatedButtonThemeData(
      style: ElevatedButton.styleFrom(
        backgroundColor: MeiPrimary.v500,
        foregroundColor: MeiDark.textInverse,
        elevation: 0,
        padding: const EdgeInsets.symmetric(horizontal: MeiSpacing.xl, vertical: MeiSpacing.md),
        shape: RoundedRectangleBorder(borderRadius: MeiRadius.lg),
        textStyle: MeiTextStyle.base.copyWith(fontWeight: MeiFontWeight.semibold),
      ),
    ),
    textButtonTheme: TextButtonThemeData(
      style: TextButton.styleFrom(
        foregroundColor: MeiDark.textLink,
        padding: const EdgeInsets.symmetric(horizontal: MeiSpacing.md, vertical: MeiSpacing.sm),
      ),
    ),
    iconTheme: const IconThemeData(color: Color(0xFFA1A3B0)),
    dividerTheme: const DividerThemeData(color: Color(0xFF2A2B38), thickness: 1, space: 1),
    snackBarTheme: SnackBarThemeData(
      behavior: SnackBarBehavior.floating,
      shape: RoundedRectangleBorder(borderRadius: MeiRadius.md),
      backgroundColor: MeiNeutral.v200,
      contentTextStyle: MeiTextStyle.base.copyWith(color: MeiDark.textInverse),
    ),
  );
}

const Color _meiLightBorderDefault = Color(0xFFE4E5EF);
const Color _meiDarkBorderDefault = Color(0xFF2A2B38);
