import 'package:material_ui/material_ui.dart';

/// Static brand/dark tokens from the Stitch "Veloce Finance" design system.
abstract final class VeloceColors {
  // Brand accents
  static const Color electricMint = Color(0xFF00E5A3);
  static const Color primaryMint = Color(0xFF6EFFC3);
  static const Color onPrimary = Color(0xFF003825);
  static const Color onPrimaryContainer = Color(0xFF006143);

  static const Color coral = Color(0xFFFF6B6B);
  static const Color secondaryCoral = Color(0xFFFFB3B0);
  static const Color secondaryContainer = Color(0xFF901822);

  static const Color amberGold = Color(0xFFFFBE58);
  static const Color tertiaryAmber = Color(0xFFFFE1BB);

  // Dark surfaces (default)
  static const Color background = Color(0xFF111318);
  static const Color surfaceLowest = Color(0xFF0C0E13);
  static const Color surfaceLow = Color(0xFF1A1B21);
  static const Color surface = Color(0xFF1E2025);
  static const Color surfaceHigh = Color(0xFF282A2F);
  static const Color surfaceHighest = Color(0xFF33353A);

  // Dark text & borders
  static const Color onSurface = Color(0xFFE2E2E9);
  static const Color onSurfaceVariant = Color(0xFFBACBBF);
  static const Color outline = Color(0xFF84958A);
  static const Color outlineVariant = Color(0xFF3B4A42);

  // Light surfaces & text (from Stitch Light palette)
  static const Color lightBackground = Color(0xFFF9F9FF);
  static const Color lightSurfaceLowest = Color(0xFFFFFFFF);
  static const Color lightSurfaceLow = Color(0xFFF3F3FA);
  static const Color lightSurface = Color(0xFFEDEDF5);
  static const Color lightSurfaceHigh = Color(0xFFE8E7EF);
  static const Color lightSurfaceHighest = Color(0xFFE2E2E9);

  static const Color lightOnSurface = Color(0xFF1A1B21);
  static const Color lightOnSurfaceVariant = Color(0xFF3B4A42);
  static const Color lightOutline = Color(0xFF6B7B71);
  static const Color lightOutlineVariant = Color(0xFFBACBBF);
  static const Color lightPrimary = Color(0xFF006C4B);
  static const Color lightSecondary = Color(0xFFAE2F34);
  static const Color lightTertiary = Color(0xFF815600);
}

/// Brightness-aware palette helper so cards and text adapt to Dark & Light themes.
class VelocePalette {
  const VelocePalette._({
    required this.isDark,
    required this.background,
    required this.surfaceLow,
    required this.surface,
    required this.surfaceHigh,
    required this.surfaceHighest,
    required this.onSurface,
    required this.onSurfaceVariant,
    required this.outline,
    required this.outlineVariant,
    required this.primaryText,
    required this.secondaryText,
    required this.tertiaryText,
  });

  final bool isDark;
  final Color background;
  final Color surfaceLow;
  final Color surface;
  final Color surfaceHigh;
  final Color surfaceHighest;
  final Color onSurface;
  final Color onSurfaceVariant;
  final Color outline;
  final Color outlineVariant;
  final Color primaryText;
  final Color secondaryText;
  final Color tertiaryText;

  static const VelocePalette darkPalette = VelocePalette._(
    isDark: true,
    background: VeloceColors.background,
    surfaceLow: VeloceColors.surfaceLow,
    surface: VeloceColors.surface,
    surfaceHigh: VeloceColors.surfaceHigh,
    surfaceHighest: VeloceColors.surfaceHighest,
    onSurface: VeloceColors.onSurface,
    onSurfaceVariant: VeloceColors.onSurfaceVariant,
    outline: VeloceColors.outline,
    outlineVariant: VeloceColors.outlineVariant,
    primaryText: VeloceColors.primaryMint,
    secondaryText: VeloceColors.secondaryCoral,
    tertiaryText: VeloceColors.amberGold,
  );

  static const VelocePalette lightPalette = VelocePalette._(
    isDark: false,
    background: VeloceColors.lightBackground,
    surfaceLow: VeloceColors.lightSurfaceLowest,
    surface: VeloceColors.lightSurfaceLow,
    surfaceHigh: VeloceColors.lightSurfaceHigh,
    surfaceHighest: VeloceColors.lightSurfaceHighest,
    onSurface: VeloceColors.lightOnSurface,
    onSurfaceVariant: VeloceColors.lightOnSurfaceVariant,
    outline: VeloceColors.lightOutline,
    outlineVariant: VeloceColors.lightOutlineVariant,
    primaryText: VeloceColors.lightPrimary,
    secondaryText: VeloceColors.lightSecondary,
    tertiaryText: VeloceColors.lightTertiary,
  );

  static VelocePalette of(BuildContext context) {
    return Theme.of(context).brightness == Brightness.dark
        ? darkPalette
        : lightPalette;
  }
}

