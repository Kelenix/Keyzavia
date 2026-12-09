import 'dart:ui';

enum BackgroundKind { color, gradient, image }

/// Key shapes of the theme schema, in the order the Studio shows them.
enum KeyShape { rounded, square, pill, soft, circle, outline, underline, bubble }

enum PressEffect { none, pop, glow, ripple }

/// Everything the Studio edits in a theme (INTAKE §9). [toThemeJson] gives the configuration the
/// keyboard reads (shared/theme-schema, schemaVersion 1); [toJson] keeps every choice, also those
/// not in use (the gradient while a photo is shown), so that the user can go back to them.
class StudioStyle {
  const StudioStyle({
    this.background = BackgroundKind.color,
    this.color = const Color(0xFF1E2228),
    this.gradient = const [Color(0xFF7C3AED), Color(0xFFEC4899)],
    this.radial = false,
    this.angle = 135,
    this.brightness = 0,
    this.shape = KeyShape.rounded,
    this.keyColor = const Color(0xFFFFFFFF),
    this.keyOpacity = 0.16,
    this.specialKeyColor = const Color(0xFF9CA3AF),
    this.textColor = const Color(0xFFFFFFFF),
    this.accentColor = const Color(0xFFA78BFA),
    this.borderColor = const Color(0xFFFFFFFF),
    this.borderWidth = 0,
    this.shadow = false,
    this.effect = PressEffect.pop,
    this.font = defaultFont,
    this.sound,
    this.volume = 0.6,
    this.vibration = true,
    this.vibrationStrength = 0.5,
  });

  factory StudioStyle.fromJson(Map<String, Object?> json) {
    const defaults = StudioStyle();
    T pick<T extends Enum>(List<T> values, String key, T fallback) =>
        values.where((value) => value.name == json[key]).firstOrNull ?? fallback;
    Color color(String key, Color fallback) =>
        json[key] is int ? Color(json[key]! as int) : fallback;
    double number(String key, double fallback) => (json[key] as num?)?.toDouble() ?? fallback;
    final gradient = [
      for (final value in json['gradient'] as List? ?? const []) Color(value as int),
    ];
    return StudioStyle(
      background: pick(BackgroundKind.values, 'background', defaults.background),
      color: color('color', defaults.color),
      gradient: gradient.length >= 2 ? gradient : defaults.gradient,
      radial: json['radial'] == true,
      angle: number('angle', defaults.angle),
      brightness: number('brightness', defaults.brightness),
      shape: pick(KeyShape.values, 'shape', defaults.shape),
      keyColor: color('keyColor', defaults.keyColor),
      keyOpacity: number('keyOpacity', defaults.keyOpacity),
      specialKeyColor: color('specialKeyColor', defaults.specialKeyColor),
      textColor: color('textColor', defaults.textColor),
      accentColor: color('accentColor', defaults.accentColor),
      borderColor: color('borderColor', defaults.borderColor),
      borderWidth: number('borderWidth', defaults.borderWidth),
      shadow: json['shadow'] == true,
      effect: pick(PressEffect.values, 'effect', defaults.effect),
      font: json['font'] as String? ?? defaultFont,
      sound: json['sound'] as String?,
      volume: number('volume', defaults.volume),
      vibration: json['vibration'] != false,
      vibrationStrength: number('vibrationStrength', defaults.vibrationStrength),
    );
  }

  /// Inter ships with the app and the keyboard; other fonts come from the catalog.
  static const defaultFont = 'inter';

  /// Name of the cropped photo in the theme's folder, for a photo background.
  static const backgroundFile = 'background.jpg';

  /// The gradient's colors (2 to 4) and the key border's width (dp) allowed by the theme schema.
  static const maxGradientColors = 4;
  static const maxBorderWidth = 4.0;

  final BackgroundKind background;
  final Color color;
  final List<Color> gradient;
  final bool radial;

  /// Direction of a linear gradient, in degrees.
  final double angle;

  /// From -1 (darker) to 1 (lighter); applied over a photo.
  final double brightness;
  final KeyShape shape;
  final Color keyColor;

  /// From 0 (invisible keys) to 1 (opaque keys); the Studio shows its opposite, the transparency.
  final double keyOpacity;
  final Color specialKeyColor;
  final Color textColor;

  /// Highlighted suggestion and selected tabs of the emoji and sticker panels.
  final Color accentColor;
  final Color borderColor;
  final double borderWidth;
  final bool shadow;
  final PressEffect effect;

