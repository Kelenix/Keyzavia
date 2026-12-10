import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:keyzavia/core/platform/keyboard_bridge.dart';
import 'package:keyzavia/features/catalog/application/catalog_providers.dart';
import 'package:keyzavia/features/content/domain/downloaded_content.dart';
import 'package:keyzavia/features/shell/presentation/floating_nav_bar.dart';

import 'support/app_harness.dart';
import 'support/catalog_fixture.dart';

void main() {
  late AppHarness harness;

  setUp(() async {
    harness = AppHarness();
    await harness.init(onboardingDone: true);
    harness.bridge.current = const KeyboardStatus(enabled: true, selected: true);
  });

  Future<void> start(WidgetTester tester) async {
    await tester.pumpWidget(harness.app());
    await tester.pumpAndSettle();
  }

  Future<void> openTab(WidgetTester tester, String label) async {
    await tester.tap(find.descendant(of: find.byType(FloatingNavBar), matching: find.text(label)));
    await tester.pumpAndSettle();
  }

  Future<void> openTheme(WidgetTester tester, String name) async {
    await reveal(tester, find.text(name).first);
    await tester.tap(find.text(name).first);
    await tester.pumpAndSettle();
  }

  testWidgets('Explorer searches, filters by category and by free or premium', (tester) async {
    await start(tester);
    await openTab(tester, 'Explore');
    expect(find.text('4 themes · Most popular'), findsOneWidget);

    await tester.enterText(find.byType(SearchBar), 'beach');
    await tester.pumpAndSettle();
    expect(find.text('Tropical Summer'), findsOneWidget);
    expect(find.text('1 theme · Most popular'), findsOneWidget);

    await tester.tap(find.byTooltip('Clear search'));
    await tester.pump();
    await tester.tap(find.widgetWithText(ChoiceChip, 'Nature'));
    await tester.pumpAndSettle();
    expect(find.text('2 themes · Most popular'), findsOneWidget);
    expect(find.text('Neon Night'), findsNothing);

    await tester.tap(find.text('Premium').first);
    await tester.pumpAndSettle();
    expect(find.text('No theme found'), findsOneWidget);
    await tester.tap(find.text('Reset filters'));
    await tester.pumpAndSettle();
    expect(find.text('4 themes · Most popular'), findsOneWidget);
  });

  testWidgets('Home shows the catalog sections and leads to Explorer', (tester) async {
    await start(tester);
    expect(find.text('Holidays'), findsOneWidget);
    expect(find.text('Popular categories'), findsOneWidget);

    await tester.tap(find.widgetWithText(ActionChip, 'Love'));
    await tester.pumpAndSettle();
    expect(find.widgetWithText(AppBar, 'Explore'), findsOneWidget);
    expect(find.text('1 theme · Most popular'), findsOneWidget);
    expect(find.text('Pink Love'), findsOneWidget);

    await openTab(tester, 'Home');
    await reveal(tester, find.text('Trending'));
    await reveal(tester, find.text('Create your own theme'));
  });

  testWidgets('Home search opens Explorer with the results', (tester) async {
    await start(tester);
    await tester.enterText(find.byType(SearchBar), 'neon');
    await tester.testTextInput.receiveAction(TextInputAction.search);
    await tester.pumpAndSettle();
    expect(find.widgetWithText(AppBar, 'Explore'), findsOneWidget);
    expect(find.text('1 theme · Most popular'), findsOneWidget);
  });

  testWidgets('a free theme is downloaded and applied at once, then kept in My themes', (
    tester,
  ) async {
    await start(tester);
    await openTab(tester, 'Explore');
    await openTheme(tester, 'Pink Love');
    await reveal(tester, find.text('About pink-love'));
    await reveal(tester, find.text('Download and apply'));
    await tester.tap(find.text('Download and apply'));
    await tester.pumpAndSettle();
    expect(harness.files.applied, 'pink-love');
    expect(find.text('Theme applied'), findsOneWidget);
    expect(find.text('In use by the keyboard'), findsOneWidget);
    await reveal(tester, find.text('Try the keyboard here'));
    await reveal(tester, find.text('#heart'));

    await tester.pageBack();
    await tester.pumpAndSettle();
    await openTab(tester, 'My themes');
    expect(find.text('Pink Love'), findsOneWidget);
    expect(find.text('Space used: 150.0 KB'), findsOneWidget);

    await tester.tap(find.byTooltip('Delete'));
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(TextButton, 'Delete'));
    await tester.pumpAndSettle();
    expect(find.text('Theme deleted'), findsOneWidget);
    expect(harness.downloader.items, isEmpty);
    expect(harness.files.applied, isNull); // It was in use: back to the keyboard's default.
  });

  testWidgets('a theme bundled in the app is applied without downloading', (tester) async {
    await start(tester);
    await openTab(tester, 'Explore');
    await openTheme(tester, 'Sakura Breeze');
    await reveal(tester, find.text('Apply this theme'));
    await tester.tap(find.text('Apply this theme'));
    await tester.pumpAndSettle();
    expect(harness.files.applied, 'sakura-breeze');
    expect(harness.downloader.items, isEmpty);
  });

  testWidgets('a premium theme stays locked, and refusals are explained', (tester) async {
    await start(tester);
    await openTab(tester, 'Explore');
    await openTheme(tester, 'Neon Night');
    await reveal(tester, find.text('Included in Keyzavia Plus'));
    expect(find.text('Download and apply'), findsNothing);

    await tester.pageBack();
    await tester.pumpAndSettle();
    harness.downloader.failure = const NotEnoughSpace(30 * 1024 * 1024);
    await openTheme(tester, 'Tropical Summer');
    await reveal(tester, find.text('Download and apply'));
    await tester.tap(find.text('Download and apply'));
    await tester.pumpAndSettle();
    expect(find.text('Not enough space: free up 30.0 MB on your phone.'), findsOneWidget);
    expect(find.text('Download and apply'), findsOneWidget);
  });

  testWidgets('favorites are kept on the phone and listed in My themes', (tester) async {
    await start(tester);
    await openTab(tester, 'Explore');
    await openTheme(tester, 'Neon Night');
    await tester.tap(find.byTooltip('Add to favorites'));
    await tester.pumpAndSettle();
    expect(find.byTooltip('Remove from favorites'), findsOneWidget);
    expect(harness.preferences.getStringList(FavoritesNotifier.key), ['t3']);

    await tester.pageBack();
    await tester.pumpAndSettle();
    await openTab(tester, 'My themes');
    await tester.tap(find.text('Favorites'));
    await tester.pumpAndSettle();
    expect(find.text('Neon Night'), findsOneWidget);
  });

  testWidgets('offline, the saved catalog is shown with its date', (tester) async {
    harness.catalog
      ..saved = testCatalog()
      ..server = null;
    await start(tester);
    expect(harness.catalog.fetches, 1);
    expect(find.textContaining('Offline · catalog of'), findsOneWidget);
    await openTab(tester, 'Explore');
    expect(find.text('4 themes · Most popular'), findsOneWidget);
  });

  testWidgets('without a saved catalog, offline shows how to retry', (tester) async {
    harness.catalog.server = null;
    await start(tester);
    expect(find.text('Catalog unavailable'), findsOneWidget);

    harness.catalog.server = testCatalog();
    await tester.tap(find.text('Try again'));
    await tester.pumpAndSettle();
    expect(find.text('Holidays'), findsOneWidget);
  });
}
