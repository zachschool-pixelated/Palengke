import 'package:material_ui/material_ui.dart';

/// Material 3 theme for the Market Tally visual system.
class AppTheme {
  AppTheme._();

  static const Color primaryGreen = Color(0xFF173C32);
  static const Color accentAmber = Color(0xFFF5C84C);
  static const Color surfaceTint = Color(0xFFF1F5EE);

  static ThemeData light() => _buildTheme(Brightness.light);

  static ThemeData dark() => _buildTheme(Brightness.dark);

  static ThemeData _buildTheme(Brightness brightness) {
    final isDark = brightness == Brightness.dark;
    final colorScheme = ColorScheme.fromSeed(
      seedColor: primaryGreen,
      secondary: accentAmber,
      tertiary: const Color(0xFF2E7186),
      brightness: brightness,
      surface: isDark ? const Color(0xFF18231D) : Colors.white,
    ).copyWith(
      primary: isDark ? const Color(0xFFA8D7B5) : primaryGreen,
      onPrimary: isDark ? const Color(0xFF10251A) : Colors.white,
      primaryContainer: isDark
          ? const Color(0xFF28483A)
          : const Color(0xFFDCEBE0),
      onPrimaryContainer: isDark
          ? const Color(0xFFDCEBE0)
          : const Color(0xFF173C32),
      secondary: isDark ? const Color(0xFFF5C84C) : const Color(0xFF8A6100),
      onSecondary: isDark ? const Color(0xFF302300) : Colors.white,
      secondaryContainer: isDark
          ? const Color(0xFF55430F)
          : const Color(0xFFF5E7BA),
      onSecondaryContainer: isDark
          ? const Color(0xFFFFE9A8)
          : const Color(0xFF382900),
      tertiary: isDark ? const Color(0xFF9AD4E2) : const Color(0xFF2E7186),
      onTertiary: isDark ? const Color(0xFF003642) : Colors.white,
      error: isDark ? const Color(0xFFFFB4A9) : const Color(0xFFB74639),
      errorContainer: isDark
          ? const Color(0xFF5C201A)
          : const Color(0xFFFCE7E3),
      onErrorContainer: isDark
          ? const Color(0xFFFFDAD4)
          : const Color(0xFF5C201A),
      surface: isDark ? const Color(0xFF18231D) : Colors.white,
      onSurface: isDark ? const Color(0xFFE5EEE7) : const Color(0xFF19251F),
      onSurfaceVariant: isDark
          ? const Color(0xFFC1CEC4)
          : const Color(0xFF53635A),
      outline: isDark ? const Color(0xFF87968B) : const Color(0xFF718077),
      outlineVariant: isDark
          ? const Color(0xFF425249)
          : const Color(0xFFCBD6CC),
    );
    final borderRadius = BorderRadius.circular(14);

    return ThemeData(
      useMaterial3: true,
      brightness: brightness,
      colorScheme: colorScheme,
      scaffoldBackgroundColor: isDark
          ? const Color(0xFF101813)
          : surfaceTint,
      appBarTheme: AppBarTheme(
        backgroundColor: isDark
            ? const Color(0xFF18231D)
            : primaryGreen,
        foregroundColor: isDark ? colorScheme.onSurface : Colors.white,
        centerTitle: false,
        elevation: 0,
        scrolledUnderElevation: 1,
        surfaceTintColor: Colors.transparent,
      ),
      cardTheme: CardThemeData(
        elevation: 1,
        color: isDark ? const Color(0xFF1D2A23) : Colors.white,
        surfaceTintColor: Colors.transparent,
        shadowColor: Colors.black.withValues(alpha: isDark ? 0.22 : 0.08),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
          side: BorderSide(color: colorScheme.outlineVariant),
        ),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: isDark ? const Color(0xFF1D2A23) : Colors.white,
        border: OutlineInputBorder(
          borderRadius: borderRadius,
          borderSide: BorderSide(color: colorScheme.outlineVariant),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: borderRadius,
          borderSide: BorderSide(color: colorScheme.outlineVariant),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: borderRadius,
          borderSide: BorderSide(color: colorScheme.primary, width: 2),
        ),
        errorBorder: OutlineInputBorder(
          borderRadius: borderRadius,
          borderSide: BorderSide(color: colorScheme.error),
        ),
        focusedErrorBorder: OutlineInputBorder(
          borderRadius: borderRadius,
          borderSide: BorderSide(color: colorScheme.error, width: 2),
        ),
        contentPadding: const EdgeInsets.symmetric(
          horizontal: 14,
          vertical: 13,
        ),
      ),
      chipTheme: ChipThemeData(
        backgroundColor: isDark
            ? const Color(0xFF1D2A23)
            : Colors.white,
        selectedColor: colorScheme.primaryContainer,
        side: BorderSide(color: colorScheme.outlineVariant),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(12),
        ),
        labelStyle: TextStyle(
          color: colorScheme.onSurface,
          fontWeight: FontWeight.w600,
        ),
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          minimumSize: const Size.fromHeight(48),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(13),
          ),
          textStyle: const TextStyle(fontWeight: FontWeight.w700),
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          minimumSize: const Size(48, 48),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(13),
          ),
          side: BorderSide(color: colorScheme.outline),
        ),
      ),
      dividerTheme: DividerThemeData(
        color: colorScheme.outlineVariant,
        thickness: 1,
        space: 1,
      ),
      navigationDrawerTheme: NavigationDrawerThemeData(
        backgroundColor: isDark
            ? const Color(0xFF18231D)
            : Colors.white,
        indicatorColor: colorScheme.primaryContainer,
      ),
      snackBarTheme: SnackBarThemeData(
        behavior: SnackBarBehavior.floating,
        backgroundColor: isDark
            ? const Color(0xFFE5EEE7)
            : const Color(0xFF19251F),
        contentTextStyle: TextStyle(
          color: isDark ? const Color(0xFF19251F) : Colors.white,
        ),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(14),
        ),
      ),
    );
  }
}
