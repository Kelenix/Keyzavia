import 'package:flutter/material.dart';

/// Keyzavia brand palette (INTAKE §2).
abstract final class KzColors {
  static const electricBlue = Color(0xFF2563EB);
  static const freshMint = Color(0xFF00BFA6);
  static const sunshine = Color(0xFFFFD166);
  static const coralPop = Color(0xFFFF6B6B);
  static const iceWhite = Color(0xFFF5F9FF);
  static const deepInk = Color(0xFF14243B);

  static const slate = Color(0xFF5B6B82);
  static const mist = Color(0xFFE3EAF5);
  static const night = Color(0xFF0D1828);
  static const nightSurface = Color(0xFF172840);
  static const nightOutline = Color(0xFF2A3D5A);
  static const skyBlue = Color(0xFF6E9BFF);
  static const error = Color(0xFFD64545);

  static const brandGradient = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [electricBlue, freshMint],
  );
}

/// Brand colors that Material's [ColorScheme] has no slot for.
@immutable
class KzBrandTheme extends ThemeExtension<KzBrandTheme> {
  const KzBrandTheme({
    required this.premium,
    required this.onPremium,
    required this.accent,
    required this.subtleText,
    required this.cardBorder,
  });

  final Color premium;
  final Color onPremium;
  final Color accent;
  final Color subtleText;
  final Color cardBorder;

  static const light = KzBrandTheme(
    premium: KzColors.sunshine,
    onPremium: KzColors.deepInk,
    accent: KzColors.coralPop,
    subtleText: KzColors.slate,
    cardBorder: KzColors.mist,
  );

  static const dark = KzBrandTheme(
    premium: KzColors.sunshine,
    onPremium: KzColors.deepInk,
    accent: KzColors.coralPop,
    subtleText: Color(0xFF9FB0C8),
    cardBorder: KzColors.nightOutline,
  );

  @override
  KzBrandTheme copyWith({
    Color? premium,
    Color? onPremium,
    Color? accent,
    Color? subtleText,
    Color? cardBorder,
  }) {
    return KzBrandTheme(
      premium: premium ?? this.premium,
      onPremium: onPremium ?? this.onPremium,
      accent: accent ?? this.accent,
      subtleText: subtleText ?? this.subtleText,
      cardBorder: cardBorder ?? this.cardBorder,
    );
  }

  @override
  KzBrandTheme lerp(KzBrandTheme? other, double t) {
    if (other == null) return this;
    return KzBrandTheme(
      premium: Color.lerp(premium, other.premium, t)!,
      onPremium: Color.lerp(onPremium, other.onPremium, t)!,
      accent: Color.lerp(accent, other.accent, t)!,
      subtleText: Color.lerp(subtleText, other.subtleText, t)!,
      cardBorder: Color.lerp(cardBorder, other.cardBorder, t)!,
    );
  }
}

extension KzThemeContext on BuildContext {
  KzBrandTheme get brand => Theme.of(this).extension<KzBrandTheme>()!;
}