  /// Font slug of the catalog.
  final String font;

  /// Sound slug of the catalog; null: keys make no sound of their own.
  final String? sound;
  final double volume;
  final bool vibration;
  final double vibrationStrength;

  Map<String, Object?> toThemeJson() => {
    'schemaVersion': 1,
    'background': {
      'type': background.name,
      'color': _hex(color),
      if (background == BackgroundKind.gradient)
        'gradient': {
          'kind': radial ? 'radial' : 'linear',
          'colors': [for (final color in gradient) _hex(color)],
          'angle': angle.round(),
        },
      if (background == BackgroundKind.image) ...{
        'image': backgroundFile,
        'brightness': _round(brightness),
      },
    },
    'keys': {
      'shape': shape.name,
      'color': _hex(keyColor),
      'opacity': _round(keyOpacity),
      if (borderWidth > 0) 'border': {'color': _hex(borderColor), 'width': _round(borderWidth)},
      'shadow': shadow,
    },
    'specialKeys': {'color': _hex(specialKeyColor), 'textColor': _hex(textColor)},
    'text': {'color': _hex(textColor), 'font': font},
    'suggestionBar': {'highlightColor': _hex(accentColor)},
    'effects': {'press': effect.name},
    if (sound case final sound?) 'sound': {'id': sound, 'volume': _round(volume)},
    'haptics': {'enabled': vibration, 'intensity': _round(vibrationStrength)},
  };

  Map<String, Object?> toJson() => {
    'background': background.name,
    'color': color.toARGB32(),
    'gradient': [for (final color in gradient) color.toARGB32()],
    'radial': radial,
    'angle': angle,
    'brightness': brightness,
    'shape': shape.name,
    'keyColor': keyColor.toARGB32(),
    'keyOpacity': keyOpacity,
    'specialKeyColor': specialKeyColor.toARGB32(),
    'textColor': textColor.toARGB32(),
    'accentColor': accentColor.toARGB32(),
    'borderColor': borderColor.toARGB32(),
    'borderWidth': borderWidth,
    'shadow': shadow,
    'effect': effect.name,
    'font': font,
    'sound': sound,
    'volume': volume,
    'vibration': vibration,
    'vibrationStrength': vibrationStrength,
  };

  /// Changes some choices; [sound] takes a function because null is a choice (no sound).
  StudioStyle copyWith({
    BackgroundKind? background,
    Color? color,
    List<Color>? gradient,
    bool? radial,
    double? angle,
    double? brightness,
    KeyShape? shape,
    Color? keyColor,
    double? keyOpacity,
    Color? specialKeyColor,
    Color? textColor,
    Color? accentColor,
    Color? borderColor,
    double? borderWidth,
    bool? shadow,
    PressEffect? effect,
    String? font,
    String? Function()? sound,
    double? volume,
    bool? vibration,
    double? vibrationStrength,
  }) => StudioStyle(
    background: background ?? this.background,
    color: color ?? this.color,
    gradient: gradient ?? this.gradient,
    radial: radial ?? this.radial,
    angle: angle ?? this.angle,
    brightness: brightness ?? this.brightness,
    shape: shape ?? this.shape,
    keyColor: keyColor ?? this.keyColor,
    keyOpacity: keyOpacity ?? this.keyOpacity,
    specialKeyColor: specialKeyColor ?? this.specialKeyColor,
    textColor: textColor ?? this.textColor,
    accentColor: accentColor ?? this.accentColor,
    borderColor: borderColor ?? this.borderColor,
    borderWidth: borderWidth ?? this.borderWidth,
    shadow: shadow ?? this.shadow,
    effect: effect ?? this.effect,
    font: font ?? this.font,
    sound: sound == null ? this.sound : sound(),
    volume: volume ?? this.volume,
    vibration: vibration ?? this.vibration,
    vibrationStrength: vibrationStrength ?? this.vibrationStrength,
  );

  /// `#RRGGBB`, or `#RRGGBBAA` when the color is see-through.
  static String _hex(Color color) {
    final argb = color.toARGB32();
    String part(int shift) => ((argb >> shift) & 0xFF).toRadixString(16).padLeft(2, '0');
    final alpha = argb >>> 24;
    return '#${part(16)}${part(8)}${part(0)}${alpha == 0xFF ? '' : part(24)}'.toUpperCase();
  }

  static double _round(double value) => (value * 100).round() / 100;
}
