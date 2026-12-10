import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/platform/keyboard_bridge.dart';
import '../../../l10n/app_localizations.dart';
import '../../../shared/widgets/section_header.dart';
import '../../content/presentation/content_links.dart';
import '../application/keyboard_providers.dart';
import '../domain/keyboard_settings.dart';
import 'keyboard_status_card.dart';

/// Keyboard settings (INTAKE §11 « Paramètres »): written to the file the keyboard reads, so a
/// change shows the next time the keyboard opens.
class KeyboardSettingsScreen extends ConsumerWidget {
  const KeyboardSettingsScreen({super.key});

  /// Each language under its own name.
  static const _languageNames = {'en': 'English', 'fr': 'Français', 'it': 'Italiano'};

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final notifier = ref.read(keyboardSettingsProvider.notifier);
    final hasVibrator = ref.watch(platformInfoProvider).hasVibrator;
    return Scaffold(
      appBar: AppBar(title: Text(l10n.keyboardTitle)),
      body: ref
          .watch(keyboardSettingsProvider)
          .when(
            loading: () => const Center(child: CircularProgressIndicator()),
            error: (error, stack) => Center(child: Text(l10n.errorGeneric)),
            data: (settings) => ListView(
              padding: EdgeInsets.only(bottom: 32 + MediaQuery.paddingOf(context).bottom),
              children: [
                const Padding(padding: EdgeInsets.all(16), child: KeyboardStatusCard()),
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  child: TextField(decoration: InputDecoration(labelText: l10n.tryField)),
                ),
                SectionHeader(l10n.contentSection),
                for (final (icon, title, subtitle, route) in contentLinks(l10n))
                  ListTile(
                    leading: Icon(icon),
                    title: Text(title),
                    subtitle: Text(subtitle),
                    trailing: const Icon(Icons.chevron_right_rounded),
                    onTap: () => context.push(route),
                  ),
                SectionHeader(l10n.languagesSection),
                for (final MapEntry(key: code, value: name) in _languageNames.entries)
                  SwitchListTile(
                    title: Text(name),
                    value: settings.languages.contains(code),
                    // The last enabled language cannot be turned off.
                    onChanged: settings.languages.length == 1 && settings.languages.contains(code)
                        ? null
                        : (on) => notifier.change((s) => s.withLanguage(code, enabled: on)),
                  ),
                _Hint(l10n.languagesHint),
                SectionHeader(l10n.sizeSection),
                _SettingSlider(
                  value: settings.heightScale,
                  min: KeyboardSettings.minHeight,
                  max: KeyboardSettings.maxHeight,
                  divisions: 10,
                  title: (value) => l10n.keyHeight((value * 100).round()),
                  onChangeEnd: (value) => notifier.change((s) => s.copyWith(heightScale: value)),
                ),
                SectionHeader(l10n.typingSection),
                SwitchListTile(
                  title: Text(l10n.suggestionsTitle),
                  value: settings.suggestions,
                  onChanged: (on) => notifier.change((s) => s.copyWith(suggestions: on)),
                ),
                SwitchListTile(
                  title: Text(l10n.autocorrectTitle),
                  value: settings.suggestions && settings.autocorrect,
                  onChanged: settings.suggestions
                      ? (on) => notifier.change((s) => s.copyWith(autocorrect: on))
                      : null,
                ),
                SwitchListTile(
                  title: Text(l10n.autoCapitalizeTitle),
                  value: settings.autoCapitalize,
                  onChanged: (on) => notifier.change((s) => s.copyWith(autoCapitalize: on)),
                ),
                SwitchListTile(
                  title: Text(l10n.doubleSpaceTitle),
                  value: settings.doubleSpacePeriod,
                  onChanged: (on) => notifier.change((s) => s.copyWith(doubleSpacePeriod: on)),
                ),
                SectionHeader(l10n.feedbackSection),
                SwitchListTile(
                  title: Text(l10n.soundTitle),
                  value: settings.soundEnabled,
                  onChanged: (on) => notifier.change((s) => s.copyWith(soundEnabled: on)),
                ),
                if (settings.soundEnabled)
                  _SettingSlider(
                    value: settings.soundVolume,
                    title: (_) => l10n.volumeLabel,
                    onChangeEnd: (value) => notifier.change((s) => s.copyWith(soundVolume: value)),
                  ),
                if (hasVibrator) ...[
                  SwitchListTile(
                    title: Text(l10n.vibrationTitle),
                    value: settings.vibrationEnabled,
                    onChanged: (on) => notifier.change((s) => s.copyWith(vibrationEnabled: on)),
                  ),
                  if (settings.vibrationEnabled)
                    _SettingSlider(
                      value: settings.vibrationIntensity ?? 0.5,
                      title: (_) => l10n.intensityLabel,
                      onChangeEnd: (value) =>
                          notifier.change((s) => s.copyWith(vibrationIntensity: value)),
                    ),
                ],
                SectionHeader(l10n.learningSection),
                SwitchListTile(
                  title: Text(l10n.learningTitle),
                  subtitle: Text(l10n.learningBody),
                  value: settings.learning,
                  onChanged: (on) => notifier.change((s) => s.copyWith(learning: on)),
                ),
                ListTile(
                  leading: const Icon(Icons.delete_outline_rounded),
                  title: Text(l10n.forgetWords),
                  onTap: () => confirmForgetLearnedWords(context, ref),
                ),
              ],
            ),
          ),
    );
  }
}

class _Hint extends StatelessWidget {
  const _Hint(this.text);

  final String text;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      child: Text(text, style: theme.textTheme.bodySmall),
    );
  }
}

/// A slider that saves when the finger lifts, not at every step of the drag.
class _SettingSlider extends StatefulWidget {
  const _SettingSlider({
    required this.value,
    required this.title,
    required this.onChangeEnd,
    this.min = 0,
    this.max = 1,
    this.divisions = 10,
  });

  final double value;
  final double min;
  final double max;
  final int divisions;
  final String Function(double value) title;
  final ValueChanged<double> onChangeEnd;

  @override
  State<_SettingSlider> createState() => _SettingSliderState();
}

class _SettingSliderState extends State<_SettingSlider> {
  double? _dragging;

  @override
  Widget build(BuildContext context) {
    final value = _dragging ?? widget.value;
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(widget.title(value), style: Theme.of(context).textTheme.bodyLarge),
          Slider(
            value: value,
            min: widget.min,
            max: widget.max,
            divisions: widget.divisions,
            onChanged: (value) => setState(() => _dragging = value),
            onChangeEnd: (value) {
              setState(() => _dragging = null);
              widget.onChangeEnd(value);
            },
          ),
        ],
      ),
    );
  }
}
