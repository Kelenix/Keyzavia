import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:go_router/go_router.dart';

import '../../../app/router.dart';
import '../../../app/theme/kz_colors.dart';
import '../../../core/platform/keyboard_bridge.dart';
import '../../../l10n/app_localizations.dart';
import '../../../shared/widgets/kz_wordmark.dart';
import '../../keyboard/application/keyboard_providers.dart';
import '../../privacy/application/privacy_provider.dart';
import '../../privacy/presentation/privacy_widgets.dart';
import '../../themes/application/theme_providers.dart';
import '../../themes/domain/starter_theme.dart';
import '../../themes/presentation/starter_theme_grid.dart';
import '../application/onboarding_provider.dart';

enum _Step { welcome, privacy, enable, select, theme, tryIt, done }

/// First-use journey (INTAKE §7): no account, payment or ad is needed to finish it.
class OnboardingScreen extends ConsumerStatefulWidget {
  const OnboardingScreen({super.key});

  @override
  ConsumerState<OnboardingScreen> createState() => _OnboardingScreenState();
}

class _OnboardingScreenState extends ConsumerState<OnboardingScreen> {
  final _pages = PageController();
  var _step = _Step.welcome;
  late String? _theme = ref.read(appliedThemeProvider);
  var _applying = false;

  @override
  void dispose() {
    _pages.dispose();
    super.dispose();
  }

  void _go(_Step step) {
    FocusScope.of(context).unfocus();
    setState(() => _step = step);
    _pages.animateToPage(
      step.index,
      duration: const Duration(milliseconds: 300),
      curve: Curves.easeOutCubic,
    );
  }

  void _next() => _go(_Step.values[_step.index + 1]);

