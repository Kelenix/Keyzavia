import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../app/router.dart';
import '../../../l10n/app_localizations.dart';
import '../../../shared/widgets/empty_state.dart';
import '../../content/presentation/content_widgets.dart';
import '../../keyboard/application/keyboard_providers.dart';
import '../../themes/application/theme_providers.dart';
import '../application/studio_providers.dart';
import '../domain/studio_theme.dart';
import 'keyboard_preview.dart';
import 'studio_sections.dart';

/// Keyzavia Studio (INTAKE §9): the steps of the theme in tabs, above the real keyboard, which
/// shows each change at once and can be tried (step 10). Saving and applying are the last steps.
class StudioEditorScreen extends ConsumerWidget {
  const StudioEditorScreen({super.key, this.id});

  /// Null: a new theme.
  final String? id;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final draft = ref.watch(studioEditorProvider(id));
    return switch (draft) {
      AsyncData(:final value) => _Editor(id: id, draft: value),
      AsyncError() => Scaffold(
        appBar: AppBar(),
        body: EmptyState(icon: Icons.error_outline_rounded, title: l10n.errorGeneric),
      ),
      _ => const Scaffold(body: Center(child: CircularProgressIndicator())),
    };
  }
}

class _Editor extends ConsumerWidget {
  const _Editor({required this.id, required this.draft});

  final String? id;
  final StudioDraft draft;

  static List<(StudioSection, String)> _tabs(AppLocalizations l10n) => [
    (StudioSection.background, l10n.studioBackground),
    (StudioSection.colors, l10n.studioColors),
    (StudioSection.keys, l10n.studioKeys),
    (StudioSection.font, l10n.studioFont),
    (StudioSection.sound, l10n.studioSound),
  ];

  /// Step 11, then step 12 if the user wants it.
  Future<void> _save(BuildContext context, WidgetRef ref) async {
    final l10n = AppLocalizations.of(context);
    final count = (await ref.read(studioThemesProvider.future)).length;
    if (!context.mounted) return;
    final name = await showDialog<String>(
      context: context,
      builder: (context) => _NameDialog(
        initial: draft.theme.name.isEmpty ? l10n.studioDefaultName(count + 1) : draft.theme.name,
      ),
    );
    if (name == null || !context.mounted) return;
    final editor = ref.read(studioEditorProvider(id).notifier);
    StudioTheme? saved;
    await runContentAction(context, () async {
      try {
        saved = await editor.save(name);
      } on StudioLimitReached {
        if (context.mounted) await showStudioLimit(context, ref.read(studioLimitsProvider).themes);
      }
    });
    final theme = saved;
    if (theme == null || !context.mounted) return;
    final apply = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(l10n.studioSaved),
        content: Text(l10n.studioApplyNow),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context, false), child: Text(l10n.actionLater)),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: Text(l10n.studioApply),
          ),
        ],
      ),
    );
    if (apply == true && context.mounted) await _apply(context, ref, theme);
  }

  Future<void> _apply(BuildContext context, WidgetRef ref, StudioTheme theme) => runContentAction(
    context,
    () => ref.read(studioThemesProvider.notifier).apply(theme),
    done: AppLocalizations.of(context).themeApplied,
  );

  /// Leaving with unsaved changes asks first.
  Future<void> _leave(BuildContext context) async {
    final l10n = AppLocalizations.of(context);
    final leave = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(l10n.studioDiscardTitle),
        content: Text(l10n.studioDiscardMessage),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: Text(l10n.studioKeepEditing),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            child: Text(l10n.studioDiscard),
          ),
        ],
      ),
    );
    if (leave == true && context.mounted) context.pop();
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final media = MediaQuery.of(context);
    // A photo background is cut for the keyboard upright, as wide as the screen.
    final keyboard =
        Size(media.size.shortestSide, KeyboardPreview.heightFor(Orientation.portrait)) *
        media.devicePixelRatio;
    final language = ref.watch(keyboardSettingsProvider).value?.languages.first ?? 'en';
    final applied = ref.watch(appliedThemeProvider) == draft.theme.appliedKey;
    final tabs = _tabs(l10n);
    return PopScope(
      canPop: !draft.changed,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) _leave(context);
      },
      child: DefaultTabController(
        length: tabs.length,
        child: Scaffold(
          appBar: AppBar(
            title: Text(draft.theme.name.isEmpty ? l10n.studioNewTheme : draft.theme.name),
            actions: [
              if (draft.changed || draft.isNew)
                TextButton(onPressed: () => _save(context, ref), child: Text(l10n.studioSave))
              else
                TextButton(
                  onPressed: applied ? null : () => _apply(context, ref, draft.theme),
                  child: Text(applied ? l10n.studioApplied : l10n.studioApply),
                ),
            ],
            bottom: TabBar(
              isScrollable: true,
              tabAlignment: TabAlignment.start,
              tabs: [for (final (_, label) in tabs) Tab(text: label)],
            ),
          ),
          body: Column(
            children: [
              Expanded(
                child: TabBarView(
                  children: [
                    for (final (section, _) in tabs)
                      StudioSectionView(section: section, id: id, keyboard: keyboard),
                  ],
                ),
              ),
              KeyboardPreview(theme: draft.preview(language)),
            ],
          ),
        ),
      ),
    );
  }
}

/// Tells that the limit of free themes is reached (H6), and what to do.
Future<void> showStudioLimit(BuildContext context, int limit) {
  final l10n = AppLocalizations.of(context);
  final router = GoRouter.of(context);
  return showDialog<void>(
    context: context,
    builder: (context) => AlertDialog(
      title: Text(l10n.studioLimitTitle),
      content: Text(l10n.studioLimitMessage(limit)),
      actions: [
        TextButton(
          onPressed: () {
            Navigator.pop(context);
            router.push(Routes.premium);
          },
          child: Text(l10n.plusDiscover),
        ),
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: Text(MaterialLocalizations.of(context).okButtonLabel),
        ),
      ],
    ),
  );
}

class _NameDialog extends StatefulWidget {
  const _NameDialog({required this.initial});

  final String initial;

  @override
  State<_NameDialog> createState() => _NameDialogState();
}

class _NameDialogState extends State<_NameDialog> {
  static const _maxLength = 40;
  late final _name = TextEditingController(text: widget.initial);

  @override
  void dispose() {
    _name.dispose();
    super.dispose();
  }

  void _done() {
    final name = _name.text.trim();
    if (name.isNotEmpty) Navigator.pop(context, name);
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return AlertDialog(
      title: Text(l10n.studioName),
      content: TextField(
        controller: _name,
        autofocus: true,
        maxLength: _maxLength,
        textCapitalization: TextCapitalization.sentences,
        onSubmitted: (_) => _done(),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: Text(MaterialLocalizations.of(context).cancelButtonLabel),
        ),
        FilledButton(onPressed: _done, child: Text(l10n.studioSave)),
      ],
    );
  }
}
