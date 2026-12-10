import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:keyzavia/app/router.dart';
import 'package:keyzavia/core/platform/keyboard_bridge.dart';
import 'package:keyzavia/features/onboarding/application/onboarding_provider.dart';
import 'package:keyzavia/features/shell/presentation/floating_nav_bar.dart';

import 'support/app_harness.dart';

/// The user comes back from one of Android's screens.
Future<void> returnToApp(WidgetTester tester) async {
  tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
  tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
  await tester.pumpAndSettle();
}

void main() {
  late AppHarness harness;

  setUp(() async {
    harness = AppHarness();
    await harness.init();
  });

  testWidgets('from install to a ready keyboard with a theme, without any account', (tester) async {
    await tester.pumpWidget(harness.app());
    await tester.pumpAndSettle();
    expect(find.text('Welcome to Keyzavia'), findsOneWidget);
    await tester.tap(find.text('Get started'));
    await tester.pumpAndSettle();

    // Privacy: the age group must be answered before going on.
    expect(find.text('Step 2 of 7'), findsOneWidget);
    expect(
      tester.widget<FilledButton>(find.widgetWithText(FilledButton, 'Continue')).onPressed,
      isNull,
    );
    await tester.tap(find.text('18 or over'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Share anonymous usage statistics'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Continue'));
    await tester.pumpAndSettle();

    // Enable: Android's settings open; coming back turned on moves to the next step.
    await tester.tap(find.text('Open settings'));
    expect(harness.bridge.settingsOpened, 1);
    harness.bridge.current = const KeyboardStatus(enabled: true, selected: false);
    await returnToApp(tester);

    // Select: the system picker; Keyzavia chosen moves to the next step.
    expect(find.text('Choose Keyzavia'), findsOneWidget);
    await tester.tap(find.text('Choose the keyboard'));
    expect(harness.bridge.pickerShown, 1);
    harness.bridge.current = const KeyboardStatus(enabled: true, selected: true);
    await returnToApp(tester);

    // Theme: "Automatic" is preselected; Graphite is applied for the keyboard.
    expect(find.text('Pick your first theme'), findsOneWidget);
    await tester.ensureVisible(find.text('Graphite'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Graphite'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Apply this theme'));
    await tester.pumpAndSettle();
    expect(harness.files.applied, 'graphite');

    // Try, then done.
    expect(find.text('Try your keyboard'), findsOneWidget);
    expect(find.text("Keyzavia isn't the keyboard in use yet."), findsNothing);
    await tester.tap(find.text('Continue'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Discover Keyzavia'));
    await tester.pumpAndSettle();

    expect(find.byType(FloatingNavBar), findsOneWidget);
    expect(harness.preferences.getBool(OnboardingDoneNotifier.key), isTrue);
    expect(harness.preferences.getBool('privacy.statistics'), isTrue);
    expect(find.text('Finish setting up Keyzavia to type with your themes.'), findsNothing);
  });

  testWidgets('minors are not asked for statistics', (tester) async {
    await tester.pumpWidget(harness.app());
    await tester.pumpAndSettle();
    await tester.tap(find.text('Get started'));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Under 18'));
    await tester.pumpAndSettle();
    expect(find.text('Share anonymous usage statistics'), findsNothing);
    expect(find.text('No usage statistics are collected for users under 18.'), findsOneWidget);
  });

  testWidgets('set-up can be left for later and is then recalled on Home', (tester) async {
    await tester.pumpWidget(harness.app());
    await tester.pumpAndSettle();
    await tester.tap(find.text('Get started'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('18 or over'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Continue'));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Later'));
    await tester.pumpAndSettle();
    expect(find.text('Pick your first theme'), findsOneWidget);
    await tester.tap(find.text('Apply this theme'));
    await tester.pumpAndSettle();
    expect(harness.files.applied, isNull); // Automatic: the keyboard's own default.
    expect(find.text("Keyzavia isn't the keyboard in use yet."), findsOneWidget);
    await tester.tap(find.text('Continue'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Discover Keyzavia'));
    await tester.pumpAndSettle();

    expect(find.text('Finish setting up Keyzavia to type with your themes.'), findsOneWidget);
    await tester.tap(find.text('Set up'));
    await tester.pumpAndSettle();
    expect(find.widgetWithText(AppBar, 'Keyboard'), findsOneWidget);
  });

  testWidgets('links from the keyboard wait for the onboarding', (tester) async {
    await tester.pumpWidget(harness.app());
    await tester.pumpAndSettle();
    final container = ProviderScope.containerOf(tester.element(find.byType(MaterialApp)));
    container.read(routerProvider).go(Routes.keyboard);
    await tester.pumpAndSettle();

    expect(find.text('Welcome to Keyzavia'), findsOneWidget);
    expect(find.byType(FloatingNavBar), findsNothing);
  });
}