/// Application themes matching the Veloce Finance Stitch project.
abstract final class VeloceTheme {
  static const TextStyle tabularNumber = TextStyle(
    fontFeatures: [FontFeature.tabularFigures()],
  );

  static ThemeData get dark {
    const colorScheme = ColorScheme.dark(
      primary: VeloceColors.primaryMint,
      onPrimary: VeloceColors.onPrimary,
      primaryContainer: VeloceColors.electricMint,
      onPrimaryContainer: VeloceColors.onPrimaryContainer,
      secondary: VeloceColors.secondaryCoral,
      onSecondary: Color(0xFF68000F),
      secondaryContainer: VeloceColors.secondaryContainer,
      onSecondaryContainer: Color(0xFFFF9E9B),
      tertiary: VeloceColors.tertiaryAmber,
      onTertiary: Color(0xFF442B00),
      tertiaryContainer: VeloceColors.amberGold,
      onTertiaryContainer: Color(0xFF744D00),
      error: Color(0xFFFFB4AB),
      onError: Color(0xFF690005),
      surface: VeloceColors.background,
      onSurface: VeloceColors.onSurface,
      onSurfaceVariant: VeloceColors.onSurfaceVariant,
      outline: VeloceColors.outline,
      outlineVariant: VeloceColors.outlineVariant,
    );

    return _buildTheme(
      colorScheme: colorScheme,
      palette: VelocePalette.darkPalette,
      brightness: Brightness.dark,
    );
  }

  static ThemeData get light {
    const colorScheme = ColorScheme.light(
      primary: VeloceColors.lightPrimary,
      onPrimary: Colors.white,
      primaryContainer: VeloceColors.electricMint,
      onPrimaryContainer: VeloceColors.onPrimaryContainer,
      secondary: VeloceColors.lightSecondary,
      onSecondary: Colors.white,
      secondaryContainer: VeloceColors.coral,
      onSecondaryContainer: Color(0xFF6D0010),
      tertiary: VeloceColors.lightTertiary,
      onTertiary: Colors.white,
      tertiaryContainer: VeloceColors.amberGold,
      onTertiaryContainer: Color(0xFF744D00),
      error: Color(0xFFBA1A1A),
      onError: Colors.white,
      surface: VeloceColors.lightBackground,
      onSurface: VeloceColors.lightOnSurface,
      onSurfaceVariant: VeloceColors.lightOnSurfaceVariant,
      outline: VeloceColors.lightOutline,
      outlineVariant: VeloceColors.lightOutlineVariant,
    );

    return _buildTheme(
      colorScheme: colorScheme,
      palette: VelocePalette.lightPalette,
      brightness: Brightness.light,
    );
  }

  static ThemeData _buildTheme({
    required ColorScheme colorScheme,
    required VelocePalette palette,
    required Brightness brightness,
  }) {
    return ThemeData(
      useMaterial3: true,
      brightness: brightness,
      colorScheme: colorScheme,
      scaffoldBackgroundColor: palette.background,
      textTheme: ThemeData(brightness: brightness).textTheme.apply(
            bodyColor: palette.onSurface,
            displayColor: palette.onSurface,
          ),
      listTileTheme: ListTileThemeData(
        textColor: palette.onSurface,
        iconColor: palette.onSurfaceVariant,
      ),
      dialogTheme: DialogThemeData(
        backgroundColor: palette.surface,
        titleTextStyle: TextStyle(
          fontSize: 20,
          fontWeight: FontWeight.w600,
          color: palette.onSurface,
        ),
        contentTextStyle: TextStyle(
          fontSize: 14,
          color: palette.onSurfaceVariant,
        ),
      ),
      appBarTheme: AppBarTheme(
        backgroundColor: palette.background,
        foregroundColor: palette.onSurface,
        elevation: 0,
        scrolledUnderElevation: 0,
        centerTitle: true,
        titleTextStyle: TextStyle(
          fontSize: 18,
          fontWeight: FontWeight.w600,
          color: palette.onSurface,
          letterSpacing: 0,
        ),
      ),
      cardTheme: CardThemeData(
        color: palette.surface,
        elevation: 0,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(20),
          side: BorderSide(
            color: palette.outlineVariant.withValues(alpha: 0.4),
          ),
        ),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: palette.surfaceLow,
        hintStyle: TextStyle(color: palette.outline),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: BorderSide(
            color: palette.outlineVariant.withValues(alpha: 0.4),
          ),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: BorderSide(
            color: palette.outlineVariant.withValues(alpha: 0.4),
          ),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: const BorderSide(color: VeloceColors.electricMint),
        ),
      ),
      snackBarTheme: SnackBarThemeData(
        backgroundColor: palette.surfaceHigh,
        contentTextStyle: TextStyle(color: palette.onSurface),
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
      ),
    );
  }
}
