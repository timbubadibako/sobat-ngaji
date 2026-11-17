import 'package:flutter/material.dart';

/// Immutable color palette so theme changes stay centralized.
class AppPalette {
  const AppPalette({
    required this.ink,
    required this.deepNavy,
    required this.navy,
    required this.navy2,
    required this.surface,
    required this.surfaceMuted,
    required this.surfaceSoft,
    required this.surfaceElevated,
    required this.line,
    required this.muted,
    required this.aqua,
    required this.cyan,
    required this.teal,
    required this.success,
    required this.successSoft,
    required this.successText,
    required this.warning,
    required this.warningSoft,
    required this.warningText,
    required this.error,
    required this.errorSoft,
    required this.errorText,
    required this.info,
    required this.infoSoft,
  });

  final Color ink;
  final Color deepNavy;
  final Color navy;
  final Color navy2;
  final Color surface;
  final Color surfaceMuted;
  final Color surfaceSoft;
  final Color surfaceElevated;
  final Color line;
  final Color muted;
  final Color aqua;
  final Color cyan;
  final Color teal;
  final Color success;
  final Color successSoft;
  final Color successText;
  final Color warning;
  final Color warningSoft;
  final Color warningText;
  final Color error;
  final Color errorSoft;
  final Color errorText;
  final Color info;
  final Color infoSoft;
}

/// Available palette presets. Switch active palette in [AppColors._active].
abstract final class AppPalettes {
  static const aquaAi = AppPalette(
    ink: Color(0xFF0B1220),
    deepNavy: Color(0xFF0B1220),
    navy: Color(0xFF101A2E),
    navy2: Color(0xFF1A2A46),
    surface: Color(0xFFF7FAFC),
    surfaceMuted: Color(0xFFEEF4F7),
    surfaceSoft: Color(0xFFF3F8FA),
    surfaceElevated: Color(0xFFFFFFFF),
    line: Color(0xFFDBE6ED),
    muted: Color(0xFF6B7A8C),
    aqua: Color(0xFF32D5C8),
    cyan: Color(0xFF53C7F0),
    teal: Color(0xFF17B8A6),
    success: Color(0xFF20C997),
    successSoft: Color(0xFFDDF8EF),
    successText: Color(0xFF087C5B),
    warning: Color(0xFFF5A524),
    warningSoft: Color(0xFFFFF1CF),
    warningText: Color(0xFF9F6500),
    error: Color(0xFFEF476F),
    errorSoft: Color(0xFFFFE3EA),
    errorText: Color(0xFFB42046),
    info: Color(0xFF4DA3FF),
    infoSoft: Color(0xFFE0F0FF),
  );

  /// Neo-Studio Electric Cobalt & Volt Lime palette (User Approved Reference).
  static const electricVolt = AppPalette(
    ink: Color(0xFF17161B),
    deepNavy: Color(0xFF1230C8),
    navy: Color(0xFF1E45FB), // Electric Cobalt
    navy2: Color(0xFF3A4EFB),
    surface: Color(0xFFF8F9FE),
    surfaceMuted: Color(0xFFEEF1FD),
    surfaceSoft: Color(0xFFF1F3FB),
    surfaceElevated: Color(0xFFFFFFFF),
    line: Color(0xFFE2E5F3),
    muted: Color(0xFF4B5267),
    aqua: Color(0xFFCDF22B), // Volt Lime accent
    cyan: Color(0xFF38BDF8),
    teal: Color(0xFF10B981),
    success: Color(0xFF10B981),
    successSoft: Color(0xFFF7FDE6), // Volt lime tint
    successText: Color(0xFF17161B),
    warning: Color(0xFFF59E0B),
    warningSoft: Color(0xFFFFFBEB),
    warningText: Color(0xFF92400E),
    error: Color(0xFFEF4444),
    errorSoft: Color(0xFFFEF2F2),
    errorText: Color(0xFFB91C1C),
    info: Color(0xFF1E45FB),
    infoSoft: Color(0xFFDAD9FB), // Lavender periwinkle tint
  );
}

/// Centralized app colors that mirror docs/DesignTokens.md.
abstract final class AppColors {
  static const active = AppPalettes.aquaAi;

