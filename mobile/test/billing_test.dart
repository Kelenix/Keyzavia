import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:keyzavia/core/platform/keyboard_bridge.dart';
import 'package:keyzavia/features/ads/domain/ads.dart';
import 'package:keyzavia/features/billing/data/billing_api.dart';
import 'package:keyzavia/features/billing/data/billing_store.dart';
import 'package:keyzavia/features/billing/domain/rights.dart';
import 'package:keyzavia/features/catalog/domain/catalog.dart';
import 'package:keyzavia/features/content/domain/downloaded_content.dart';
import 'package:keyzavia/features/keyboard/domain/keyboard_settings.dart';
import 'package:keyzavia/features/shell/presentation/floating_nav_bar.dart';

import 'support/app_harness.dart';
import 'support/catalog_fixture.dart';

void main() {
  int seconds(DateTime date) => date.millisecondsSinceEpoch ~/ 1000;

  group('rights', () {
    final now = DateTime.now();
    final catalog = testCatalog();

    test('unlock what they name, until they end', () {
      final rights = Rights.fromToken(
        rightsToken([
          {'scope': 'content', 'kind': 'theme', 'slug': 'neon-night', 'source': 'purchase'},
          {
            'scope': 'content',
            'kind': 'theme',
            'slug': 'sunset',
            'source': 'reward',
            'until': seconds(now.add(const Duration(hours: 1))),
          },
        ]),
      );
      expect(rights.allowsItem(catalog.theme('neon-night')!, now), isTrue);
      expect(rights.allowsItem(catalog.theme('sakura-breeze')!, now), isTrue); // Free.
      expect(rights.allowsItem(catalog.stickerPacks.last, now), isFalse);
      expect(rights.allows(ContentKind.theme, 'sunset', ContentAccess.premium, now), isTrue);
      final later = now.add(const Duration(hours: 2));
      expect(rights.allows(ContentKind.theme, 'sunset', ContentAccess.premium, later), isFalse);
      expect(rights.rewards(now).single.slug, 'sunset');
      expect(rights.nextChange(now)!.difference(now).inMinutes, closeTo(60, 1));
      expect(rights.adFree(now), isFalse);
    });

    test('Keyzavia Plus opens premium items and removes ads, not items sold alone', () {
      final plus = Rights.fromToken(
        rightsToken([
          {'scope': 'plus', 'source': 'subscription'},
        ]),
      );
      expect(plus.allows(ContentKind.theme, 'any', ContentAccess.premium, now), isTrue);
      expect(plus.allows(ContentKind.theme, 'any', ContentAccess.purchase, now), isFalse);
      expect(plus.adFree(now), isTrue);
    });

    test('an old or unreadable token grants nothing', () {
      final old = Rights.fromToken(
        rightsToken([
          {'scope': 'remove_ads', 'source': 'purchase'},
        ], validity: const Duration(hours: -1)),
      );
      expect(old.adFree(now), isFalse);
      expect(Rights.fromToken('not a token').items, isEmpty);
    });
  });

  group('ads', () {
    test('settings come from the back-office, with safe defaults', () {
      const defaults = AdsSettings();
      expect(defaults.formats, AdFormat.values.toSet());
      expect(defaults.interstitialInterval, const Duration(minutes: 4));
      final custom = AdsSettings.fromJson({'banner': false, 'interstitialMinIntervalSeconds': 600});
      expect(custom.formats, isNot(contains(AdFormat.banner)));
      expect(custom.interstitialInterval, const Duration(minutes: 10));
      expect(AdsSettings.fromJson('broken').formats, AdFormat.values.toSet());
      expect(RewardSettings.fromJson({'dailyLimit': 5}).dailyLimit, 5);
      expect(RewardSettings.fromJson(null).duration, const Duration(hours: 24));
    });

    test('interstitials are rare and never interrupt an important action', () {
      final start = DateTime(2026, 12, 10, 9);
      bool due(Duration after, {bool busy = false}) => interstitialDue(
        now: start.add(after),
        lastShown: start,
        interval: const Duration(minutes: 4),
        busy: busy,
      );
      expect(due(const Duration(minutes: 3)), isFalse);
      expect(due(const Duration(minutes: 4)), isTrue);
      expect(due(const Duration(minutes: 9), busy: true), isFalse);
    });

    test('a production build without its own ad units shows no ads', () {
      expect(AdUnits.fromEnvironment(), isNull);
    });
  });

  group('buying', () {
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
      await tester.tap(
        find.descendant(of: find.byType(FloatingNavBar), matching: find.text(label)),
      );
      await tester.pumpAndSettle();
    }

    Future<void> buy(WidgetTester tester, String button) async {
      await reveal(tester, find.text(button));
      await tester.tap(find.text(button));
      await tester.pumpAndSettle();
      expect(find.text('Simulate this purchase?'), findsOneWidget);
      await tester.tap(find.text('Simulate'));
      await tester.pumpAndSettle();
    }

    Future<void> openNeonNight(WidgetTester tester) async {
      await openTab(tester, 'Explore');
      await reveal(tester, find.text('Neon Night').first);
      await tester.tap(find.text('Neon Night').first);
      await tester.pumpAndSettle();
    }

    testWidgets('a simulated purchase grants the theme, which is then downloaded', (tester) async {
      await start(tester);
      await openNeonNight(tester);
      await reveal(tester, find.text('Glow pack · €2.49')); // The pack that also holds it.
      expect(find.text('Simulated purchase: no real payment.'), findsOneWidget);

      await buy(tester, 'Buy · €0.99');
      expect(find.text('Purchase confirmed. Enjoy!'), findsOneWidget);
      expect(harness.store.completed, ['kz_theme_neon_night']);
      // The keyboard gets the rights.
      final rights = Rights.fromToken(harness.files.rights!);
      expect(rights.rightTo(ContentKind.theme, 'neon-night', DateTime.now()), isNotNull);

      await reveal(tester, find.text('Download and apply'));
      await tester.tap(find.text('Download and apply'));
      await tester.pumpAndSettle();
      expect(harness.files.applied, 'neon-night');
    });

    testWidgets('a pending payment unlocks nothing yet', (tester) async {
      harness.store.outcome = StorePurchaseStatus.pending;
      harness.billing.pending = true; // The server reads the same state from Google Play.
      await start(tester);
      await openNeonNight(tester);
      await buy(tester, 'Buy · €0.99');
      expect(find.textContaining('Payment pending'), findsOneWidget);
      expect(find.text('Download and apply'), findsNothing);
      expect(harness.store.completed, isEmpty);
    });

    testWidgets('ads are removed for good, and purchases come back on a new phone', (
      tester,
    ) async {
      await start(tester);
      await openTab(tester, 'Profile');
      await tester.tap(find.text('My purchases'));
      await tester.pumpAndSettle();
      expect(find.text('Remove ads for good'), findsOneWidget);

      await buy(tester, 'Buy · €2.99');
      expect(find.text('No ads: thank you for your support!'), findsOneWidget);
      expect(find.text('kz_remove_ads'), findsOneWidget); // In the list of purchases.

      // A new phone: the server knows nothing yet, Google Play still holds the purchase.
      harness.billing.verified.clear();
      await reveal(tester, find.text('Restore my purchases'));
      await tester.tap(find.text('Restore my purchases'));
      await tester.pumpAndSettle();
      expect(find.text('1 purchase restored'), findsOneWidget);
      expect(harness.billing.verified, {'kz_remove_ads'});
    });

    testWidgets('when a video\'s day is over, the last free theme comes back', (tester) async {
      harness.downloader.items.add(
        DownloadedContent(
          kind: ContentKind.theme,
          id: 't3',
          slug: 'neon-night',
          name: const LocalizedText({'en': 'Neon Night'}),
          version: 1,
          files: const ['theme.json'],
          sizeBytes: 1,
          directory: Directory('unused/neon-night'),
          access: ContentAccess.premium,
        ),
      );
      await harness.preferences.setString('theme.applied', 'neon-night');
      await harness.preferences.setString('theme.fallback', 'sakura-breeze');
      harness.files.fallback = 'sakura-breeze';

      await start(tester); // The video's right ended while the app was closed.
      expect(find.textContaining('“Neon Night” is no longer included'), findsOneWidget);
      expect(harness.files.applied, 'sakura-breeze');
      expect(harness.preferences.getString('theme.applied'), 'sakura-breeze');
    });

    testWidgets('Keyzavia Plus: its benefits and monthly price, then the subscription', (
      tester,
    ) async {
      await start(tester);
      await tester.tap(find.byTooltip('Keyzavia Plus')); // Home's button.
      await tester.pumpAndSettle();
      expect(find.text('Every premium theme included'), findsOneWidget);
      await reveal(tester, find.text('€2.99 / month'));
      await reveal(tester, find.textContaining('Cancel it anytime in Google Play'));

      await buy(tester, 'Subscribe');
      expect(find.text('Purchase confirmed. Enjoy!'), findsOneWidget);
      expect(harness.store.completed, ['kz_plus']);
      expect(Rights.fromToken(harness.files.rights!).hasPlus(DateTime.now()), isTrue);
      expect(find.text('Keyzavia Plus is active'), findsWidgets);
      await reveal(tester, find.text('Renews on January 10, 2027.'));
      expect(find.text('Subscribe'), findsNothing);

      await reveal(tester, find.text('Manage my subscription'));
      await tester.tap(find.text('Manage my subscription'));
      await tester.pumpAndSettle();
      expect(harness.bridge.subscriptionsOpened, ['kz_plus']);
    });

    testWidgets('locked premium content leads to Keyzavia Plus', (tester) async {
      await start(tester);
      await openNeonNight(tester);
      await reveal(tester, find.text('Discover Keyzavia Plus'));
      await tester.tap(find.text('Discover Keyzavia Plus'));
      await tester.pumpAndSettle();
      await reveal(tester, find.text('€2.99 / month'));
    });

    testWidgets('a payment put on hold keeps the offer away and says what to do', (tester) async {
      harness.billing.plus = PlusSubscription.fromJson({
        'state': 'on_hold',
        'expires_at': '2026-12-01T12:00:00Z',
        'environment': 'mock',
      });
      await start(tester);
      await tester.tap(find.byTooltip('Keyzavia Plus'));
      await tester.pumpAndSettle();
      await reveal(tester, find.textContaining('On hold: the payment did not go through'));
      await reveal(tester, find.text('Manage my subscription'));
      expect(find.text('Subscribe'), findsNothing);
    });

    testWidgets('when Keyzavia Plus is over, the free theme and the default font come back', (
      tester,
    ) async {
      DownloadedContent premium(ContentKind kind, String slug) => DownloadedContent(
        kind: kind,
        id: slug,
        slug: slug,
        name: LocalizedText({'en': slug}),
        version: 1,
        files: const ['file'],
        sizeBytes: 1,
        directory: Directory('unused/$slug'),
        access: ContentAccess.premium,
      );
      harness.downloader.items.addAll([
        premium(ContentKind.theme, 'neon-night'),
        premium(ContentKind.font, 'pacifico'),
      ]);
      harness.files.saved = KeyboardSettings.defaults('en').copyWith(keyFont: () => 'pacifico');
      await harness.preferences.setString('theme.applied', 'neon-night');
      await harness.preferences.setString('theme.fallback', 'sakura-breeze');
      harness.files.fallback = 'sakura-breeze';

      await start(tester); // The subscription ended while the app was closed: no right left.
      expect(find.textContaining('“neon-night” is no longer included'), findsOneWidget);
      expect(harness.files.applied, 'sakura-breeze');
      expect(harness.files.saved!.keyFont, isNull);
    });
  });
}