  Future<void> _applyTheme() async {
    setState(() => _applying = true);
    try {
      final themes = await ref.read(starterThemesProvider.future);
      await ref
          .read(appliedThemeProvider.notifier)
          .apply(themes.where((t) => t.slug == _theme).firstOrNull);
      _next();
    } on Exception {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(AppLocalizations.of(context).errorGeneric)),
        );
      }
    } finally {
      if (mounted) setState(() => _applying = false);
    }
  }

  Future<void> _finish() async {
    await ref.read(onboardingDoneProvider.notifier).complete();
    if (mounted) context.go(Routes.home);
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final bridge = ref.read(keyboardBridgeProvider);
    final status = ref.watch(keyboardStatusProvider).value;
    final enabled = status?.enabled ?? false;
    final selected = status?.selected ?? false;

    // The user acts in Android's own screens: move on as soon as the change is detected.
    ref.listen(keyboardStatusProvider, (previous, next) {
      final now = next.value;
      if (now == null) return;
      if ((_step == _Step.enable && now.enabled) || (_step == _Step.select && now.selected)) {
        _next();
      }
    });

    final pages = [
      _StepPage(
        hero: Column(
          children: [
            SvgPicture.asset('assets/branding/icon.svg', height: 88, excludeFromSemantics: true),
            const SizedBox(height: 20),
            const KzWordmark(height: 36),
            const SizedBox(height: 8),
            Text(l10n.slogan, style: Theme.of(context).textTheme.titleMedium),
          ],
        ),
        title: l10n.welcomeTitle,
        body: l10n.welcomeBody,
        primary: (l10n.welcomeAction, _next),
        children: [
          ClipRRect(
            borderRadius: BorderRadius.circular(16),
            child: Image.asset(StarterTheme.thumbnailOf('fluid-waves'), excludeFromSemantics: true),
          ),
        ],
      ),
      _StepPage(
        title: l10n.privacyTitle,
        primary: (l10n.actionContinue, ref.watch(privacyProvider).ageGroup == null ? null : _next),
        children: [
          const PrivacyPromises(),
          const SizedBox(height: 8),
          _Note(l10n.privacyAndroidWarning),
          const SizedBox(height: 24),
          Text(l10n.ageQuestion, style: Theme.of(context).textTheme.titleMedium),
          const SizedBox(height: 12),
          const AgeGroupSelector(),
          const SizedBox(height: 8),
          const StatisticsConsentTile(),
        ],
      ),
      _StepPage(
        title: l10n.enableTitle,
        body: enabled ? null : l10n.enableBody,
        primary: enabled ? (l10n.actionContinue, _next) : (l10n.enableAction, bridge.openSettings),
        secondary: enabled ? null : (l10n.actionLater, () => _go(_Step.theme)),
        children: [
          if (enabled)
            _Done(l10n.enableDone)
          else
            for (final (index, text) in [
              l10n.enableStep1,
              l10n.enableStep2,
              l10n.enableStep3,
              l10n.enableStep4,
            ].indexed)
              ListTile(
                contentPadding: EdgeInsets.zero,
                leading: CircleAvatar(radius: 14, child: Text('${index + 1}')),
                title: Text(text),
              ),
        ],
      ),
      _StepPage(
        title: l10n.selectTitle,
        body: selected ? null : l10n.selectBody,
        primary: selected
            ? (l10n.actionContinue, _next)
            : enabled
            ? (l10n.selectAction, bridge.showPicker)
            : (l10n.enableAction, bridge.openSettings),
        secondary: selected ? null : (l10n.actionLater, () => _go(_Step.theme)),
        children: [if (selected) _Done(l10n.selectDone)],
      ),
      _StepPage(
        title: l10n.themeTitle,
        body: l10n.themeBody,
        primary: (l10n.themeApply, _applying ? null : _applyTheme),
        children: [
          StarterThemeGrid(
            selected: _theme,
            onSelected: (theme) => setState(() => _theme = theme?.slug),
          ),
        ],
      ),
      _StepPage(
        title: l10n.tryTitle,
        primary: (l10n.actionContinue, _next),
        children: [
          TextField(
            minLines: 3,
            maxLines: 5,
            decoration: InputDecoration(hintText: l10n.tryHint),
          ),
          if (!selected) ...[
            const SizedBox(height: 16),
            _Note(l10n.tryNotSelected),
            Align(
              alignment: AlignmentDirectional.centerStart,
              child: TextButton(
                onPressed: enabled ? bridge.showPicker : bridge.openSettings,
                child: Text(enabled ? l10n.selectAction : l10n.enableAction),
              ),
            ),
          ],
        ],
      ),
      _StepPage(
        hero: const Icon(Icons.celebration_rounded, size: 88, color: KzColors.sunshine),
        title: l10n.doneTitle,
        body: l10n.doneBody,
        primary: (l10n.doneAction, _finish),
      ),
    ];

    final overlay = Theme.of(context).brightness == Brightness.dark
        ? SystemUiOverlayStyle.light
        : SystemUiOverlayStyle.dark;
    return AnnotatedRegion<SystemUiOverlayStyle>(
      // No app bar here: the status bar takes the page's colors, as an app bar would give it.
      value: overlay.copyWith(statusBarColor: Colors.transparent),
      child: PopScope(
        canPop: _step == _Step.welcome,
        onPopInvokedWithResult: (didPop, _) {
          if (!didPop) _go(_Step.values[_step.index - 1]);
        },
        child: Scaffold(
          body: SafeArea(
            child: Column(
              children: [
                if (_step != _Step.welcome)
                  _Progress(step: _step.index + 1, total: _Step.values.length),
                Expanded(
                  child: PageView(
                    controller: _pages,
                    physics: const NeverScrollableScrollPhysics(),
                    children: pages,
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

typedef _Action = (String label, VoidCallback? onPressed);

class _StepPage extends StatelessWidget {
  const _StepPage({
    required this.title,
    required this.primary,
    this.hero,
    this.body,
    this.secondary,
    this.children = const [],
  });

  final Widget? hero;
  final String title;
  final String? body;
  final _Action primary;
  final _Action? secondary;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final centered = hero != null;
    return Padding(
      padding: const EdgeInsets.fromLTRB(24, 16, 24, 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Expanded(
            child: ListView(
              children: [
                if (hero != null) ...[
                  const SizedBox(height: 24),
                  hero!,
                  const SizedBox(height: 32),
                ],
                Semantics(
                  header: true,
                  child: Text(
                    title,
                    style: theme.textTheme.headlineSmall,
                    textAlign: centered ? TextAlign.center : TextAlign.start,
                  ),
                ),
                if (body != null) ...[
                  const SizedBox(height: 12),
                  Text(
                    body!,
                    style: theme.textTheme.bodyLarge?.copyWith(color: context.brand.subtleText),
                    textAlign: centered ? TextAlign.center : TextAlign.start,
                  ),
                ],
                const SizedBox(height: 24),
                ...children,
              ],
            ),
          ),
          const SizedBox(height: 12),
          FilledButton(onPressed: primary.$2, child: Text(primary.$1)),
          if (secondary case final secondary?)
            TextButton(onPressed: secondary.$2, child: Text(secondary.$1)),
        ],
      ),
    );
  }
}

class _Progress extends StatelessWidget {
  const _Progress({required this.step, required this.total});

  final int step;
  final int total;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(24, 16, 24, 0),
      child: Row(
        children: [
          Text(
            AppLocalizations.of(context).onboardingStep(step, total),
            style: Theme.of(context).textTheme.labelMedium,
          ),
          const SizedBox(width: 16),
          Expanded(
            child: ExcludeSemantics(
              child: LinearProgressIndicator(
                value: step / total,
                borderRadius: BorderRadius.circular(4),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _Note extends StatelessWidget {
  const _Note(this.text);

  final String text;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return DecoratedBox(
      decoration: BoxDecoration(
        color: theme.colorScheme.primaryContainer,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Icon(Icons.info_outline_rounded, color: theme.colorScheme.primary),
            const SizedBox(width: 12),
            Expanded(child: Text(text, style: theme.textTheme.bodyMedium)),
          ],
        ),
      ),
    );
  }
}

class _Done extends StatelessWidget {
  const _Done(this.text);

  final String text;

  @override
  Widget build(BuildContext context) {
    return ListTile(
      contentPadding: EdgeInsets.zero,
      leading: const Icon(Icons.check_circle_rounded, color: KzColors.freshMint, size: 32),
      title: Text(text, style: Theme.of(context).textTheme.titleMedium),
    );
  }
}
