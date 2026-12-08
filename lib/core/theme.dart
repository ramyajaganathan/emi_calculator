import 'package:flutter/material.dart';

class AppTheme {
  static const _primary = Color(0xFF1E3A5F);
  static const _interest = Color(0xFFD9822B);
  static const _pageBackground = Color(0xFFF4F6F9);
  static const _fieldFill = Color(0xFFF1F3F7);
  static const _border = Color(0xFFE3E7ED);

  static final ThemeData light = _buildLightTheme();

  static ThemeData _buildLightTheme() {
    final scheme = ColorScheme.fromSeed(
      seedColor: _primary,
      tertiary: _interest,
      surface: Colors.white,
      surfaceContainerHighest: _fieldFill,
      outlineVariant: _border,
    );
    final fieldRadius = BorderRadius.circular(14);

    return ThemeData(
      useMaterial3: true,
      colorScheme: scheme,
      scaffoldBackgroundColor: _pageBackground,
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: scheme.surfaceContainerHighest,
        contentPadding:
            const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
        hintStyle: TextStyle(
          color: scheme.onSurfaceVariant.withAlpha(150),
          fontSize: 16,
          fontWeight: FontWeight.w400,
        ),
        helperStyle: TextStyle(
          color: scheme.onSurfaceVariant,
          fontSize: 12,
        ),
        suffixStyle: TextStyle(
          color: scheme.onSurfaceVariant,
          fontWeight: FontWeight.w600,
          fontSize: 14,
        ),
        border: OutlineInputBorder(
          borderRadius: fieldRadius,
          borderSide: BorderSide.none,
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: fieldRadius,
          borderSide: BorderSide(color: scheme.outlineVariant, width: 1.5),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: fieldRadius,
          borderSide: BorderSide(color: scheme.primary, width: 2),
        ),
        errorBorder: OutlineInputBorder(
          borderRadius: fieldRadius,
          borderSide: BorderSide(color: scheme.error),
        ),
        focusedErrorBorder: OutlineInputBorder(
          borderRadius: fieldRadius,
          borderSide: BorderSide(color: scheme.error, width: 2),
        ),
      ),
      cardTheme: CardThemeData(
        color: scheme.surface,
        elevation: 0,
        margin: EdgeInsets.zero,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(20),
          side: BorderSide(color: scheme.outlineVariant),
        ),
      ),
    );
  }
}
