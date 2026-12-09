import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:keyzavia/core/platform/keyboard_bridge.dart';
import 'package:keyzavia/features/catalog/domain/catalog.dart';
import 'package:keyzavia/features/catalog/presentation/catalog_widgets.dart';

import 'support/app_harness.dart';

/// Emojis, stickers, fonts and sounds (INTAKE §10, §11), reached from Home.
void main() {
  late AppHarness harness;

  setUp(() async {
    harness = AppHarness();
    await harness.init(onboardingDone: true);
    harness.bridge.current = const KeyboardStatus(enabled: true, selected: true);
  });

  Future<void> open(WidgetTester tester, String screen) async {
    await tester.pumpWidget(harness.app());
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(Card, screen));
    await tester.pumpAndSettle();
  }

  testWidgets('emojis are searched and added to the keyboard favorites', (tester) async {
    await open(tester, 'Emojis');
    await tester.tap(find.bySemanticsLabel('grinning face'));
    await tester.pumpAndSettle();
    expect(harness.files.favorites.emojis, ['😀']);

    await tester.enterText(find.byType(SearchBar), 'pizza');
    await tester.pumpAndSettle();
    await tester.tap(find.text('🍕'));
    await tester.pumpAndSettle();
    expect(harness.files.favorites.emojis, ['🍕', '😀']);

    // A long press shows the skin tones; each one can be a favorite of its own.
    await tester.enterText(find.byType(SearchBar), 'thumbs up');
    await tester.pumpAndSettle();
    await tester.longPress(find.text('👍'));
    await tester.pumpAndSettle();
    expect(find.text('Skin tones'), findsOneWidget);
    await tester.tap(find.text('👍🏽'));
    await tester.pumpAndSettle();
    expect(harness.files.favorites.emojis.first, '👍🏽');
  });

  testWidgets('a free sticker pack is downloaded, its stickers become favorites', (tester) async {
    await open(tester, 'Stickers');
    expect(find.text('2 stickers · 9.8 KB'), findsOneWidget);
    expect(find.byType(PremiumBadge), findsOneWidget); // Hello Words.

    await tester.tap(find.byTooltip('Download'));
    await tester.pumpAndSettle();
    expect(find.text('Pack downloaded: find it in the keyboard'), findsOneWidget);
    expect(harness.downloader.of(ContentKind.stickerPack).single.slug, 'keyzavia-moods');

    await tester.tap(find.text('Keyzavia Moods'));
    await tester.pumpAndSettle();
    await tester.tap(find.bySemanticsLabel('happy'));
    await tester.pumpAndSettle();
    expect(harness.files.favorites.stickers, ['keyzavia-moods/happy']);

    await tester.tap(find.byTooltip('Delete'));
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(TextButton, 'Delete'));
    await tester.pumpAndSettle();
    expect(find.text('Pack deleted'), findsOneWidget);
    expect(harness.downloader.of(ContentKind.stickerPack), isEmpty);
  });

  testWidgets('a font is chosen for the keys; styled text tells its limits', (tester) async {
    await open(tester, 'Fonts');
    await tester.tap(find.text('Comfortaa'));
    await tester.pumpAndSettle();
    expect(harness.files.installed, ['fonts/comfortaa.ttf']);
    expect(harness.files.saved!.keyFont, 'comfortaa');

    await tester.tap(find.text('Orbitron')); // Premium: locked.
    await tester.pumpAndSettle();
    expect(harness.files.saved!.keyFont, 'comfortaa');

    await reveal(tester, find.text('𝐊𝐞𝐲𝐳𝐚𝐯𝐢𝐚'));
    expect(find.textContaining('never offered in password fields'), findsOneWidget);
  });

  testWidgets('a sound is heard, then chosen; premium sounds stay locked', (tester) async {
    await open(tester, 'Sounds');
    await tester.tap(find.byTooltip('Listen to Bubble'));
    await tester.pumpAndSettle();
    expect(harness.bridge.played, ['unused/bubble/bubble.wav']);

    await tester.tap(find.text('Bubble'));
    await tester.pumpAndSettle();
    expect((harness.files.saved!.soundId, harness.files.saved!.soundEnabled), ('bubble', true));
    expect(find.byTooltip('Listen to Crystal'), findsNothing);
  });
}
