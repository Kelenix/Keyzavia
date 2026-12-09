import 'package:flutter/material.dart';

import 'kz_colors.dart';

/// Light and dark Material 3 themes built from the Keyzavia brand kit.
abstract final class AppTheme {
  static const _display = 'PlusJakartaSans';
  static const _body = 'Inter';

  static const radius = 20.0;
  static const smallRadius = 14.0;

  static ThemeData get light => _build(
    const ColorScheme(
      brightness: Brightness.light,
      primary: KzColors.electricBlue,
      onPrimary: Colors.white,
      primaryContainer: Color(0xFFDCE7FF),
      onPrimaryContainer: KzColors.deepInk,
      secondary: KzColors.freshMint,
      onSecondary: KzColors.deepInk,
      secondaryContainer: Color(0xFFCCF4EE),
      onSecondaryContainer: KzColors.deepInk,
      tertiary: KzColors.coralPop,
      onTertiary: Colors.white,
      error: KzColors.error,
      onError: Colors.white,
      surface: Colors.white,
      onSurface: KzColors.deepInk,
      onSurfaceVariant: KzColors.slate,
      surfaceContainerHighest: KzColors.mist,
      outline: Color(0xFFC9D4E5),
      outlineVariant: KzColors.mist,
    ),
    scaffold: KzColors.iceWhite,
    brand: KzBrandTheme.light,
  );

  static ThemeData get dark => _build(
    const ColorScheme(
      brightness: Brightness.dark,
      primary: KzColors.skyBlue,
      onPrimary: KzColors.night,
      primaryContainer: Color(0xFF1E3F8A),
      onPrimaryContainer: Colors.white,
      secondary: KzColors.freshMint,
      onSecondary: KzColors.night,
      secondaryContainer: Color(0xFF00594D),
      onSecondaryContainer: Colors.white,
      tertiary: KzColors.coralPop,
      onTertiary: KzColors.night,
      error: Color(0xFFFF8A8A),
      onError: KzColors.night,
      surface: KzColors.nightSurface,
      onSurface: Color(0xFFEAF1FB),
      onSurfaceVariant: Color(0xFF9FB0C8),
      surfaceContainerHighest: KzColors.nightOutline,
      outline: Color(0xFF3B5072),
      outlineVariant: KzColors.nightOutline,
    ),
    scaffold: KzColors.night,
    brand: KzBrandTheme.dark,
  );

  static ThemeData _build(
    ColorScheme scheme, {
    required Color scaffold,
    required KzBrandTheme brand,
  }) {
    final base = ThemeData(useMaterial3: true, colorScheme: scheme, fontFamily: _body);
    final text = base.textTheme.copyWith(
      displayLarge: _heading(base.textTheme.displayLarge, FontWeight.w800),
      displayMedium: _heading(base.textTheme.displayMedium, FontWeight.w800),
      displaySmall: _heading(base.textTheme.displaySmall, FontWeight.w800),
      headlineLarge: _heading(base.textTheme.headlineLarge, FontWeight.w800),
      headlineMedium: _heading(base.textTheme.headlineMedium, FontWeight.w700),
      headlineSmall: _heading(base.textTheme.headlineSmall, FontWeight.w700),
      titleLarge: _heading(base.textTheme.titleLarge, FontWeight.w700),
      titleMedium: base.textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w600),
      labelLarge: base.textTheme.labelLarge?.copyWith(fontWeight: FontWeight.w600),
    );
    final rounded = RoundedRectangleBorder(borderRadius: BorderRadius.circular(smallRadius));

    return base.copyWith(
      scaffoldBackgroundColor: scaffold,
      textTheme: text,
      extensions: [brand],
      appBarTheme: AppBarTheme(
        backgroundColor: scaffold,
        foregroundColor: scheme.onSurface,
        elevation: 0,
        scrolledUnderElevation: 0,
        centerTitle: false,
        titleTextStyle: text.titleLarge?.copyWith(color: scheme.onSurface),
      ),
      cardTheme: CardThemeData(
        color: scheme.surface,
        elevation: 0,
        margin: EdgeInsets.zero,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(radius),
          side: BorderSide(color: brand.cardBorder),
        ),
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          minimumSize: const Size(64, 52),
          shape: rounded,
          textStyle: text.labelLarge,
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          minimumSize: const Size(64, 52),
          shape: rounded,
          textStyle: text.labelLarge,
        ),
      ),
      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(shape: rounded, textStyle: text.labelLarge),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: scheme.surface,
        contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(smallRadius),
          borderSide: BorderSide(color: brand.cardBorder),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(smallRadius),
          borderSide: BorderSide(color: brand.cardBorder),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(smallRadius),
          borderSide: BorderSide(color: scheme.primary, width: 1.5),
        ),
      ),
      chipTheme: base.chipTheme.copyWith(
        shape: const StadiumBorder(),
        side: BorderSide(color: brand.cardBorder),
        labelStyle: text.labelLarge,
      ),
      navigationBarTheme: NavigationBarThemeData(
        backgroundColor: scheme.surface,
        indicatorColor: scheme.primaryContainer,
        elevation: 0,
        height: 68,
        // Five tabs leave about 72 dp each on a 360 dp phone: "Mes thèmes" must fit on one line.
        labelTextStyle: WidgetStatePropertyAll(
          text.labelMedium?.copyWith(fontSize: 11, letterSpacing: 0),
        ),
      ),
      snackBarTheme: SnackBarThemeData(
        behavior: SnackBarBehavior.floating,
        shape: rounded,
      ),
      pageTransitionsTheme: const PageTransitionsTheme(
        builders: {TargetPlatform.android: PredictiveBackPageTransitionsBuilder()},
      ),
    );
  }

  static TextStyle? _heading(TextStyle? style, FontWeight weight) =>
      style?.copyWith(fontFamily: _display, fontWeight: weight, letterSpacing: -0.3);
}
