import 'package:flutter/material.dart';

import '../../../app/theme/app_theme.dart';
import '../../../app/theme/kz_colors.dart';

/// A theme as its picture and name; the theme in use gets a thick border and a check mark.
class ThemeTile extends StatelessWidget {
  const ThemeTile({
    super.key,
    required this.label,
    required this.preview,
    required this.onTap,
    this.selected = false,
    this.hint,
    this.badge,
    this.onDelete,
    this.deleteTooltip,
  });

  /// Width / height of theme pictures (thumbnails 540 × 351, previews 1080 × 702).
  static const aspectRatio = 540 / 351;

  /// Height of a tile [width] wide: picture with its border, gap and name.
  static double heightFor(double width) => (width - 12) / aspectRatio + 12 + 6 + 24;

  final String label;
  final Widget preview;
  final VoidCallback onTap;
  final bool selected;

  /// Read by screen readers after the name.
  final String? hint;

  /// Shown over the picture's top right corner (premium).
  final Widget? badge;

  /// Shows a delete button over the picture.
  final VoidCallback? onDelete;
  final String? deleteTooltip;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final border = selected ? theme.colorScheme.primary : context.brand.cardBorder;
    return Semantics(
      button: true,
      selected: selected,
      label: hint == null ? label : '$label, $hint',
      excludeSemantics: onDelete == null,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(AppTheme.smallRadius),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            AnimatedContainer(
              duration: const Duration(milliseconds: 150),
              padding: EdgeInsets.all(selected ? 3 : 5),
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(AppTheme.smallRadius),
                border: Border.all(color: border, width: selected ? 3 : 1),
              ),
              child: ClipRRect(
                borderRadius: BorderRadius.circular(AppTheme.smallRadius - 4),
                child: AspectRatio(
                  aspectRatio: aspectRatio,
                  child: Stack(
                    fit: StackFit.expand,
                    children: [
                      preview,
                      if (badge case final badge?) Positioned(top: 6, right: 6, child: badge),
                      if (onDelete != null)
                        Positioned(
                          top: 2,
                          right: 2,
                          child: IconButton.filledTonal(
                            onPressed: onDelete,
                            tooltip: deleteTooltip,
                            icon: const Icon(Icons.delete_outline_rounded),
                          ),
                        ),
                    ],
                  ),
                ),
              ),
            ),
            const SizedBox(height: 6),
            SizedBox(
              height: 24,
              child: Row(
                children: [
                  Expanded(
                    child: Text(
                      label,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: theme.textTheme.labelLarge,
                    ),
                  ),
                  if (selected)
                    Icon(Icons.check_circle_rounded, size: 18, color: theme.colorScheme.primary),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
