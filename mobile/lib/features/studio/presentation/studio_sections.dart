import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../app/theme/app_theme.dart';
import '../../../core/platform/keyboard_bridge.dart';
import '../../../l10n/app_localizations.dart';
import '../../catalog/application/catalog_providers.dart';
import '../../catalog/domain/catalog.dart';
import '../../catalog/presentation/catalog_widgets.dart';
import '../../content/application/keyboard_content.dart';
import '../../content/presentation/content_widgets.dart';
import '../../keyboard/application/keyboard_providers.dart';
import '../application/studio_providers.dart';
import '../domain/studio_style.dart';
import '../domain/studio_theme.dart';
import 'photo_crop_dialog.dart';
import 'studio_controls.dart';

/// The steps of INTAKE §9, in its order: each tab of the editor is one of them or a few.
enum StudioSection { background, colors, keys, font, sound }

/// A tab of the editor of the theme [id] (null: a new one). [keyboard] is the keyboard's size in
/// pixels, the size of a photo background.
class StudioSectionView extends ConsumerWidget {
  const StudioSectionView({
    super.key,
    required this.section,
    required this.id,
    required this.keyboard,
  });

  final StudioSection section;
  final String? id;
  final Size keyboard;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final draft = ref.watch(studioEditorProvider(id)).requireValue;
    final editor = ref.read(studioEditorProvider(id).notifier);
    final limits = ref.watch(studioLimitsProvider);
    final l10n = AppLocalizations.of(context);
    final style = draft.style;
    final settings = ref.watch(keyboardSettingsProvider).value;
    final content = ref.read(keyboardContentProvider);
    void change(StudioStyle Function(StudioStyle style) update) => editor.change(update);
    void run(Future<void> Function() action) => runContentAction(context, action);
    final children = switch (section) {
      StudioSection.background => _background(context, l10n, draft, editor, limits),
      StudioSection.colors => [
        ColorTile(
          title: l10n.studioKeyColor,
          color: style.keyColor,
          onChanged: (c) => change((s) => s.copyWith(keyColor: c)),
        ),
        ColorTile(
          title: l10n.studioTextColor,
          color: style.textColor,
          onChanged: (c) => change((s) => s.copyWith(textColor: c)),
        ),
        ColorTile(
          title: l10n.studioSpecialKeyColor,
          color: style.specialKeyColor,
          onChanged: (c) => change((s) => s.copyWith(specialKeyColor: c)),
        ),
        ColorTile(
          title: l10n.studioAccentColor,
          color: style.accentColor,
          onChanged: (c) => change((s) => s.copyWith(accentColor: c)),
        ),
      ],
      StudioSection.keys => [
        _Title(l10n.studioShape),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16),
          child: Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              for (final shape in KeyShape.values)
                _ShapeOption(
                  shape: shape,
                  label: _shapeName(l10n, shape),
                  selected: style.shape == shape,
                  locked: !limits.shapes.contains(shape),
                  onTap: () => change((s) => s.copyWith(shape: shape)),
                ),
            ],
          ),
        ),
        StudioSlider(
          title: l10n.studioTransparency,
          value: 1 - style.keyOpacity,
          onChanged: (value) => change((s) => s.copyWith(keyOpacity: 1 - value)),
        ),
        StudioSlider(
          title: l10n.studioBorder,
          value: style.borderWidth,
          max: StudioStyle.maxBorderWidth,
          divisions: StudioStyle.maxBorderWidth.round(),
          format: (width) => width == 0 ? l10n.studioNone : '${width.round()}',
          onChanged: (width) => change((s) => s.copyWith(borderWidth: width)),
        ),
        if (style.borderWidth > 0)
          ColorTile(
            title: l10n.studioBorderColor,
            color: style.borderColor,
            onChanged: (c) => change((s) => s.copyWith(borderColor: c)),
          ),
        SwitchListTile(
          title: Text(l10n.studioShadow),
          value: style.shadow,
          onChanged: (shadow) => change((s) => s.copyWith(shadow: shadow)),
        ),
        _Title(l10n.studioEffect),
        StudioChoices<PressEffect>(
          options: PressEffect.values,
          selected: style.effect,
          label: (effect) => _effectName(l10n, effect),
          locked: (effect) => !limits.allowsEffect(effect),
          onSelected: (effect) => change((s) => s.copyWith(effect: effect)),
        ),
      ],
      StudioSection.font => [
        if (settings?.keyFont != null)
          _Overridden(
            l10n.studioFontOverridden,
            action: l10n.studioUseThemeFont,
            onPressed: () => run(() => content.useFont(null)),
          ),
        for (final font in ref.watch(catalogProvider).value?.catalog.fonts ?? const <CatalogFont>[])
          ContentChoiceTile(
            item: font,
            title: font.family,
            subtitle: font.preview == null
                ? null
                : Padding(
                    padding: const EdgeInsets.only(top: 4),
                    child: Align(
                      alignment: Alignment.centerLeft,
                      child: ClipRRect(
                        borderRadius: BorderRadius.circular(AppTheme.smallRadius),
                        child: SizedBox(
                          height: 56,
                          child: AspectRatio(aspectRatio: 3, child: CatalogImage(font.preview)),
                        ),
                      ),
                    ),
                  ),
            selected: style.font == font.slug,
            onChoose: () => run(() => editor.useFont(font)),
          ),
      ],
      StudioSection.sound => [
        if (settings?.soundId != null)
          _Overridden(
            l10n.studioSoundOverridden,
            action: l10n.studioUseThemeSound,
            onPressed: () => run(() => content.useSound(null)),
          ),
        ContentChoiceTile(
          title: l10n.studioNoSound,
          selected: style.sound == null,
          onChoose: () => run(() => editor.useSound(null)),
        ),
        for (final sound
            in ref.watch(catalogProvider).value?.catalog.sounds ?? const <CatalogSound>[])
          ContentChoiceTile(
            item: sound,
            title: sound.name.of(Localizations.localeOf(context).languageCode),
            selected: style.sound == sound.slug,
            onChoose: () => run(() => editor.useSound(sound)),
            action: IconButton(
              tooltip: l10n.playSound(sound.name.of(Localizations.localeOf(context).languageCode)),
              icon: const Icon(Icons.play_circle_outline_rounded),
              onPressed: () => run(() => content.preview(sound)),
            ),
          ),
        StudioSlider(
          title: l10n.studioVolume,
          value: style.volume,
          onChanged: style.sound == null
              ? null
              : (volume) => change((s) => s.copyWith(volume: volume)),
        ),
        if (ref.watch(platformInfoProvider).hasVibrator) ...[
          const Divider(),
          SwitchListTile(
            title: Text(l10n.studioVibration),
            value: style.vibration,
            onChanged: (on) => change((s) => s.copyWith(vibration: on)),
          ),
          StudioSlider(
            title: l10n.studioVibrationStrength,
            value: style.vibrationStrength,
            onChanged: style.vibration
                ? (strength) => change((s) => s.copyWith(vibrationStrength: strength))
                : null,
          ),
        ],
      ],
    };
    return ListView(padding: const EdgeInsets.only(top: 8, bottom: 24), children: children);
  }

  /// Steps 1 to 3: a photo, cropped and lightened or darkened, a color or a gradient.
  List<Widget> _background(
    BuildContext context,
    AppLocalizations l10n,
    StudioDraft draft,
    StudioEditor editor,
    StudioLimits limits,
  ) {
    final style = draft.style;
    void change(StudioStyle Function(StudioStyle style) update) => editor.change(update);
    Future<void> photo(Future<void> Function() action) async {
      final messenger = ScaffoldMessenger.of(context);
      try {
        await action();
      } on UnreadablePhoto {
        messenger.showSnackBar(SnackBar(content: Text(l10n.studioPhotoUnreadable)));
      }
    }

    Future<void> pick() => photo(() => editor.pickPhoto(keyboard));
    Future<void> reframe() => photo(() async {
      final crop = await showPhotoCrop(
        context,
        photo: draft.photo!,
        photoSize: draft.theme.photoSize!,
        crop: draft.theme.crop,
        aspect: keyboard.aspectRatio,
      );
      if (crop != null) await editor.crop(crop, keyboard);
    });
    return [
      Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16),
        child: SegmentedButton<BackgroundKind>(
          segments: [
            ButtonSegment(
              value: BackgroundKind.image,
              icon: const Icon(Icons.photo_outlined),
              label: Text(l10n.studioPhoto),
            ),
            ButtonSegment(
              value: BackgroundKind.color,
              icon: const Icon(Icons.palette_outlined),
              label: Text(l10n.studioColor),
            ),
            ButtonSegment(
              value: BackgroundKind.gradient,
              icon: const Icon(Icons.gradient_rounded),
              label: Text(l10n.studioGradient),
            ),
          ],
          selected: {style.background},
          onSelectionChanged: (kinds) => kinds.single == BackgroundKind.image && draft.photo == null
              ? pick()
              : change((s) => s.copyWith(background: kinds.single)),
        ),
      ),
      const SizedBox(height: 16),
      ...switch (style.background) {
        BackgroundKind.image => [
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                if (draft.photo == null)
                  FilledButton.icon(
                    onPressed: pick,
                    icon: const Icon(Icons.add_photo_alternate_outlined),
                    label: Text(l10n.studioChoosePhoto),
                  )
                else ...[
                  OutlinedButton.icon(
                    onPressed: pick,
                    icon: const Icon(Icons.photo_library_outlined),
                    label: Text(l10n.studioChangePhoto),
                  ),
                  OutlinedButton.icon(
                    onPressed: reframe,
                    icon: const Icon(Icons.crop_rounded),
                    label: Text(l10n.studioReframe),
                  ),
                ],
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
            child: Text(l10n.studioPhotoPrivate, style: Theme.of(context).textTheme.bodySmall),
          ),
          StudioSlider(
            title: l10n.studioBrightness,
            value: style.brightness,
            min: -1,
            divisions: 40,
            onChanged: draft.photo == null
                ? null
                : (value) => change((s) => s.copyWith(brightness: value)),
          ),
        ],
        BackgroundKind.color => [
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: PaletteGrid(
              selected: style.color,
              onSelected: (c) => change((s) => s.copyWith(color: c)),
            ),
          ),
        ],
        BackgroundKind.gradient => [
          for (final (index, color) in style.gradient.indexed)
            ListTile(
              leading: ColorDot(color),
              title: Text(l10n.studioGradientColor(index + 1)),
              trailing: index < 2
                  ? null
                  : IconButton(
                      tooltip: l10n.delete,
                      icon: const Icon(Icons.close_rounded),
                      onPressed: () =>
                          change((s) => s.copyWith(gradient: [...s.gradient]..removeAt(index))),
                    ),
              onTap: () async {
                final chosen = await pickColor(context, l10n.studioGradientColor(index + 1), color);
                if (chosen != null) {
                  change((s) => s.copyWith(gradient: [...s.gradient]..[index] = chosen));
                }
              },
            ),
          if (style.gradient.length < StudioStyle.maxGradientColors)
            ListTile(
              leading: const Icon(Icons.add_rounded),
              title: Text(l10n.studioAddColor),
              trailing: style.gradient.length >= limits.gradientColors ? const PlusIcon() : null,
              onTap: () => style.gradient.length >= limits.gradientColors
                  ? showPlusOnly(context)
                  : change((s) => s.copyWith(gradient: [...s.gradient, s.gradient.last])),
            ),
          StudioChoices<bool>(
            options: const [false, true],
            selected: style.radial,
            label: (radial) => radial ? l10n.studioRadial : l10n.studioLinear,
            locked: (radial) => radial && !limits.radialGradients,
            onSelected: (radial) => change((s) => s.copyWith(radial: radial)),
          ),
          if (!style.radial)
            StudioSlider(
              title: l10n.studioAngle,
              value: style.angle,
              max: 360,
              divisions: 24,
              format: (angle) => '${angle.round()}°',
              onChanged: (angle) => change((s) => s.copyWith(angle: angle)),
            ),
        ],
      },
    ];
  }

  static String _shapeName(AppLocalizations l10n, KeyShape shape) => switch (shape) {
    KeyShape.rounded => l10n.shapeRounded,
    KeyShape.square => l10n.shapeSquare,
    KeyShape.pill => l10n.shapePill,
    KeyShape.soft => l10n.shapeSoft,
    KeyShape.circle => l10n.shapeCircle,
    KeyShape.outline => l10n.shapeOutline,
    KeyShape.underline => l10n.shapeUnderline,
    KeyShape.bubble => l10n.shapeBubble,
  };

  static String _effectName(AppLocalizations l10n, PressEffect effect) => switch (effect) {
    PressEffect.none => l10n.studioNone,
    PressEffect.pop => l10n.effectPop,
    PressEffect.glow => l10n.effectGlow,
    PressEffect.ripple => l10n.effectRipple,
  };
}

