import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:keyzavia/core/config/app_config.dart';

import 'support/app_harness.dart';

void main() {
  late AppHarness harness;

  Map<String, Object?> notice(
    String title, {
    String audience = 'all',
    String? link,
    String published = '2026-12-10T08:00:00Z',
  }) => {
    'id': title,
    'title': {'en': title, 'fr': 'FR $title'},
    'body': {'en': 'About $title'},
    'link': link,
    'published_at': published,
    'audience': audience,
  };

  setUp(() async {
    harness = AppHarness();
    await harness.init(onboardingDone: true);
  });

  Future<void> start(WidgetTester tester) async {
    await tester.pumpWidget(harness.app());
    await tester.pumpAndSettle();
  }

  bool dot(WidgetTester tester) => tester.widget<Badge>(find.byType(Badge)).isLabelVisible;

  Future<void> openInbox(WidgetTester tester) async {
    await tester.tap(find.byTooltip('News'));
    await tester.pumpAndSettle();
  }

  testWidgets('the bell shows news until the inbox is opened; a news item opens its screen', (
    tester,
  ) async {
    harness.inbox.rows.add(notice('Winter themes', link: '/premium'));
    await start(tester);
    expect(dot(tester), isTrue);

    await openInbox(tester);
    expect(find.text('Winter themes'), findsOneWidget);
    await tester.pageBack();
    await tester.pumpAndSettle();
    expect(dot(tester), isFalse);

    await openInbox(tester);
    await tester.tap(find.text('Winter themes'));
    await tester.pumpAndSettle();
    expect(find.text('Keyzavia Plus'), findsWidgets);
  });

  testWidgets('subscribers read the news for Plus, others the news for free users', (
    tester,
  ) async {
    harness.inbox.rows.addAll([
      notice('For everyone'),
      notice('For subscribers', audience: 'plus'),
      notice('For free users', audience: 'free'),
    ]);
    await start(tester);
    await openInbox(tester);
    expect(find.text('For everyone'), findsOneWidget);
    expect(find.text('For free users'), findsOneWidget);
    expect(find.text('For subscribers'), findsNothing);

    await tester.pumpWidget(const SizedBox());
    harness.billing.extra.add({'scope': 'plus', 'source': 'subscription', 'until': null});
    await start(tester);
    await openInbox(tester);
    expect(find.text('For subscribers'), findsOneWidget);
    expect(find.text('For free users'), findsNothing);
  });

  testWidgets('without news, the inbox says so', (tester) async {
    await start(tester);
    expect(dot(tester), isFalse);
    await openInbox(tester);
    expect(find.text('Nothing new for now.'), findsOneWidget);
  });

  testWidgets('alerts are off until turned on, and need Android\'s permission', (tester) async {
    harness.config = const AppConfig(
      environment: AppEnvironment.dev,
      serverUrl: 'http://server.test',
      serverKey: 'public-key',
    );
    harness.news.allowed = false;
    await start(tester);
    expect(harness.news.scheduled, isNull);
    await openInbox(tester);
    expect(
      find.text(
        'A notification when Keyzavia publishes something new, checked about every 12 hours.',
      ),
      findsOneWidget,
    );

    await tester.tap(find.byType(Switch));
    await tester.pumpAndSettle();
    expect(
      find.text('Notifications are turned off for Keyzavia in Android\'s settings.'),
      findsOneWidget,
    );
    expect(tester.widget<Switch>(find.byType(Switch)).value, isFalse);
    await tester.tap(find.text('Settings'));
    expect(harness.news.settingsOpened, 1);

    harness.news.allowed = true;
    await tester.tap(find.byType(Switch));
    await tester.pumpAndSettle();
    expect(tester.widget<Switch>(find.byType(Switch)).value, isTrue);
    expect(harness.news.scheduled?.hours, 12);
    expect(harness.news.scheduled?.plus, isFalse);

    await tester.tap(find.byType(Switch));
    await tester.pumpAndSettle();
    expect(harness.news.scheduled, isNull);
  });
}
