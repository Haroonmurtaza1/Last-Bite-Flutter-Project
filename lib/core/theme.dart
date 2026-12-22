import 'package:material_ui/material_ui.dart';

/// SocialBrief-inspired color palette for LastBite.
/// Legacy aliases (`leaf`, `chalk`, `wheat`, `paleLeaf`) are kept mapped to
/// the new tokens so existing feature code stays consistent.
class LastBiteColors {
  // Primary SocialBrief palette (light mode)
  static const paper = Color(0xFFFAF9F6);
  static const ink = Color(0xFF242833);
  static const indigo = Color(0xFF5146C8);
  static const indigoDark = Color(0xFF4036AD);
  static const lilac = Color(0xFFEEECFA);
  static const coral = Color(0xFFF07B52);
  static const muted = Color(0xFF606573);
  static const line = Color(0xFFE4E2E8);
  static const inputFillLight = Color(0xFFF8F7FB);
  static const error = Color(0xFFC62828);

  // Dark surface palette derived from SocialBrief Indigo & Ink
  static const darkBackground = Color(0xFF12141C);
  static const darkSurface = Color(0xFF1A1D28);
  static const darkSurfaceQuiet = Color(0xFF242838);
  static const darkIndigo = Color(0xFF8B82F6);
  static const darkIndigoText = Color(0xFF0F1020);
  static const darkPrimaryContainer = Color(0xFF2A2654);
  static const darkPrimaryContainerText = Color(0xFFE6E3FF);
  static const darkCoral = Color(0xFFF48C67);
  static const darkText = Color(0xFFF6F5F2);
  static const darkMuted = Color(0xFFA8AEBF);
  static const darkOutline = Color(0xFF2F3447);
  static const darkError = Color(0xFFF87171);

  // Legacy role aliases mapped to SocialBrief tokens
  static const leaf = indigo;
  static const chalk = paper;
  static const wheat = coral;
  static const paleLeaf = lilac;
  static const lightOutline = line;
  static const darkLeaf = darkIndigo;
  static const darkLeafText = darkIndigoText;
}

class LastBiteTheme {
  static ThemeData light() {
    const scheme = ColorScheme(
      brightness: Brightness.light,
      primary: LastBiteColors.indigo,
      onPrimary: Colors.white,
      primaryContainer: LastBiteColors.lilac,
      onPrimaryContainer: LastBiteColors.indigoDark,
      secondary: LastBiteColors.coral,
      onSecondary: LastBiteColors.ink,
      secondaryContainer: LastBiteColors.lilac,
      onSecondaryContainer: LastBiteColors.ink,
      tertiary: LastBiteColors.coral,
      onTertiary: LastBiteColors.ink,
      error: LastBiteColors.error,
      onError: Colors.white,
      surface: LastBiteColors.paper,
      onSurface: LastBiteColors.ink,
      surfaceContainerHighest: Colors.white,
      onSurfaceVariant: LastBiteColors.muted,
      outline: LastBiteColors.line,
      outlineVariant: LastBiteColors.lilac,
    );

    return _buildTheme(
      scheme: scheme,
      scaffoldBackground: LastBiteColors.paper,
      cardBackground: Colors.white,
      inputFill: LastBiteColors.inputFillLight,
      menuSurface: Colors.white,
      outlineColor: LastBiteColors.line,
    );
  }

  static ThemeData dark() {
    const scheme = ColorScheme(
      brightness: Brightness.dark,
      primary: LastBiteColors.darkIndigo,
      onPrimary: LastBiteColors.darkIndigoText,
      primaryContainer: LastBiteColors.darkPrimaryContainer,
      onPrimaryContainer: LastBiteColors.darkPrimaryContainerText,
      secondary: LastBiteColors.darkCoral,
      onSecondary: LastBiteColors.darkIndigoText,
      secondaryContainer: LastBiteColors.darkPrimaryContainer,
      onSecondaryContainer: LastBiteColors.darkText,
      tertiary: LastBiteColors.darkCoral,
      onTertiary: LastBiteColors.darkIndigoText,
      error: LastBiteColors.darkError,
      onError: LastBiteColors.darkIndigoText,
      surface: LastBiteColors.darkSurface,
      onSurface: LastBiteColors.darkText,
      surfaceContainerHighest: LastBiteColors.darkSurfaceQuiet,
      onSurfaceVariant: LastBiteColors.darkMuted,
      outline: LastBiteColors.darkOutline,
      outlineVariant: LastBiteColors.darkSurfaceQuiet,
    );

    return _buildTheme(
      scheme: scheme,
      scaffoldBackground: LastBiteColors.darkBackground,
      cardBackground: LastBiteColors.darkSurface,
      inputFill: LastBiteColors.darkSurfaceQuiet,
      menuSurface: LastBiteColors.darkSurfaceQuiet,
      outlineColor: LastBiteColors.darkOutline,
    );
  }

