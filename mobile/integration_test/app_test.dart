import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:keyzavia/bootstrap.dart';
import 'package:keyzavia/core/config/app_config.dart';
import 'package:keyzavia/core/platform/keyboard_bridge.dart';
import 'package:keyzavia/dev/dev_simulations.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// The real app on a phone or emulator, against the local server (`npm run up`), in English.
/// Everything the app saved on that phone is erased first: use a test device. Run with
/// `flutter test integration_test --flavor dev --dart-define-from-file=env/dev.json`; `npm run perf`
/// runs it in profile mode to time the frames (docs/performance.md).
void main() {
  final binding = IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  setUpAll(eraseAppData);

  testWidgets('first start without an account: a free theme found in Explore is applied', (
    tester,
  ) async {
    await launch(tester);
    await tapWhenShown(tester, find.text('Get started'));
    await tapWhenShown(tester, find.text('18 or over'));
    await tapWhenShown(tester, find.text('Continue'));
    // Turning the keyboard on happens in Android's settings, out of reach here (KeyboardTypingTest).
    await tapWhenShown(tester, find.text('Later'));
    await tapWhenShown(tester, find.text('Apply this theme'));
    await tapWhenShown(tester, find.text('Continue'));
    await tapWhenShown(tester, find.text('Discover Keyzavia'));

    await tapWhenShown(tester, find.text('Explore'));
    await typeInto(tester, find.byType(TextField), 'bogolan');
    await tapWhenShown(tester, find.text('Bogolan Earth'));
    await tapWhenShown(tester, find.text('Download and apply'));
    await waitFor(tester, find.text('In use by the keyboard'));

    await tester.pageBack();
    await tapWhenShown(tester, find.text('My themes'));
    await waitFor(tester, find.text('Bogolan Earth'));
  });

  testWidgets('a theme bought from the simulated store is unlocked and applied', (tester) async {
    await launch(tester);
    await tapWhenShown(tester, find.text('Explore'));
    await typeInto(tester, find.byType(TextField), 'kente');
    await tapWhenShown(tester, find.text('Royal Kente'));
    await tapWhenShown(tester, find.textContaining('Buy ·'));
    await tapWhenShown(tester, find.text('Simulate'));
    await waitFor(tester, find.text('Purchase confirmed. Enjoy!'));
    await tapWhenShown(tester, find.text('Download and apply'));
    await waitFor(tester, find.text('In use by the keyboard'));
  });

  testWidgets('Home and Explore scroll smoothly', (tester) async {
    // The screen's own list, not a carousel inside it.
    final list = find.byWidgetPredicate(
      (widget) => widget is Scrollable && widget.axisDirection == AxisDirection.down,
    );
    await launch(tester);
    await waitFor(tester, list);
    Future<void> scroll() async {
      for (var i = 0; i < 3; i++) {
        await tester.fling(list.first, const Offset(0, -900), 2500);
        await tester.pumpAndSettle();
      }
      await tapWhenShown(tester, find.text('Explore'));
      await waitFor(tester, find.byType(TextField));
      for (var i = 0; i < 3; i++) {
        await tester.fling(list.first, const Offset(0, -900), 2500);
        await tester.pumpAndSettle();
      }
    }

    // Frame timings mean something only in profile mode, under flutter drive (npm run perf).
    kProfileMode ? await binding.watchPerformance(scroll, reportKey: 'scrolling') : await scroll();
  });
}

/// As a new installation: no preferences, files, downloaded themes or session.
Future<void> eraseAppData() async {
  await SharedPreferencesAsync().clear();
  await const FlutterSecureStorage().deleteAll();
  final info = await const KeyboardBridge().info();
  for (final path in {info.keyboardDirectory, info.filesDirectory, info.cacheDirectory}) {
    final directory = Directory(path);
    if (!directory.existsSync()) continue;
    for (final entry in directory.listSync()) {
      entry.deleteSync(recursive: true);
    }
  }
}

/// The `dev` app without advertising, so that no full-screen ad covers a step (ads: unit tests).
Future<void> launch(WidgetTester tester) async {
  await bootstrap(
    const AppConfig(
      environment: AppEnvironment.dev,
      serverUrl: String.fromEnvironment('SUPABASE_URL'),
      serverKey: String.fromEnvironment('SUPABASE_ANON_KEY'),
      webUrl: String.fromEnvironment('WEB_URL'),
    ),
    overrides: devSimulations,
  );
  await tester.pump();
}

/// Pumps until [finder] shows: the server and the downloads take real time.
Future<void> waitFor(WidgetTester tester, Finder finder) async {
  final deadline = DateTime.now().add(const Duration(seconds: 30));
  while (finder.evaluate().isEmpty) {
    if (DateTime.now().isAfter(deadline)) {
      // What the screen showed instead, to tell a slow server from a wrong screen.
      final shown = find.byType(Text).evaluate().map((e) => (e.widget as Text).data).nonNulls;
      final typed = find
          .byType(EditableText)
          .evaluate()
          .map(
            (e) => (e.widget as EditableText).controller.text,
          );
      fail(
        'Not shown within 30 s: $finder\nShown: ${shown.toSet().join(' | ')}\n'
        'Typed: ${typed.join(' | ')}',
      );
    }
    await tester.pump(const Duration(milliseconds: 100));
  }
}

Future<void> tapWhenShown(WidgetTester tester, Finder finder) async {
  await waitFor(tester, finder);
  await tester.ensureVisible(finder.first);
  await tester.pumpAndSettle();
  await tester.tap(finder.first);
  await tester.pumpAndSettle();
}

/// Types [text] in a field as Android's keyboard does. `enterText` needs the simulated keyboard of
/// `flutter test`, which `flutter drive --profile` (npm run perf) does not install.
Future<void> typeInto(WidgetTester tester, Finder field, String text) async {
  await tapWhenShown(tester, field);
  tester
      .state<EditableTextState>(find.descendant(of: field, matching: find.byType(EditableText)))
      .updateEditingValue(
        TextEditingValue(
          text: text,
          selection: TextSelection.collapsed(offset: text.length),
        ),
      );
  await tester.pumpAndSettle();
}
