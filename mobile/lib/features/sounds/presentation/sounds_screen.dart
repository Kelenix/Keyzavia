import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../l10n/app_localizations.dart';
import '../../catalog/application/catalog_providers.dart';
import '../../catalog/domain/catalog.dart';
import '../../content/application/keyboard_content.dart';
import '../../content/presentation/content_widgets.dart';
import '../../keyboard/application/keyboard_providers.dart';

/// Key sounds (INTAKE §11): each free sound can be heard before it is chosen.
class SoundsScreen extends ConsumerWidget {
  const SoundsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final language = Localizations.localeOf(context).languageCode;
    final sounds = ref.watch(catalogProvider).value?.catalog.sounds ?? const <CatalogSound>[];
    final settings = ref.watch(keyboardSettingsProvider).value;
    final content = ref.read(keyboardContentProvider);
    void run(Future<void> Function() action) => runContentAction(context, action);
    return Scaffold(
      appBar: AppBar(title: Text(l10n.soundsTitle)),
      body: ListView(
        padding: const EdgeInsets.only(bottom: 24),
        children: [
          SwitchListTile(
            title: Text(l10n.soundTitle),
            value: settings?.soundEnabled ?? false,
            onChanged: settings == null
                ? null
                : (on) => ref
                      .read(keyboardSettingsProvider.notifier)
                      .change((s) => s.copyWith(soundEnabled: on)),
          ),
          const Divider(),
          ContentChoiceTile(
            title: l10n.themeSound,
            selected: settings?.soundId == null,
            onChoose: () => run(() => content.useSound(null)),
          ),
          for (final sound in sounds)
            ContentChoiceTile(
              item: sound,
              title: sound.name.of(language),
              selected: settings?.soundId == sound.slug,
              onChoose: () => run(() => content.useSound(sound)),
              action: IconButton(
                tooltip: l10n.playSound(sound.name.of(language)),
                icon: const Icon(Icons.play_circle_outline_rounded),
                onPressed: () => run(() => content.preview(sound)),
              ),
            ),
        ],
      ),
    );
  }
}
