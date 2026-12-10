import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:keyzavia/app/router.dart';
import 'package:keyzavia/core/platform/keyboard_bridge.dart';
import 'package:keyzavia/features/shell/presentation/floating_nav_bar.dart';

import 'support/app_harness.dart';

void main() {
  late AppHarness harness;

  setUp(() async {
    harness = AppHarness();
    await harness.init(onboardingDone: true);
    harness.bridge.current = const KeyboardStatus(enabled: true, selected: true);
  });

  testWidgets('opens on Home and navigates through the five sections', (tester) async {
    await tester.pumpWidget(harness.app());
    await tester.pumpAndSettle();

    expect(find.byType(FloatingNavBar), findsOneWidget);
    expect(find.text('Search for a theme'), findsOneWidget);

    for (final label in ['Explore', 'Create', 'My themes', 'Profile']) {
      await tester.tap(
        find.descendant(of: find.byType(FloatingNavBar), matching: find.text(label)),
      );
      await tester.pumpAndSettle();
      expect(find.widgetWithText(AppBar, label), findsOneWidget);
    }
  });

  testWidgets('draws edge to edge, with no veil behind the system bars', (tester) async {
    tester.platformDispatcher.platformBrightnessTestValue = Brightness.dark;
    addTearDown(tester.platformDispatcher.clearPlatformBrightnessTestValue);

    await tester.pumpWidget(harness.app());
    await tester.pumpAndSettle();

    final style = SystemChrome.latestStyle!;
    expect(style.systemNavigationBarColor, Colors.transparent);
    expect(style.systemNavigationBarContrastEnforced, isFalse);
    expect(style.systemNavigationBarIconBrightness, Brightness.light);
    expect(style.statusBarColor, Colors.transparent);

    // Home's list scrolls beneath the floating bar but ends above it.
    final list = tester.widget<ListView>(find.byType(ListView).first);
    final bar = tester.getSize(find.byType(FloatingNavBar)).height;
    expect(list.padding!.vertical, greaterThan(bar));
  });

  testWidgets('uses the French copy when the device is in French', (tester) async {
    tester.platformDispatcher.localesTestValue = const [Locale('fr')];
    addTearDown(tester.platformDispatcher.clearLocalesTestValue);

    await tester.pumpWidget(harness.app());
    await tester.pumpAndSettle();

    expect(find.text('Rechercher un thème'), findsOneWidget);
    expect(find.text('Mes thèmes'), findsOneWidget);
  });

  testWidgets('keyboard settings are written for the keyboard', (tester) async {
    await tester.pumpWidget(harness.app());
    await tester.pumpAndSettle();
    await tester.tap(find.text('Profile'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Keyboard'));
    await tester.pumpAndSettle();
    expect(find.text('Keyzavia is your keyboard'), findsOneWidget);

    // From the top of the screen down: languages, then typing, then learned words.
    await reveal(tester, find.widgetWithText(SwitchListTile, 'Italiano'));
    await tester.tap(find.widgetWithText(SwitchListTile, 'Italiano'));
    await tester.pumpAndSettle();
    expect(harness.files.saved?.languages, isNot(contains('it')));

    await reveal(tester, find.widgetWithText(SwitchListTile, 'Suggestions'));
    await tester.tap(find.widgetWithText(SwitchListTile, 'Suggestions'));
    await tester.pumpAndSettle();
    expect(harness.files.saved?.suggestions, isFalse);
    final autocorrect = tester.widget<SwitchListTile>(
      find.widgetWithText(SwitchListTile, 'Auto-correction'),
    );
    expect(autocorrect.onChanged, isNull); // No correction without suggestions.

    await reveal(tester, find.text('Erase learned words and recents'));
    await tester.tap(find.text('Erase learned words and recents'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Erase'));
    await tester.pumpAndSettle();
    expect(harness.bridge.forgotten, 1);
    expect(find.text('Learned words and recents erased'), findsOneWidget);
  });

  testWidgets('My themes applies a bundled theme', (tester) async {
    await tester.pumpWidget(harness.app());
    await tester.pumpAndSettle();
    await tester.tap(find.text('My themes'));
    await tester.pumpAndSettle();

    await tester.ensureVisible(find.text('Sakura Breeze'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Sakura Breeze'));
    await tester.pumpAndSettle();
    expect(harness.files.applied, 'sakura-breeze');
    expect(find.text('Theme applied'), findsOneWidget);
  });

  testWidgets('Help and About are reachable from Profile', (tester) async {
    await tester.pumpWidget(harness.app());
    await tester.pumpAndSettle();
    await tester.tap(find.text('Profile'));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Help'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Does Keyzavia read my messages or passwords?'));
    await tester.pumpAndSettle();
    expect(find.textContaining('The keyboard only sees the field'), findsOneWidget);

    await tester.pageBack();
    await tester.pumpAndSettle();
    await reveal(tester, find.text('About'));
    await tester.tap(find.text('About'));
    await tester.pumpAndSettle();
    expect(find.text('Version 1.0.0-dev'), findsOneWidget);
    expect(find.text('Open source licenses'), findsOneWidget);
  });

  testWidgets('an unknown link opens Home', (tester) async {
    await tester.pumpWidget(harness.app());
    await tester.pumpAndSettle();
    await tester.tap(find.text('Profile'));
    await tester.pumpAndSettle();

    ProviderScope.containerOf(
      tester.element(find.byType(FloatingNavBar)),
    ).read(routerProvider).go('/themes/nowhere');
    await tester.pumpAndSettle();
    expect(find.text('Search for a theme'), findsOneWidget);
  });
}
