import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:keyzavia/app/router.dart';
import 'package:keyzavia/core/config/app_config.dart';
import 'package:keyzavia/core/platform/keyboard_bridge.dart';
import 'package:keyzavia/features/billing/data/billing_store.dart';
import 'package:keyzavia/features/catalog/application/catalog_providers.dart';
import 'package:keyzavia/features/keyboard/application/keyboard_providers.dart';
import 'package:keyzavia/features/privacy/application/privacy_provider.dart';
import 'package:keyzavia/features/statistics/application/statistics.dart';

import 'support/app_harness.dart';

void main() {
  late AppHarness harness;

  setUp(() async {
    harness = AppHarness();
    await harness.init(onboardingDone: true);
  });

  ProviderContainer container(WidgetTester tester) =>
      ProviderScope.containerOf(tester.element(find.byType(MaterialApp)));

  Future<void> start(WidgetTester tester) async {
    await tester.pumpWidget(harness.app());
    await tester.pumpAndSettle();
  }

  Future<void> openAccount(WidgetTester tester) async {
    await tester.tap(find.text('Profile'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Account'));
    await tester.pumpAndSettle();
  }

  Future<void> signIn(WidgetTester tester, String address, {String code = '123456'}) async {
    await tester.enterText(find.byType(TextField), address);
    await tester.tap(find.text('Get a code'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField), code);
    await tester.tap(find.text('Confirm'));
    await tester.pumpAndSettle();
  }

  group('account', () {
    testWidgets('an e-mail added with its code keeps this phone\'s favorites', (tester) async {
      await harness.preferences.setStringList(FavoritesNotifier.key, ['t1']);
      await start(tester);
      await openAccount(tester);
      expect(find.textContaining('You do not need an account'), findsOneWidget);

      await signIn(tester, 'lea@keyzavia.test', code: '000000');
      expect(
        find.text('We sent a 6-digit code to lea@keyzavia.test. It is valid for 10 minutes.'),
        findsOneWidget,
      );
      expect(find.text('This code is wrong or has expired.'), findsOneWidget);

      await tester.enterText(find.byType(TextField), '123456');
      await tester.tap(find.text('Confirm'));
      await tester.pumpAndSettle();
      expect(find.text('Signed in as lea@keyzavia.test'), findsOneWidget);
      expect(find.text('Done: your account is ready.'), findsOneWidget);
      expect(container(tester).read(favoritesProvider), {'t1'});
      expect(harness.account.favoritesSaved, {'t1'});
    });

    testWidgets('signing in to an existing account brings both together', (tester) async {
      await harness.preferences.setStringList(FavoritesNotifier.key, ['t1']);
      await harness.preferences.setString('privacy.ageGroup', 'adult');
      await harness.preferences.setBool('privacy.statistics', true);
      harness.store.held.add(
        const StorePurchase(
          productId: 'kz_remove_ads',
          status: StorePurchaseStatus.purchased,
          token: 'token-kz_remove_ads',
        ),
      );
      harness.account.existing['sam@keyzavia.test'] = (
        favorites: {'t2'},
        settings: {
          'languages': ['it'],
          'heightScale': 1.1,
        },
      );
      await start(tester);
      expect(harness.account.privacySaved, ['user-1 adult true']);
      final checked = harness.store.completed.length;

      await openAccount(tester);
      await tester.enterText(find.byType(TextField), 'sam@keyzavia.test');
      await tester.tap(find.text('Get a code'));
      await tester.pumpAndSettle();
      expect(find.textContaining('already has a Keyzavia account'), findsOneWidget);
      await tester.enterText(find.byType(TextField), '123456');
      await tester.tap(find.text('Confirm'));
      await tester.pumpAndSettle();

      expect(container(tester).read(favoritesProvider), {'t1', 't2'});
      expect(harness.account.favoritesSaved, {'t1', 't2'});
      expect(harness.files.saved?.languages, ['it']);
      expect(harness.account.privacySaved.last, 'user-100 adult true');
      // The phone's purchases are checked again, for the account.
      expect(harness.store.completed.length, checked + 1);
    });

    testWidgets('signing out leaves the account\'s favorites, not the settings', (tester) async {
      await start(tester);
      await openAccount(tester);
      await signIn(tester, 'lea@keyzavia.test');
      await container(tester).read(favoritesProvider.notifier).toggle('t1');
      final settings = harness.files.saved;

      await tester.tap(find.text('Sign out'));
      await tester.pumpAndSettle();
      expect(find.textContaining('Your keyboard settings stay on this phone'), findsOneWidget);
      await tester.tap(find.widgetWithText(FilledButton, 'Sign out'));
      await tester.pumpAndSettle();

      expect(find.text('You are signed out.'), findsOneWidget);
      expect(find.text('Get a code'), findsOneWidget);
      expect(container(tester).read(favoritesProvider), isEmpty);
      expect(harness.files.saved, same(settings));
    });

    testWidgets('deleting the data asks first, then starts as a new installation', (
      tester,
    ) async {
      await harness.preferences.setStringList(FavoritesNotifier.key, ['t1']);
      await start(tester);
      final installation = harness.preferences.getString('device.installation');
      expect(installation, isNotNull);
      await openAccount(tester);

      await tester.tap(find.text('Delete my data'));
      await tester.pumpAndSettle();
      expect(find.textContaining('A Keyzavia Plus subscription is not cancelled'), findsOneWidget);
      await tester.tap(find.text('Cancel'));
      await tester.pumpAndSettle();
      expect(harness.account.deletions, 0);

      await tester.tap(find.text('Delete my data'));
      await tester.pumpAndSettle();
      await tester.tap(find.widgetWithText(FilledButton, 'Delete'));
      await tester.pumpAndSettle();
      expect(harness.account.deletions, 1);
      expect(find.text('Your data has been deleted.'), findsOneWidget);
      expect(container(tester).read(favoritesProvider), isEmpty);
      final renewed = harness.preferences.getString('device.installation');
      expect(renewed, isNot(installation));
      // Declared at once: the server takes statistics only from a declared installation.
      expect(harness.statistics.declared.last, renewed);
    });

    testWidgets('offline, a deletion says so and changes nothing', (tester) async {
      await start(tester);
      await openAccount(tester);
      harness.account.offline = true;
      await tester.tap(find.text('Delete my data'));
      await tester.pumpAndSettle();
      await tester.tap(find.widgetWithText(FilledButton, 'Delete'));
      await tester.pumpAndSettle();
      expect(find.text('No connection. Try again once you are online.'), findsOneWidget);
      expect(harness.account.deletions, 0);
    });

    testWidgets('the privacy policy opens on the website, in the app\'s language', (
      tester,
    ) async {
      harness.config = const AppConfig(
        environment: AppEnvironment.dev,
        webUrl: 'https://keyzavia.kelenix.com',
      );
      await start(tester);
      container(tester).read(routerProvider).go(Routes.privacy);
      await tester.pumpAndSettle();
      await tester.tap(find.text('Privacy policy'));
      await tester.pumpAndSettle();
      expect(harness.bridge.opened, ['https://keyzavia.kelenix.com/privacy.html?lang=en']);
    });
  });

  group('sync', () {
    testWidgets('a change made offline is sent at the next start', (tester) async {
      harness.account.offline = true;
      await start(tester);
      await container(tester).read(favoritesProvider.notifier).toggle('t2');
      await tester.pumpAndSettle();
      expect(harness.account.favoritesSaved, isEmpty);

      harness.account.offline = false;
      await tester.pumpWidget(const SizedBox());
      await start(tester);
      expect(harness.account.favoritesSaved, {'t2'});
    });

    testWidgets('keyboard settings are sent once they rest', (tester) async {
      await start(tester);
      await container(
        tester,
      ).read(keyboardSettingsProvider.notifier).change((s) => s.copyWith(languages: ['fr']));
      await tester.pump(const Duration(seconds: 1));
      expect(harness.account.settingsSaved?['languages'], isNot(['fr']));
      await tester.pump(const Duration(seconds: 2));
      expect(harness.account.settingsSaved?['languages'], ['fr']);
    });
  });

  group('statistics', () {
    testWidgets('activity is counted without consent; events never are', (tester) async {
      harness.bridge.current = const KeyboardStatus(enabled: true, selected: true);
      await start(tester);
      container(tester).read(routerProvider).go(Routes.themeOf('sakura-breeze'));
      await tester.pumpAndSettle();
      await container(tester).read(statisticsProvider).flush();
      expect(harness.statistics.activity, [true]);
      expect(harness.statistics.events, isEmpty);
    });

    testWidgets('an adult who said yes sends the allowed events; a minor never', (
      tester,
    ) async {
      await harness.preferences.setString('privacy.ageGroup', 'adult');
      await harness.preferences.setBool('privacy.statistics', true);
      await start(tester);
      final statistics = container(tester).read(statisticsProvider);
      container(tester).read(routerProvider).go(Routes.themeOf('sakura-breeze'));
      await tester.pumpAndSettle();

      harness.statistics.offline = true;
      await statistics.flush();
      expect(harness.statistics.events, isEmpty);
      harness.statistics.offline = false;
      await statistics.flush();
      expect(harness.statistics.events, ['app_opened', 'theme_viewed']);

      await container(tester).read(privacyProvider.notifier).setAgeGroup(AgeGroup.minor);
      container(tester).read(routerProvider).go(Routes.premium);
      await tester.pumpAndSettle();
      await statistics.flush();
      expect(harness.statistics.events, ['app_opened', 'theme_viewed']);
    });
  });
}