  static ThemeData _buildTheme({
    required ColorScheme scheme,
    required Color scaffoldBackground,
    required Color cardBackground,
    required Color inputFill,
    required Color menuSurface,
    required Color outlineColor,
  }) {
    final textTheme = TextTheme(
      displaySmall: TextStyle(
        fontSize: 30,
        height: 36 / 30,
        fontWeight: FontWeight.w700,
        letterSpacing: -0.6,
        color: scheme.onSurface,
      ),
      headlineMedium: TextStyle(
        fontSize: 22,
        height: 28 / 22,
        fontWeight: FontWeight.w700,
        letterSpacing: -0.3,
        color: scheme.onSurface,
      ),
      headlineSmall: TextStyle(
        fontSize: 20,
        height: 26 / 20,
        fontWeight: FontWeight.w700,
        letterSpacing: -0.2,
        color: scheme.onSurface,
      ),
      titleLarge: TextStyle(
        fontSize: 18,
        height: 24 / 18,
        fontWeight: FontWeight.w600,
        letterSpacing: -0.15,
        color: scheme.onSurface,
      ),
      titleMedium: TextStyle(
        fontSize: 16,
        height: 24 / 16,
        fontWeight: FontWeight.w600,
        color: scheme.onSurface,
      ),
      titleSmall: TextStyle(
        fontSize: 14,
        height: 20 / 14,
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
      bodySmall: TextStyle(
        fontSize: 13,
        height: 18 / 13,
        fontWeight: FontWeight.w400,
        color: scheme.onSurfaceVariant,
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
      dividerColor: outlineColor,
      appBarTheme: AppBarTheme(
        backgroundColor: scaffoldBackground,
        foregroundColor: scheme.onSurface,
        elevation: 0,
        scrolledUnderElevation: 0,
        centerTitle: false,
        titleTextStyle: textTheme.titleLarge,
        shape: Border(bottom: BorderSide(color: outlineColor)),
      ),
      cardTheme: CardThemeData(
        color: cardBackground,
        elevation: 0,
        margin: EdgeInsets.zero,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
          side: BorderSide(color: outlineColor),
        ),
      ),
      dialogTheme: DialogThemeData(
        backgroundColor: cardBackground,
        elevation: 0,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
          side: BorderSide(color: outlineColor),
        ),
      ),
      tabBarTheme: TabBarThemeData(
        labelColor: scheme.primary,
        unselectedLabelColor: scheme.onSurfaceVariant,
        indicatorColor: scheme.primary,
        dividerColor: outlineColor,
        labelStyle: textTheme.bodyMedium?.copyWith(fontWeight: FontWeight.w600),
        unselectedLabelStyle: textTheme.bodyMedium,
      ),
      chipTheme: ChipThemeData(
        backgroundColor: cardBackground,
        selectedColor: scheme.primaryContainer,
        labelStyle: textTheme.bodyMedium?.copyWith(color: scheme.onSurface),
        secondaryLabelStyle: textTheme.bodyMedium?.copyWith(
          color: scheme.onPrimaryContainer,
          fontWeight: FontWeight.w600,
        ),
        checkmarkColor: scheme.onPrimaryContainer,
        side: BorderSide(color: outlineColor),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          minimumSize: const Size(48, 50),
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 13),
          elevation: 0,
          textStyle: textTheme.labelLarge,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
          ),
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          minimumSize: const Size(48, 50),
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 13),
          side: BorderSide(color: outlineColor),
          textStyle: textTheme.labelLarge,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
          ),
        ),
      ),
      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(
          minimumSize: const Size(48, 48),
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(10),
          ),
        ),
      ),
      iconButtonTheme: IconButtonThemeData(
        style: IconButton.styleFrom(minimumSize: const Size(48, 48)),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: inputFill,
        contentPadding: const EdgeInsets.symmetric(
          horizontal: 16,
          vertical: 14,
        ),
        labelStyle: TextStyle(color: scheme.onSurfaceVariant),
        hintStyle: TextStyle(color: scheme.onSurfaceVariant),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: BorderSide(color: outlineColor),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: BorderSide(color: outlineColor),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: BorderSide(color: scheme.primary, width: 2),
        ),
        errorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: BorderSide(color: scheme.error),
        ),
        focusedErrorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: BorderSide(color: scheme.error, width: 2),
        ),
      ),
      dropdownMenuTheme: DropdownMenuThemeData(
        textStyle: textTheme.bodyLarge,
        inputDecorationTheme: InputDecorationTheme(
          filled: true,
          fillColor: inputFill,
          contentPadding: const EdgeInsets.symmetric(
            horizontal: 16,
            vertical: 14,
          ),
          border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(12),
            borderSide: BorderSide(color: outlineColor),
          ),
          enabledBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(12),
            borderSide: BorderSide(color: outlineColor),
          ),
          focusedBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(12),
            borderSide: BorderSide(color: scheme.primary, width: 2),
          ),
        ),
        menuStyle: MenuStyle(
          backgroundColor: WidgetStatePropertyAll(menuSurface),
          elevation: const WidgetStatePropertyAll(4),
          shape: WidgetStatePropertyAll(
            RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(14),
              side: BorderSide(color: outlineColor),
            ),
          ),
        ),
      ),
      popupMenuTheme: PopupMenuThemeData(
        color: menuSurface,
        elevation: 4,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(14),
          side: BorderSide(color: outlineColor),
        ),
        textStyle: textTheme.bodyLarge,
      ),
      snackBarTheme: SnackBarThemeData(
        backgroundColor: LastBiteColors.ink,
        contentTextStyle: textTheme.bodyMedium?.copyWith(color: Colors.white),
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      ),
    );
  }
}
