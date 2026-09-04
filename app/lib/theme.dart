import 'package:flutter/material.dart';

/// Visual language for the app.
///
/// Two constraints from docs/02_Requirements.md N-03 drive everything here:
/// many users are older, and many will read outdoors in bright sun. So:
/// large base text, high contrast, generous tap targets. Nothing subtle,
/// nothing low-contrast, no thin greys on white.
class AppTheme {
  static const seed = Color(0xFF3D6B35); // leaf green
  static const ink = Color(0xFF1C1A15);
  static const muted = Color(0xFF6B6558);
  static const surface = Color(0xFFF6F5F1);
  static const card = Colors.white;
  static const line = Color(0xFFE0DCD2);
  static const warn = Color(0xFF8A5A00);
  static const warnBg = Color(0xFFFDF4E3);

  static ThemeData build() {
    final base = ThemeData(
      useMaterial3: true,
      colorScheme: ColorScheme.fromSeed(
        seedColor: seed,
        brightness: Brightness.light,
      ),
      scaffoldBackgroundColor: surface,
    );

    return base.copyWith(
      textTheme: base.textTheme
          .apply(
            // Nirmala UI carries Devanagari on Android; the fallback chain
            // matters because a missing glyph renders as an empty box rather
            // than as a wrong font.
            fontFamilyFallback: const ['Nirmala UI', 'Noto Sans Devanagari'],
            bodyColor: ink,
            displayColor: ink,
          )
          // Sizes are set explicitly rather than with `fontSizeFactor`: that
          // parameter asserts when any style in the theme has a null fontSize,
          // which crashes at startup. Explicit sizes are also predictable, and
          // they leave the user's own system font-scale setting free to apply
          // on top — important, since our users are exactly the people likely
          // to have turned it up.
          .copyWith(
            bodyLarge: base.textTheme.bodyLarge?.copyWith(fontSize: 18),
            bodyMedium: base.textTheme.bodyMedium?.copyWith(fontSize: 16),
            bodySmall: base.textTheme.bodySmall?.copyWith(fontSize: 14),
            titleLarge: base.textTheme.titleLarge?.copyWith(fontSize: 24),
            titleMedium: base.textTheme.titleMedium?.copyWith(fontSize: 18),
            labelLarge: base.textTheme.labelLarge?.copyWith(fontSize: 16),
          ),
      appBarTheme: const AppBarTheme(
        backgroundColor: card,
        foregroundColor: ink,
        elevation: 0,
        scrolledUnderElevation: 1,
        centerTitle: false,
      ),
      cardTheme: CardThemeData(
        color: card,
        elevation: 0,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(14),
          side: const BorderSide(color: line),
        ),
        margin: EdgeInsets.zero,
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: surface,
        contentPadding:
            const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: line),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: line),
        ),
      ),
      navigationBarTheme: NavigationBarThemeData(
        backgroundColor: card,
        indicatorColor: seed.withValues(alpha: 0.14),
        height: 68,
        labelBehavior: NavigationDestinationLabelBehavior.alwaysShow,
      ),
    );
  }
}
