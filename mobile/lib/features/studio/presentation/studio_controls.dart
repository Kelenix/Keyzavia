import 'package:flutter/material.dart';

import 'package:go_router/go_router.dart';

import '../../../app/router.dart';
import '../../../app/theme/kz_colors.dart';
import '../../../l10n/app_localizations.dart';

/// The Studio's colors (INTAKE §9, standard colors): neutrals, then warm, green and blue, purple
/// and pink, from light to dark.
const studioPalette = <Color>[
  Color(0xFFFFFFFF),
  Color(0xFFE5E7EB),
  Color(0xFF9CA3AF),
  Color(0xFF4B5563),
  Color(0xFF1E2228),
  Color(0xFF000000),
  Color(0xFFFECACA),
  Color(0xFFF87171),
  Color(0xFFDC2626),
  Color(0xFFFDBA74),
  Color(0xFFF97316),
  Color(0xFFFACC15),
  Color(0xFFBBF7D0),
  Color(0xFF22C55E),
  Color(0xFF0F766E),
  Color(0xFFBAE6FD),
  Color(0xFF0EA5E9),
  Color(0xFF1D4ED8),
  Color(0xFFDDD6FE),
  Color(0xFFA78BFA),
  Color(0xFF7C3AED),
  Color(0xFFFBCFE8),
  Color(0xFFEC4899),
  Color(0xFF831843),
];

/// Tells that an option comes with Keyzavia Plus, with the way to it.
void showPlusOnly(BuildContext context) {
  final l10n = AppLocalizations.of(context);
  final router = GoRouter.of(context);
  ScaffoldMessenger.of(context)
    ..hideCurrentSnackBar()
    ..showSnackBar(
      SnackBar(
        content: Text(l10n.premiumIncluded),
        action: SnackBarAction(
          label: l10n.plusDiscover,
          onPressed: () => router.push(Routes.premium),
        ),
      ),
    );
}

/// Marks an option of Keyzavia Plus.
class PlusIcon extends StatelessWidget {
  const PlusIcon({super.key});

  @override
  Widget build(BuildContext context) => Icon(
    Icons.workspace_premium_rounded,
    size: 18,
    color: context.brand.premium,
    semanticLabel: AppLocalizations.of(context).premiumIncluded,
  );
}

/// A round color sample.
class ColorDot extends StatelessWidget {
  const ColorDot(this.color, {super.key, this.size = 32, this.selected = false});

  final Color color;
  final double size;
  final bool selected;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        color: color,
        shape: BoxShape.circle,
        border: Border.all(
          color: selected ? scheme.primary : scheme.outlineVariant,
          width: selected ? 3 : 1,
        ),
      ),
      child: selected
          ? Icon(
              Icons.check_rounded,
              size: size / 2,
              color: color.computeLuminance() > 0.5 ? Colors.black : Colors.white,
            )
          : null,
    );
  }
}

/// The palette's colors; tapping one chooses it.
class PaletteGrid extends StatelessWidget {
  const PaletteGrid({super.key, required this.selected, required this.onSelected});

  final Color? selected;
  final ValueChanged<Color> onSelected;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return Wrap(
      spacing: 12,
      runSpacing: 12,
      children: [
        for (final (index, color) in studioPalette.indexed)
          Semantics(
            button: true,
            selected: color == selected,
            label: l10n.colorNumber(index + 1, studioPalette.length),
            excludeSemantics: true,
            child: InkWell(
              customBorder: const CircleBorder(),
              onTap: () => onSelected(color),
              child: ColorDot(color, size: 44, selected: color == selected),
            ),
          ),
      ],
    );
  }
}

/// Opens the palette; the chosen color, or null if the user closed it.
Future<Color?> pickColor(BuildContext context, String title, Color current) {
  return showModalBottomSheet<Color>(
    context: context,
    showDragHandle: true,
    builder: (context) => SafeArea(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(24, 0, 24, 24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(title, style: Theme.of(context).textTheme.titleMedium),
            const SizedBox(height: 16),
            PaletteGrid(selected: current, onSelected: (color) => Navigator.pop(context, color)),
          ],
        ),
      ),
    ),
  );
}

/// A named color of the theme; tapping it opens the palette.
class ColorTile extends StatelessWidget {
  const ColorTile({super.key, required this.title, required this.color, required this.onChanged});

  final String title;
  final Color color;
  final ValueChanged<Color> onChanged;

  @override
  Widget build(BuildContext context) => ListTile(
    title: Text(title),
    trailing: ColorDot(color),
    onTap: () async {
      final chosen = await pickColor(context, title, color);
      if (chosen != null) onChanged(chosen);
    },
  );
}

/// A setting from [min] to [max] in [divisions] steps, its value shown by [format] (a percentage
/// by default).
class StudioSlider extends StatelessWidget {
  const StudioSlider({
    super.key,
    required this.title,
    required this.value,
    required this.onChanged,
    this.min = 0,
    this.max = 1,
    this.divisions = 20,
    this.format = _percent,
  });

  static String _percent(double value) => '${(value * 100).round()} %';

  final String title;
  final double value;
  final double min;
  final double max;
  final int divisions;
  final String Function(double value) format;

  /// Null disables the slider.
  final ValueChanged<double>? onChanged;

  @override
  Widget build(BuildContext context) {
    final shown = format(value);
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(child: Text(title, style: Theme.of(context).textTheme.bodyLarge)),
              Text(shown),
            ],
          ),
          Slider(
            value: value.clamp(min, max),
            min: min,
            max: max,
            divisions: divisions,
            label: shown,
            semanticFormatterCallback: format,
            onChanged: onChanged,
          ),
        ],
      ),
    );
  }
}

/// A choice among options, those of Keyzavia Plus with a lock.
class StudioChoices<T> extends StatelessWidget {
  const StudioChoices({
    super.key,
    required this.options,
    required this.selected,
    required this.label,
    required this.onSelected,
    this.locked = _none,
  });

  static bool _none(Object? option) => false;

  final List<T> options;
  final T selected;
  final String Function(T option) label;
  final bool Function(T option) locked;
  final ValueChanged<T> onSelected;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.symmetric(horizontal: 16),
    child: Wrap(
      spacing: 8,
      runSpacing: 8,
      children: [
        for (final option in options)
          ChoiceChip(
            label: Text(label(option)),
            avatar: locked(option) ? const PlusIcon() : null,
            selected: option == selected,
            onSelected: (_) => locked(option) ? showPlusOnly(context) : onSelected(option),
          ),
      ],
    ),
  );
}
