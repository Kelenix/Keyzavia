import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:keyzavia/app/router.dart';

import 'support/app_harness.dart';

/// INTAKE §25, change of orientation: a phone held sideways (914 × 411 points). A screen whose
/// content overflows reports an error, which fails the test with the screen's route.
void main() {
  late AppHarness harness;
  final verticalList = find.byWidgetPredicate(
    (widget) => widget is Scrollable && widget.axisDirection == AxisDirection.down,
  );

  Future<void> holdSideways(WidgetTester tester) async {
    tester.view.physicalSize = const Size(2400, 1080);
    tester.view.devicePixelRatio = 2.625;
    addTearDown(tester.view.reset);
  }

  setUp(() => harness = AppHarness());

  testWidgets('the onboarding fits a phone held sideways', (tester) async {
    await harness.init();
    await holdSideways(tester);
    await tester.pumpWidget(harness.app());
    await tester.pumpAndSettle();

    for (final step in [
      'Get started',
      '18 or over',
      'Continue',
      'Later',
      'Apply this theme',
      'Continue',
      'Discover Keyzavia',
    ]) {
      // Like a person, scroll the step's list to what is below.
      if (find.text(step).evaluate().isEmpty) {
        await tester.scrollUntilVisible(find.text(step), 100, scrollable: verticalList.first);
      }
      await tester.ensureVisible(find.text(step).first);
      await tester.pumpAndSettle();
      await tester.tap(find.text(step).first);
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull, reason: 'after "$step"');
    }
    expect(find.byType(NavigationRail), findsOneWidget); // Beside the screen, not under it.
  });

  testWidgets('every screen fits a phone held sideways', (tester) async {
    await harness.init(onboardingDone: true);
    await holdSideways(tester);
    await tester.pumpWidget(harness.app());
    await tester.pumpAndSettle();
    final router = ProviderScope.containerOf(
      tester.element(find.byType(MaterialApp)),
    ).read(routerProvider);

    for (final route in [
      Routes.home,
      Routes.explore,
      Routes.create,
      Routes.myThemes,
      Routes.profile,
      Routes.keyboard,
      Routes.privacy,
      Routes.support,
      Routes.about,
      Routes.purchases,
      Routes.account,
      Routes.inbox,
      Routes.premium,
      Routes.emojis,
      Routes.stickers,
      Routes.stickerPackOf('keyzavia-moods'),
      Routes.fonts,
      Routes.sounds,
      Routes.themeOf('sakura-breeze'),
      Routes.collectionOf('holidays'),
      Routes.studioNew,
    ]) {
      router.go(route);
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull, reason: route);
      expect(router.state.matchedLocation, route, reason: 'opened, not redirected');
    }
  });
}
