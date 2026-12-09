import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:keyzavia/app/app.dart';
import 'package:keyzavia/core/config/app_config.dart';

Widget _app() => ProviderScope(
  overrides: [
    appConfigProvider.overrideWithValue(const AppConfig(environment: AppEnvironment.dev)),
  ],
  child: const KeyzaviaApp(),
);

void main() {
  testWidgets('opens on Home and navigates through the five sections', (tester) async {
    await tester.pumpWidget(_app());
    await tester.pumpAndSettle();

    expect(find.byType(NavigationBar), findsOneWidget);
    expect(find.text('Your keys. Your style.'), findsOneWidget);

    for (final label in ['Explore', 'Create', 'My themes', 'Profile']) {
      await tester.tap(find.descendant(of: find.byType(NavigationBar), matching: find.text(label)));
      await tester.pumpAndSettle();
      expect(find.widgetWithText(AppBar, label), findsOneWidget);
    }
  });

  testWidgets('uses the French copy when the device is in French', (tester) async {
    tester.platformDispatcher.localesTestValue = const [Locale('fr')];
    addTearDown(tester.platformDispatcher.clearLocalesTestValue);

    await tester.pumpWidget(_app());
    await tester.pumpAndSettle();

    expect(find.text('Ton clavier. Ton style.'), findsOneWidget);
    expect(find.text('Mes thèmes'), findsOneWidget);
  });
}
