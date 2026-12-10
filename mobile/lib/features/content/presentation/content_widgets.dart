import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/backend/backend.dart';
import '../../../l10n/app_localizations.dart';
import '../../billing/application/billing_providers.dart';
import '../../billing/presentation/unlock_options.dart';
import '../../catalog/domain/catalog.dart';
import '../../catalog/presentation/catalog_widgets.dart';
import '../application/content_providers.dart';
import '../domain/downloaded_content.dart';

/// Runs [action] (a download, a choice, a deletion), then says [done], or why it failed.
Future<void> runContentAction(
  BuildContext context,
  Future<void> Function() action, {
  String? done,
  String? unavailable,
}) async {
  final l10n = AppLocalizations.of(context);
  final messenger = ScaffoldMessenger.of(context);
  var message = done;
  try {
    await action();
  } on Exception catch (error) {
    message = switch (error) {
      EntitlementRequired() => l10n.premiumIncluded,
      ContentUnavailable() => unavailable ?? l10n.contentUnavailable,
      NotEnoughSpace(:final neededBytes) => l10n.notEnoughSpace(formatSize(l10n, neededBytes)),
      CorruptedFile() => l10n.corruptedFile,
      _ when isOffline(error) => l10n.offlineDownload,
      _ => l10n.errorGeneric,
    };
  }
  if (message == null) return;
  messenger
    ..hideCurrentSnackBar()
    ..showSnackBar(SnackBar(content: Text(message)));
}

/// Asks before something is deleted from the phone.
Future<bool> confirmDelete(BuildContext context, String question) async {
  final l10n = AppLocalizations.of(context);
  final confirmed = await showDialog<bool>(
    context: context,
    builder: (context) => AlertDialog(
      content: Text(question),
      actions: [
        TextButton(onPressed: () => Navigator.pop(context, false), child: Text(l10n.actionCancel)),
        TextButton(onPressed: () => Navigator.pop(context, true), child: Text(l10n.delete)),
      ],
    ),
  );
  return confirmed == true;
}

/// Progress of [item]'s download (0 to 1), null when none is under way.
double? watchProgress(WidgetRef ref, Downloadable item) =>
    ref.watch(downloadProgressProvider.select((all) => all[progressKey(item)]));

/// One choice among fonts or sounds: [item] null is the theme's own. A locked premium item
/// offers its ways to be unlocked (§12.2).
class ContentChoiceTile extends ConsumerWidget {
  const ContentChoiceTile({
    super.key,
    required this.title,
    required this.selected,
    required this.onChoose,
    this.item,
    this.subtitle,
    this.action,
  });

  final Downloadable? item;
  final String title;
  final Widget? subtitle;
  final bool selected;
  final VoidCallback onChoose;

  /// Shown at the end when the item is not locked (listen to a sound).
  final Widget? action;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final item = this.item;
    final locked = item != null && !ref.watch(rightsProvider).allowsItem(item, DateTime.now());
    final progress = item == null ? null : watchProgress(ref, item);
    return ListTile(
      selected: selected,
      leading: Icon(selected ? Icons.radio_button_checked : Icons.radio_button_unchecked),
      title: Text(title),
      subtitle: subtitle ?? (locked ? Text(AppLocalizations.of(context).premiumIncluded) : null),
      trailing: locked
          ? const PremiumBadge()
          : progress != null
          ? SizedBox.square(dimension: 24, child: CircularProgressIndicator(value: progress))
          : action,
      onTap: switch (item) {
        _ when selected || progress != null => null,
        final item? when locked => () => showModalBottomSheet<void>(
          context: context,
          showDragHandle: true,
          builder: (_) => SafeArea(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
              child: UnlockOptions(item),
            ),
          ),
        ),
        _ => onChoose,
      },
    );
  }
}
