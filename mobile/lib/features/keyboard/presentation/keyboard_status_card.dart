import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../app/theme/kz_colors.dart';
import '../../../core/platform/keyboard_bridge.dart';
import '../../../l10n/app_localizations.dart';
import '../application/keyboard_providers.dart';

/// Whether Keyzavia is ready to type with, and the one Android screen that fixes it if not.
class KeyboardStatusCard extends ConsumerWidget {
  const KeyboardStatusCard({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final status = ref.watch(keyboardStatusProvider).value;
    if (status == null) return const SizedBox.shrink();
    final l10n = AppLocalizations.of(context);
    final bridge = ref.read(keyboardBridgeProvider);
    if (status.ready) {
      return ListTile(
        leading: const Icon(Icons.check_circle_rounded, color: KzColors.freshMint),
        title: Text(l10n.keyboardReady),
      );
    }
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(Icons.info_rounded, color: context.brand.accent),
                const SizedBox(width: 12),
                Expanded(
                  child: Text(status.enabled ? l10n.keyboardNotSelected : l10n.keyboardDisabled),
                ),
              ],
            ),
            const SizedBox(height: 12),
            FilledButton(
              onPressed: status.enabled ? bridge.showPicker : bridge.openSettings,
              child: Text(status.enabled ? l10n.selectAction : l10n.enableAction),
            ),
          ],
        ),
      ),
    );
  }
}

/// Asks for confirmation, then erases the learned words (H13).
Future<void> confirmForgetLearnedWords(BuildContext context, WidgetRef ref) async {
  final l10n = AppLocalizations.of(context);
  final confirmed = await showDialog<bool>(
    context: context,
    builder: (context) => AlertDialog(
      content: Text(l10n.forgetWordsConfirm),
      actions: [
        TextButton(onPressed: () => Navigator.pop(context, false), child: Text(l10n.actionCancel)),
        TextButton(
          onPressed: () => Navigator.pop(context, true),
          child: Text(l10n.forgetWordsAction),
        ),
      ],
    ),
  );
  if (confirmed != true) return;
  final erased = await ref.read(keyboardSettingsProvider.notifier).forgetLearnedWords();
  if (!context.mounted) return;
  ScaffoldMessenger.of(context).showSnackBar(
    SnackBar(content: Text(erased ? l10n.forgetWordsDone : l10n.errorGeneric)),
  );
}
