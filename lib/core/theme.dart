import 'package:material_ui/material_ui.dart';

class LastBiteColors {
  static const leaf = Color(0xFF1F5138);
  static const ink = Color(0xFF182821);
  static const chalk = Color(0xFFF5F7F2);
  static const wheat = Color(0xFFE5A744);
  static const paleLeaf = Color(0xFFDDEBDD);
  static const error = Color(0xFFA42D28);

  // Dark surface palette derived from Ink and Leaf.
  static const darkBackground = Color(0xFF101A15);
  static const darkSurface = Color(0xFF182821);
  static const darkSurfaceQuiet = Color(0xFF22362C);
  static const darkLeaf = Color(0xFF74B891);
  static const darkLeafText = Color(0xFF0E291B);
  static const darkError = Color(0xFFF28B82);
  static const darkOutline = Color(0xFF395246);
  static const lightOutline = Color(0xFFB8C7BC);
}

class LastBiteTheme {
  static ThemeData light() {
    const scheme = ColorScheme(
      brightness: Brightness.light,
      primary: LastBiteColors.leaf,
      onPrimary: Colors.white,
      primaryContainer: LastBiteColors.paleLeaf,
      onPrimaryContainer: LastBiteColors.leaf,
      secondary: LastBiteColors.wheat,
      onSecondary: LastBiteColors.ink,
      secondaryContainer: LastBiteColors.wheat,
      onSecondaryContainer: LastBiteColors.ink,
      tertiary: LastBiteColors.leaf,
      onTertiary: Colors.white,
      error: LastBiteColors.error,
      onError: Colors.white,
      surface: LastBiteColors.chalk,
      onSurface: LastBiteColors.ink,
      surfaceContainerHighest: LastBiteColors.paleLeaf,
      onSurfaceVariant: LastBiteColors.ink,
      outline: LastBiteColors.lightOutline,
      outlineVariant: LastBiteColors.paleLeaf,
    );

    return _buildTheme(
      scheme: scheme,
      scaffoldBackground: LastBiteColors.chalk,
      cardBackground: Colors.white,
      outlineColor: LastBiteColors.lightOutline,
    );
  }

  static ThemeData dark() {
    const scheme = ColorScheme(
      brightness: Brightness.dark,
      primary: LastBiteColors.darkLeaf,
      onPrimary: LastBiteColors.darkLeafText,
      primaryContainer: LastBiteColors.leaf,
      onPrimaryContainer: LastBiteColors.paleLeaf,
      secondary: LastBiteColors.wheat,
      onSecondary: LastBiteColors.ink,
      secondaryContainer: LastBiteColors.wheat,
      onSecondaryContainer: LastBiteColors.ink,
      tertiary: LastBiteColors.darkLeaf,
      onTertiary: LastBiteColors.darkLeafText,
      error: LastBiteColors.darkError,
      onError: LastBiteColors.darkLeafText,
      surface: LastBiteColors.darkSurface,
      onSurface: LastBiteColors.chalk,
      surfaceContainerHighest: LastBiteColors.darkSurfaceQuiet,
      onSurfaceVariant: LastBiteColors.paleLeaf,
      outline: LastBiteColors.darkOutline,
      outlineVariant: LastBiteColors.darkSurfaceQuiet,
    );

    return _buildTheme(
      scheme: scheme,
      scaffoldBackground: LastBiteColors.darkBackground,
      cardBackground: LastBiteColors.darkSurface,
      outlineColor: LastBiteColors.darkOutline,
    );
  }

  static ThemeData _buildTheme({
    required ColorScheme scheme,
    required Color scaffoldBackground,
    required Color cardBackground,
    required Color outlineColor,
  }) {
    final textTheme = TextTheme(
      displaySmall: TextStyle(
        fontSize: 30,
        height: 36 / 30,
        fontWeight: FontWeight.w700,
        color: scheme.onSurface,
      ),
      headlineMedium: TextStyle(
        fontSize: 22,
        height: 28 / 22,
        fontWeight: FontWeight.w600,
        color: scheme.onSurface,
      ),
      titleLarge: TextStyle(
        fontSize: 18,
        height: 24 / 18,
        fontWeight: FontWeight.w600,
        color: scheme.onSurface,
      ),
      titleMedium: TextStyle(
        fontSize: 16,
        height: 24 / 16,
        fontWeight: FontWeight.w600,
        color: scheme.onSurface,
      ),
      bodyLarge: TextStyle(
        fontSize: 16,
        height: 24 / 16,
        fontWeight: FontWeight.w400,
        color: scheme.onSurface,
      ),
      bodyMedium: TextStyle(
        fontSize: 14,
        height: 20 / 14,
        fontWeight: FontWeight.w500,
        color: scheme.onSurface,
      ),
      labelLarge: TextStyle(
        fontSize: 16,
        height: 24 / 16,
        fontWeight: FontWeight.w600,
        color: scheme.onSurface,
      ),
      labelMedium: TextStyle(
        fontSize: 14,
        height: 20 / 14,
        fontWeight: FontWeight.w500,
        color: scheme.onSurface,
      ),
    );

    return ThemeData(
      useMaterial3: true,
      colorScheme: scheme,
      scaffoldBackgroundColor: scaffoldBackground,
      textTheme: textTheme,
      appBarTheme: AppBarTheme(
        backgroundColor: scaffoldBackground,
        foregroundColor: scheme.onSurface,
        elevation: 0,
        scrolledUnderElevation: 0,
      ),
      cardTheme: CardThemeData(
        color: cardBackground,
        elevation: 0,
        margin: EdgeInsets.zero,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(12),
          side: BorderSide(color: outlineColor),
        ),
      ),
      tabBarTheme: TabBarThemeData(
        labelColor: scheme.primary,
        unselectedLabelColor: scheme.onSurfaceVariant,
        indicatorColor: scheme.primary,
        labelStyle: textTheme.bodyMedium?.copyWith(fontWeight: FontWeight.w600),
      ),
      chipTheme: ChipThemeData(
        backgroundColor: cardBackground,
        selectedColor: scheme.primaryContainer,
        labelStyle: textTheme.bodyMedium,
        side: BorderSide(color: outlineColor),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(9)),
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 8),
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          minimumSize: const Size(48, 48),
          padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 12),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(10),
          ),
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          minimumSize: const Size(48, 48),
          padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 12),
          side: BorderSide(color: outlineColor),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(10),
          ),
        ),
      ),
      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(
          minimumSize: const Size(48, 48),
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
        ),
      ),
      iconButtonTheme: IconButtonThemeData(
        style: IconButton.styleFrom(minimumSize: const Size(48, 48)),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: cardBackground,
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(10),
          borderSide: BorderSide(color: outlineColor),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(10),
          borderSide: BorderSide(color: outlineColor),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(10),
          borderSide: BorderSide(color: scheme.primary, width: 2),
        ),
      ),
      snackBarTheme: SnackBarThemeData(
        backgroundColor: LastBiteColors.ink,
        contentTextStyle: textTheme.bodyMedium?.copyWith(color: Colors.white),
        behavior: SnackBarBehavior.floating,
      ),
    );
  }
}
