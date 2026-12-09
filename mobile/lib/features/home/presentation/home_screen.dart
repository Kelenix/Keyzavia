import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../app/router.dart';
import '../../../app/theme/app_theme.dart';
import '../../../app/theme/kz_colors.dart';
import '../../../l10n/app_localizations.dart';
import '../../../shared/widgets/kz_wordmark.dart';
import '../../keyboard/application/keyboard_providers.dart';

class HomeScreen extends ConsumerWidget {
  const HomeScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    // Set-up skipped at onboarding ("Later"): remind it until Keyzavia is the keyboard in use.
    final ready = ref.watch(keyboardStatusProvider).value?.ready ?? true;
    return Scaffold(
      appBar: AppBar(title: const KzWordmark()),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          if (!ready) ...[
            Card(
              child: ListTile(
                leading: Icon(Icons.keyboard_rounded, color: theme.colorScheme.primary),
                title: Text(l10n.homeKeyboardBanner),
                trailing: TextButton(
                  onPressed: () => context.go(Routes.keyboard),
                  child: Text(l10n.homeKeyboardAction),
                ),
              ),
            ),
            const SizedBox(height: 16),
          ],
          DecoratedBox(
            decoration: BoxDecoration(
              gradient: KzColors.brandGradient,
              borderRadius: BorderRadius.circular(AppTheme.radius),
            ),
            child: Padding(
              padding: const EdgeInsets.all(24),
              child: Text(
                l10n.slogan,
                style: theme.textTheme.headlineSmall?.copyWith(color: Colors.white),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