  // Neo-Glassy Brand Tokens (From home_neo_glassy_preview.html)
  static const primary = Color(0xFF1A56FF); // Electric Cobalt
  static const primaryDark = Color(0xFF0038E0); // Deep Cobalt
  static const secondary = Color(0xFF38BDF8); // Biru Muda / Sky Blue
  static const lime = Color(0xFFA3E635); // Soft Pistachio / Matcha (User Option 4)
  static const limeGlow = Color(0x73A3E635);
  static const pistachio = Color(0xFFA3E635); // Soft Pistachio / Matcha
  static const pistachioDark = Color(0xFF1A2E05); // Deep Matcha Slate
  static const pistachioSoft = Color(0xFFF4FCE3); // Soft Pistachio Tint
  static const surfaceAmbient = Color(0xFFF1F5F9); // Ambient Porcelain
  static const glassWhite = Color(0xBFFFFFFF); // Putih Glassy 75% Translucent
  static const glassField = Color(0x99FFFFFF); // Input Field Glassy 60%
  static const glassBorder = Color(0xFFFFFFFF); // Border Putih Glassy
  static const darkText = Color(0xFF0F172A); // Slate 900
  static const mutedText = Color(0xFF64748B); // Slate 500

  // Neo-Studio Brand Tokens (reusable accessors)
  static const cobalt = Color(0xFF1E45FB);
  static const volt = Color(0xFFCDF22B);
  static const lavender = Color(0xFFDAD9FB);
  static const gold = Color(0xFFD97706);
  static const surfaceSubtle = Color(0xFFF1F3FB);
  // Soft Sage Palette Tokens
  static const sage = Color(0xFF84A98C);
  static const sageDark = Color(0xFF6B9080);
  static const sageSoft = Color(0xFFE8F0EC);
  static const sageTint = Color(0xFFD8E2DC);
  static const sageDeep = Color(0xFF2F4F4F);
  static const sageText = Color(0xFF354F52);
  // Recompile trigger token
  static const bool neoStudioTokensLoaded = true;

  static const ink = Color(0xFF0B1220);
  static const deepNavy = Color(0xFF0B1220);
  static const navy = Color(0xFF101A2E);
  static const navy2 = Color(0xFF1A2A46);
  static const surface = Color(0xFFF7FAFC);
  static const surfaceMuted = Color(0xFFEEF4F7);
  static const surfaceSoft = Color(0xFFF3F8FA);
  static const surfaceElevated = Color(0xFFFFFFFF);
  static const line = Color(0xFFDBE6ED);
  static const muted = Color(0xFF6B7A8C);
  static const aqua = Color(0xFF32D5C8);
  static const cyan = Color(0xFF53C7F0);
  static const teal = Color(0xFF17B8A6);
  static const success = Color(0xFF20C997);
  static const successSoft = Color(0xFFDDF8EF);
  static const successText = Color(0xFF087C5B);
  static const warning = Color(0xFFF5A524);
  static const warningSoft = Color(0xFFFFF1CF);
  static const warningText = Color(0xFF9F6500);
  static const error = Color(0xFFEF476F);
  static const errorSoft = Color(0xFFFFE3EA);
  static const errorText = Color(0xFFB42046);
  static const info = Color(0xFF4DA3FF);
  static const infoSoft = Color(0xFFE0F0FF);
}

/// App spacing tokens.
abstract final class AppSpacing {
  static const xxs = 4.0;
  static const xs = 8.0;
  static const sm = 16.0;
  static const md = 24.0;
  static const lg = 32.0;
  static const xl = 40.0;
  static const navClearance = 128.0;
}

/// App radius tokens.
abstract final class AppRadius {
  static const small = 10.0;
  static const medium = 14.0;
  static const card = 18.0;
  static const hero = 24.0;
  static const pill = 999.0;
}

/// App elevation tokens.
abstract final class AppElevation {
  static const level0 = 0.0;
  static const level1 = 1.0;
  static const level2 = 3.0;
  static const level3 = 6.0;
}

/// App motion tokens that mirror docs/DesignTokens.md.
abstract final class AppMotion {
  static const fast = Duration(milliseconds: 160);
  static const normal = Duration(milliseconds: 220);
  static const hero = Duration(milliseconds: 300);
  static const slow = Duration(milliseconds: 420);
}

