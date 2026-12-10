import 'dart:ui';

import 'studio_style.dart';

/// A theme made in the Studio. It stays on the phone (H11) in its own folder: `studio.json`
/// ([toJson]), the photo as chosen (`photo.jpg`, to crop it again), the cropped background and its
/// picture (`picture.png`, drawn by the keyboard).
class StudioTheme {
  const StudioTheme({
    required this.id,
    required this.name,
    required this.updatedAt,
    this.style = const StudioStyle(),
    this.photoSize,
    this.crop = const PhotoCrop(),
  });

  factory StudioTheme.fromJson(Map<String, Object?> json) {
    final photo = json['photo'] as Map<String, Object?>?;
    return StudioTheme(
      id: json['id']! as String,
      name: json['name']! as String,
      updatedAt: DateTime.parse(json['updatedAt']! as String),
      style: StudioStyle.fromJson(json['style']! as Map<String, Object?>),
      photoSize: photo == null
          ? null
          : Size((photo['width']! as num).toDouble(), (photo['height']! as num).toDouble()),
      crop: photo == null ? const PhotoCrop() : PhotoCrop.fromJson(photo),
    );
  }

  static const file = 'studio.json';
  static const photoFile = 'photo.jpg';
  static const pictureFile = 'picture.png';

  /// What the keyboard shows is saved as this key ('theme.applied'): never a catalog slug, which
  /// has no colon.
  static const appliedPrefix = 'studio:';

  final String id;
  final String name;
  final DateTime updatedAt;
  final StudioStyle style;

  /// Size of `photo.jpg` in pixels; null until a photo is chosen.
  final Size? photoSize;
  final PhotoCrop crop;

  String get appliedKey => '$appliedPrefix$id';

  Map<String, Object?> toJson() => {
    'id': id,
    'name': name,
    'updatedAt': updatedAt.toUtc().toIso8601String(),
    'style': style.toJson(),
    if (photoSize case final size?)
      'photo': {'width': size.width, 'height': size.height, ...crop.toJson()},
  };

  StudioTheme copyWith({
    String? name,
    DateTime? updatedAt,
    StudioStyle? style,
    Size? photoSize,
    PhotoCrop? crop,
  }) => StudioTheme(
    id: id,
    name: name ?? this.name,
    updatedAt: updatedAt ?? this.updatedAt,
    style: style ?? this.style,
    photoSize: photoSize ?? this.photoSize,
    crop: crop ?? this.crop,
  );
}

/// Where the keyboard sits on the photo (step 2 of INTAKE §9): [zoom] from 1 (the largest part of
/// the photo that has the keyboard's proportions) to [maxZoom], around [center], a fraction of
/// the photo's width and height.
class PhotoCrop {
  const PhotoCrop({this.zoom = 1, this.center = const Offset(0.5, 0.5)});

  factory PhotoCrop.fromJson(Map<String, Object?> json) => PhotoCrop(
    zoom: (json['zoom'] as num?)?.toDouble() ?? 1,
    center: Offset(
      (json['centerX'] as num?)?.toDouble() ?? 0.5,
      (json['centerY'] as num?)?.toDouble() ?? 0.5,
    ),
  );

  static const maxZoom = 4.0;

  final double zoom;
  final Offset center;

  /// The part of a [photo] (pixels) shown by a keyboard of proportions [aspect] (width / height),
  /// always inside the photo.
  Rect area(Size photo, double aspect) {
    var width = photo.width;
    var height = photo.height;
    if (width / height > aspect) {
      width = height * aspect;
    } else {
      height = width / aspect;
    }
    width /= zoom;
    height /= zoom;
    final x = (center.dx * photo.width).clamp(width / 2, photo.width - width / 2);
    final y = (center.dy * photo.height).clamp(height / 2, photo.height - height / 2);
    return Rect.fromCenter(center: Offset(x, y), width: width, height: height);
  }

  /// After a pinch of [scale] and a move of [shift] pixels of the photo, the center kept inside.
  PhotoCrop moved(Size photo, double aspect, {double scale = 1, Offset shift = Offset.zero}) {
    final zoomed = PhotoCrop(
      zoom: (zoom * scale).clamp(1, maxZoom),
      center: center + Offset(shift.dx / photo.width, shift.dy / photo.height),
    );
    final kept = zoomed.area(photo, aspect).center;
    return PhotoCrop(
      zoom: zoomed.zoom,
      center: Offset(kept.dx / photo.width, kept.dy / photo.height),
    );
  }

  Map<String, Object?> toJson() => {'zoom': zoom, 'centerX': center.dx, 'centerY': center.dy};
}

/// Free limits of the Studio (H6), set in the back-office (`free_limits`); Keyzavia Plus lifts
/// them ([plus]).
class StudioLimits {
  const StudioLimits({
    this.themes = 3,
    this.gradientColors = 2,
    this.shapes = const {KeyShape.rounded, KeyShape.square, KeyShape.pill},
    this.radialGradients = false,
    this.advancedEffects = false,
  });

  /// [json]: the `free_limits` setting; what is missing or unreadable keeps its default.
  factory StudioLimits.fromJson(Object? json) {
    const defaults = StudioLimits();
    if (json is! Map) return defaults;
    final shapes = json['keyShapes'];
    return StudioLimits(
      themes: (json['customThemes'] as num?)?.toInt() ?? defaults.themes,
      gradientColors: (json['gradientColors'] as num?)?.toInt() ?? defaults.gradientColors,
      shapes: shapes is List
          ? {...KeyShape.values.where((shape) => shapes.contains(shape.name))}
          : defaults.shapes,
      radialGradients: json['radialGradients'] as bool? ?? defaults.radialGradients,
      advancedEffects: json['advancedEffects'] as bool? ?? defaults.advancedEffects,
    );
  }

  /// No limit: Keyzavia Plus (ADR-050).
  static const plus = StudioLimits(
    themes: 1 << 30,
    gradientColors: StudioStyle.maxGradientColors,
    shapes: {...KeyShape.values},
    radialGradients: true,
    advancedEffects: true,
  );

  /// Themes the user can create.
  final int themes;

  /// Colors of a free gradient: multicolor gradients come with Plus, like radial ones.
  final int gradientColors;
  final bool radialGradients;
  final Set<KeyShape> shapes;

  /// The glow and ripple key effects.
  final bool advancedEffects;

  bool allowsEffect(PressEffect effect) =>
      advancedEffects || effect == PressEffect.none || effect == PressEffect.pop;
}