/// The user's own choice in Fonts or Sounds, which the keyboard shows instead of the theme's.
class _Overridden extends StatelessWidget {
  const _Overridden(this.text, {required this.action, required this.onPressed});

  final String text;
  final String action;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) => Card(
    margin: const EdgeInsets.fromLTRB(16, 0, 16, 8),
    child: Padding(
      padding: const EdgeInsets.fromLTRB(16, 12, 8, 4),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(text),
          Align(
            alignment: Alignment.centerRight,
            child: TextButton(onPressed: onPressed, child: Text(action)),
          ),
        ],
      ),
    ),
  );
}

class _Title extends StatelessWidget {
  const _Title(this.text);

  final String text;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
    child: Text(text, style: Theme.of(context).textTheme.titleSmall),
  );
}

/// A key drawn in [shape], with its name; those of Keyzavia Plus carry a lock.
class _ShapeOption extends StatelessWidget {
  const _ShapeOption({
    required this.shape,
    required this.label,
    required this.selected,
    required this.locked,
    required this.onTap,
  });

  final KeyShape shape;
  final String label;
  final bool selected;
  final bool locked;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final ink = scheme.onSurfaceVariant;
    final key = switch (shape) {
      KeyShape.underline => BoxDecoration(
        border: Border(bottom: BorderSide(color: ink, width: 3)),
      ),
      KeyShape.circle => BoxDecoration(color: ink, shape: BoxShape.circle),
      KeyShape.outline => BoxDecoration(
        border: Border.all(color: ink, width: 2),
        borderRadius: BorderRadius.circular(5),
      ),
      // Radii of KeyboardTheme.kt's shapes, scaled to this small key.
      _ => BoxDecoration(
        color: ink,
        borderRadius: BorderRadius.circular(switch (shape) {
          KeyShape.square => 1,
          KeyShape.pill => 14,
          KeyShape.soft => 9,
          KeyShape.bubble => 12,
          _ => 5,
        }),
      ),
    };
    return Semantics(
      button: true,
      selected: selected,
      label: locked ? '$label, ${AppLocalizations.of(context).premiumIncluded}' : label,
      excludeSemantics: true,
      child: InkWell(
        onTap: locked ? () => showPlusOnly(context) : onTap,
        borderRadius: BorderRadius.circular(12),
        child: Container(
          width: 76,
          padding: const EdgeInsets.symmetric(vertical: 8),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(12),
            border: Border.all(
              color: selected ? scheme.primary : scheme.outlineVariant,
              width: selected ? 2 : 1,
            ),
          ),
          child: Column(
            children: [
              SizedBox(
                height: 30,
                child: Stack(
                  clipBehavior: Clip.none,
                  children: [
                    Container(
                      width: shape == KeyShape.circle ? 28 : 36,
                      height: 28,
                      decoration: key,
                    ),
                    if (locked) const Positioned(right: -14, top: -6, child: PlusIcon()),
                  ],
                ),
              ),
              const SizedBox(height: 6),
              Text(label, style: Theme.of(context).textTheme.labelSmall),
            ],
          ),
        ),
      ),
    );
  }
}
