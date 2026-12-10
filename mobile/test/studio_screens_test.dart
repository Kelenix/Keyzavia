import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:keyzavia/core/platform/keyboard_bridge.dart';
import 'package:keyzavia/features/keyboard/domain/keyboard_settings.dart';
import 'package:keyzavia/features/shell/presentation/floating_nav_bar.dart';
import 'package:keyzavia/features/studio/domain/studio_theme.dart';

import 'support/app_harness.dart';

void main() {
  late AppHarness harness;

  setUp(() async {
    harness = AppHarness();
    await harness.init(onboardingDone: true);
    harness.bridge.current = const KeyboardStatus(enabled: true, selected: true);
  });

  Future<void> openCreate(WidgetTester tester) async {
    await tester.pumpWidget(harness.app());
    await tester.pumpAndSettle();
    await tester.tap(
      find.descendant(of: find.byType(FloatingNavBar), matching: find.text('Create')),
    );
    await tester.pumpAndSettle();
  }

  testWidgets('a theme made from a photo is saved, then applied', (tester) async {
    await openCreate(tester);
    expect(find.text('Create your own keyboard'), findsOneWidget);
    await tester.tap(find.text('Create a theme'));
    await tester.pumpAndSettle();
    expect(find.text('New theme'), findsOneWidget);

    harness.bridge.photo = const Size(4000, 3000);
    await tester.tap(find.text('Photo'));
    await tester.pumpAndSettle();
    expect(harness.bridge.cropped, hasLength(1));
    expect(find.text('Reframe'), findsOneWidget);

    await tester.tap(find.widgetWithText(TextButton, 'Save'));
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(FilledButton, 'Save'));
    await tester.pumpAndSettle();
    final saved = harness.studio.themes.single;
    expect(saved.name, 'My theme 1');
    expect(saved.photoSize, const Size(4000, 3000));
    expect(harness.bridge.rendered, hasLength(1));

    await tester.tap(find.widgetWithText(FilledButton, 'Apply'));
    await tester.pumpAndSettle();
    final background = harness.files.studioConfig!['background']! as Map<String, Object?>;
    expect(background['type'], 'image');
    expect(harness.files.installed, contains('theme/background.jpg'));
    expect(find.text('Theme applied'), findsOneWidget);
    expect(find.widgetWithText(TextButton, 'Applied'), findsOneWidget);

    await tester.tap(find.byType(BackButton));
    await tester.pumpAndSettle();
    expect(find.text('My theme 1'), findsOneWidget);
    expect(find.text('1 of 3 themes created with the free version'), findsOneWidget);
  });

  testWidgets('leaving with changes asks first', (tester) async {
    await openCreate(tester);
    await tester.tap(find.text('Create a theme'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Gradient'));
    await tester.pumpAndSettle();
    expect(find.text('Add a color'), findsOneWidget);

    await tester.tap(find.byType(BackButton));
    await tester.pumpAndSettle();
    expect(find.text('Leave without saving?'), findsOneWidget);
    await tester.tap(find.text('Leave'));
    await tester.pumpAndSettle();
    expect(find.text('Create your own keyboard'), findsOneWidget);
    expect(harness.studio.themes, isEmpty);
  });

  testWidgets('says when a font chosen in Fonts replaces the theme font', (tester) async {
    harness.files.saved = KeyboardSettings.defaults('en').copyWith(keyFont: () => 'comfortaa');
    await openCreate(tester);
    await tester.tap(find.text('Create a theme'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Font'));
    await tester.pumpAndSettle();

    await tester.tap(find.text("Use the theme's font"));
    await tester.pumpAndSettle();
    expect(harness.files.saved!.keyFont, isNull);
    expect(find.text("Use the theme's font"), findsNothing);
  });

  testWidgets('the free version keeps three themes', (tester) async {
    harness.studio.themes.addAll([
      for (final i in [1, 2, 3])
        StudioTheme(id: 't$i', name: 'Theme $i', updatedAt: DateTime.utc(2026, 12, i)),
    ]);
    await openCreate(tester);
    expect(find.text('3 of 3 themes created with the free version'), findsOneWidget);

    await tester.tap(find.text('Create a theme'));
    await tester.pumpAndSettle();
    expect(find.text('Limit reached'), findsOneWidget);
    expect(find.text('New theme'), findsNothing);
  });

  testWidgets('Keyzavia Plus lifts the limit', (tester) async {
    harness.billing.extra.add({'scope': 'plus', 'source': 'subscription', 'until': null});
    harness.studio.themes.addAll([
      for (final i in [1, 2, 3])
        StudioTheme(id: 't$i', name: 'Theme $i', updatedAt: DateTime.utc(2026, 12, i)),
    ]);
    await openCreate(tester);
    expect(find.textContaining('themes created with the free version'), findsNothing);

    await tester.tap(find.text('Create a theme'));
    await tester.pumpAndSettle();
    expect(find.text('Limit reached'), findsNothing);
  });
}
