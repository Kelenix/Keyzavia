import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../features/account/application/account_providers.dart';
import '../features/inbox/application/inbox_providers.dart';
import '../features/statistics/application/statistics.dart';
import '../l10n/app_localizations.dart';
import 'router.dart';
import 'theme/app_theme.dart';

class KeyzaviaApp extends ConsumerWidget {
  const KeyzaviaApp({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    // Kept running for the app's whole life: the account's data, the statistics and the news
    // check (ADR-053, ADR-055, ADR-056). Listened to here, at the root, so that a screen opened
    // above the tabs never pauses them.
    for (final service in [accountSyncProvider, statisticsProvider, newsScheduleProvider]) {
      ref.listen(service, (_, _) {});
    }
    return MaterialApp.router(
      onGenerateTitle: (context) => AppLocalizations.of(context).appName,
      debugShowCheckedModeBanner: false,
      theme: AppTheme.light,
      darkTheme: AppTheme.dark,
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      supportedLocales: AppLocalizations.supportedLocales,
      routerConfig: ref.watch(routerProvider),
      builder: (context, child) => AnnotatedRegion(
        value: _systemBars(Theme.of(context).brightness),
        child: child!,
      ),
    );
  }

  /// Edge to edge (ADR-058): the system bars are transparent, without the veil Android lays
  /// behind them, and their icons follow the theme. An app bar still gives the status bar its own.
  static SystemUiOverlayStyle _systemBars(Brightness theme) {
    final icons = theme == Brightness.dark ? Brightness.light : Brightness.dark;
    return SystemUiOverlayStyle(
      statusBarColor: Colors.transparent,
      statusBarIconBrightness: icons,
      statusBarBrightness: theme,
      systemStatusBarContrastEnforced: false,
      systemNavigationBarColor: Colors.transparent,
      systemNavigationBarDividerColor: Colors.transparent,
      systemNavigationBarIconBrightness: icons,
      systemNavigationBarContrastEnforced: false,
    );
  }
}
