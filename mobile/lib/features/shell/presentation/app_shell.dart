import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../l10n/app_localizations.dart';
import '../../ads/application/ads_providers.dart';
import '../../billing/application/billing_providers.dart';
import '../../content/application/keyboard_content.dart';
import '../../themes/application/theme_providers.dart';

/// Bottom navigation with the five main sections (INTAKE §11 « Navigation principale »). Past the
/// onboarding, it also completes interrupted purchases, keeps an interstitial ready, and tells
/// the user when a theme, font or sound is no longer included: a video's day or Keyzavia Plus
/// over (§12.3, §13, §14).
class AppShell extends ConsumerStatefulWidget {
  const AppShell({super.key, required this.shell});

  final StatefulNavigationShell shell;

  @override
  ConsumerState<AppShell> createState() => _AppShellState();
}

class _AppShellState extends ConsumerState<AppShell> {
  /// Start-up and new rights can ask together: one check at a time, each after the last one's
  /// changes, so that the user is told once.
  Future<void> _checks = Future.value();

  void _enforceRights() => _checks = _checks.then((_) => _check(), onError: (_) => _check());

  Future<void> _check() async {
    if (!mounted) return;
    final l10n = AppLocalizations.of(context);
    final language = Localizations.localeOf(context).languageCode;
    final messenger = ScaffoldMessenger.of(context);
    final ended = await ref.read(appliedThemeProvider.notifier).enforceRights();
    final reset = await ref.read(keyboardContentProvider).enforceRights();
    if (ended == null && !reset) return;
    messenger.showSnackBar(
      SnackBar(
        content: Text(
          ended == null ? l10n.premiumContentEnded : l10n.themeEnded(ended.name.of(language)),
        ),
        duration: const Duration(seconds: 8),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final shell = widget.shell;
    ref
      ..listen(billingStartupProvider, (_, next) {
        if (!next.isLoading) _enforceRights();
      })
      ..listen(rightsProvider, (_, _) => _enforceRights())
      ..watch(interstitialProvider);
    return Scaffold(
      body: shell,
      bottomNavigationBar: NavigationBar(
        selectedIndex: shell.currentIndex,
        onDestinationSelected: (index) =>
            shell.goBranch(index, initialLocation: index == shell.currentIndex),
        destinations: [
          NavigationDestination(
            icon: const Icon(Icons.home_outlined),
            selectedIcon: const Icon(Icons.home_rounded),
            label: l10n.navHome,
          ),
          NavigationDestination(
            icon: const Icon(Icons.explore_outlined),
            selectedIcon: const Icon(Icons.explore_rounded),
            label: l10n.navExplore,
          ),
          NavigationDestination(
            icon: const Icon(Icons.add_circle_outline_rounded),
            selectedIcon: const Icon(Icons.add_circle_rounded),
            label: l10n.navCreate,
          ),
          NavigationDestination(
            icon: const Icon(Icons.keyboard_outlined),
            selectedIcon: const Icon(Icons.keyboard_rounded),
            label: l10n.navMyThemes,
          ),
          NavigationDestination(
            icon: const Icon(Icons.person_outline_rounded),
            selectedIcon: const Icon(Icons.person_rounded),
            label: l10n.navProfile,
          ),
        ],
      ),
    );
  }
}
