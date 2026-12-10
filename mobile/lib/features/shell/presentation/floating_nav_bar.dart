import 'package:flutter/material.dart';

import '../../../app/theme/kz_colors.dart';

/// A section of the bottom navigation.
typedef NavDestination = ({IconData icon, IconData selectedIcon, String label});

/// The app's bottom navigation (ADR-058): a pill floating above the content, which scrolls
/// beneath it to the edge of the screen. The middle section, Create, is a raised round button.
class FloatingNavBar extends StatelessWidget {
  const FloatingNavBar({
    super.key,
    required this.destinations,
    required this.selectedIndex,
    required this.onSelected,
  });

  final List<NavDestination> destinations;
  final int selectedIndex;
  final ValueChanged<int> onSelected;

  static const _height = 64.0;

  /// How far the middle button rises above the pill.
  static const _lift = 18.0;
  static const _duration = Duration(milliseconds: 300);

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final middle = destinations.length ~/ 2;
    final pill = DecoratedBox(
      decoration: ShapeDecoration(
        shape: const StadiumBorder(),
        shadows: [
          BoxShadow(
            color: Colors.black.withValues(alpha: scheme.brightness == Brightness.dark ? .45 : .14),
            blurRadius: 24,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      child: Material(
        color: scheme.surface,
        shape: StadiumBorder(side: BorderSide(color: context.brand.cardBorder)),
        clipBehavior: Clip.antiAlias,
        child: Padding(
          padding: const EdgeInsets.all(4),
          child: Row(
            children: [
              for (final (i, destination) in destinations.indexed)
                Expanded(
                  child: i == middle
                      ? const SizedBox()
                      : _Tab(destination, selected: i == selectedIndex, onTap: () => onSelected(i)),
                ),
            ],
          ),
        ),
      ),
    );
    return MediaQuery.withClampedTextScaling(
      maxScaleFactor: 1.2,
      child: SafeArea(
        top: false,
        minimum: const EdgeInsets.only(bottom: 12),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(12, 0, 12, 4),
          child: SizedBox(
            height: _height + _lift,
            child: Stack(
              children: [
                Positioned.fill(top: _lift, child: pill),
                Align(
                  alignment: Alignment.topCenter,
                  child: _CreateButton(
                    destinations[middle],
                    selected: selectedIndex == middle,
                    onTap: () => onSelected(middle),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

TextStyle? _labelStyle(BuildContext context, Color? color, {required bool selected}) =>
    Theme.of(context).textTheme.labelSmall?.copyWith(
      color: color,
      fontSize: 11,
      letterSpacing: 0,
      fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
    );

/// A section of the pill: once open, its icon fills and takes the brand color over a short line.
class _Tab extends StatelessWidget {
  const _Tab(this.destination, {required this.selected, required this.onTap});

  final NavDestination destination;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return InkWell(
      customBorder: const StadiumBorder(),
      onTap: onTap,
      child: Semantics(
        selected: selected,
        button: true,
        child: TweenAnimationBuilder<Color?>(
          tween: ColorTween(end: selected ? scheme.primary : scheme.onSurfaceVariant),
          duration: FloatingNavBar._duration,
          builder: (context, color, _) => Padding(
            padding: const EdgeInsets.symmetric(horizontal: 4),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                AnimatedScale(
                  scale: selected ? 1.08 : 1,
                  duration: FloatingNavBar._duration,
                  curve: Curves.easeOutBack,
                  child: Icon(
                    selected ? destination.selectedIcon : destination.icon,
                    color: color,
                    size: 24,
                  ),
                ),
                const SizedBox(height: 3),
                FittedBox(
                  fit: BoxFit.scaleDown,
                  child: Text(
                    destination.label,
                    maxLines: 1,
                    style: _labelStyle(context, color, selected: selected),
                  ),
                ),
                AnimatedContainer(
                  duration: FloatingNavBar._duration,
                  curve: Curves.easeOutCubic,
                  margin: const EdgeInsets.only(top: 3),
                  width: selected ? 14 : 0,
                  height: 3,
                  decoration: ShapeDecoration(color: color, shape: const StadiumBorder()),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// The middle section: a round brand-gradient button rising above the pill, ringed with the
/// page's color, which glows brighter while its section is open.
class _CreateButton extends StatelessWidget {
  const _CreateButton(this.destination, {required this.selected, required this.onTap});

  final NavDestination destination;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Material(
      type: MaterialType.transparency,
      child: InkResponse(
        onTap: onTap,
        radius: 36,
        highlightShape: BoxShape.circle,
        child: Semantics(
          selected: selected,
          button: true,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              AnimatedContainer(
                duration: FloatingNavBar._duration,
                width: 52,
                height: 52,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  gradient: KzColors.brandGradient,
                  border: Border.all(color: theme.scaffoldBackgroundColor, width: 4),
                  boxShadow: [
                    BoxShadow(
                      color: KzColors.freshMint.withValues(alpha: selected ? .55 : .3),
                      blurRadius: selected ? 18 : 10,
                      offset: const Offset(0, 4),
                    ),
                  ],
                ),
                child: Icon(destination.icon, color: Colors.white, size: 30),
              ),
              const SizedBox(height: 1),
              Text(
                destination.label,
                maxLines: 1,
                style: _labelStyle(
                  context,
                  selected ? theme.colorScheme.primary : theme.colorScheme.onSurfaceVariant,
                  selected: selected,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