ThemeData buildAppTheme() {
  final colorScheme =
      ColorScheme.fromSeed(
        seedColor: AppColors.aqua,
        brightness: Brightness.light,
        primary: AppColors.navy,
        secondary: AppColors.aqua,
        tertiary: AppColors.cyan,
        error: AppColors.error,
        surface: AppColors.surface,
      ).copyWith(
        onPrimary: AppColors.surfaceElevated,
        primaryContainer: AppColors.aqua,
        onPrimaryContainer: AppColors.ink,
        onSecondary: AppColors.ink,
        secondaryContainer: AppColors.infoSoft,
        onSecondaryContainer: AppColors.ink,
        tertiaryContainer: AppColors.surfaceSoft,
        onTertiaryContainer: AppColors.ink,
        errorContainer: AppColors.errorSoft,
        onErrorContainer: AppColors.errorText,
        surfaceContainerHighest: AppColors.surfaceMuted,
        outline: AppColors.line,
      );

  return ThemeData(
    useMaterial3: true,
    colorScheme: colorScheme,
    scaffoldBackgroundColor: AppColors.surface,
    fontFamily: 'Avenir Next',
    textTheme: const TextTheme(
      headlineLarge: TextStyle(
        fontSize: 32,
        height: 40 / 32,
        fontWeight: FontWeight.w700,
        color: AppColors.ink,
      ),
      headlineMedium: TextStyle(
        fontSize: 24,
        height: 32 / 24,
        fontWeight: FontWeight.w700,
        color: AppColors.ink,
      ),
      titleLarge: TextStyle(
        fontSize: 20,
        height: 28 / 20,
        fontWeight: FontWeight.w700,
        color: AppColors.ink,
      ),
      bodyLarge: TextStyle(fontSize: 16, height: 24 / 16, color: AppColors.ink),
      bodyMedium: TextStyle(
        fontSize: 14,
        height: 20 / 14,
        color: AppColors.ink,
      ),
      labelMedium: TextStyle(
        fontSize: 12,
        height: 16 / 12,
        fontWeight: FontWeight.w600,
        color: AppColors.muted,
      ),
    ),
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: AppColors.surfaceElevated,
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(AppRadius.medium),
        borderSide: const BorderSide(color: AppColors.line),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(AppRadius.medium),
        borderSide: const BorderSide(color: AppColors.line),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(AppRadius.medium),
        borderSide: const BorderSide(color: AppColors.aqua, width: 1.5),
      ),
    ),
    iconTheme: const IconThemeData(color: AppColors.ink),
    dividerTheme: const DividerThemeData(
      color: AppColors.line,
      thickness: 1,
      space: AppSpacing.sm,
    ),
    progressIndicatorTheme: const ProgressIndicatorThemeData(
      color: AppColors.teal,
      circularTrackColor: AppColors.surfaceMuted,
      linearTrackColor: AppColors.surfaceMuted,
    ),
    filledButtonTheme: FilledButtonThemeData(
      style: FilledButton.styleFrom(
        minimumSize: const Size(0, 50),
        backgroundColor: AppColors.navy,
        foregroundColor: AppColors.surfaceElevated,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppRadius.medium),
        ),
      ),
    ),
    textButtonTheme: TextButtonThemeData(
      style: TextButton.styleFrom(
        foregroundColor: AppColors.teal,
        textStyle: const TextStyle(fontWeight: FontWeight.w700),
      ),
    ),
    chipTheme: ChipThemeData(
      backgroundColor: AppColors.surfaceSoft,
      selectedColor: AppColors.aqua.withValues(alpha: 0.2),
      disabledColor: AppColors.surfaceMuted,
      labelStyle: const TextStyle(color: AppColors.ink),
      secondaryLabelStyle: const TextStyle(
        color: AppColors.ink,
        fontWeight: FontWeight.w700,
      ),
      side: const BorderSide(color: AppColors.line),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(AppRadius.pill),
      ),
    ),
    navigationBarTheme: NavigationBarThemeData(
      backgroundColor: AppColors.surfaceElevated,
      indicatorColor: AppColors.aqua,
      labelTextStyle: WidgetStateProperty.resolveWith((states) {
        return TextStyle(
          color: states.contains(WidgetState.selected)
              ? AppColors.ink
              : AppColors.muted,
          fontWeight: states.contains(WidgetState.selected)
              ? FontWeight.w800
              : FontWeight.w600,
        );
      }),
      iconTheme: WidgetStateProperty.resolveWith((states) {
        return IconThemeData(
          color: states.contains(WidgetState.selected)
              ? AppColors.ink
              : AppColors.muted,
        );
      }),
    ),
    cardTheme: CardThemeData(
      color: AppColors.surfaceElevated,
      elevation: 0,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(AppRadius.card),
      ),
    ),
  );
}
