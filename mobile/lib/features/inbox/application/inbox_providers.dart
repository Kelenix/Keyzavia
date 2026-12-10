import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/backend/backend.dart';
import '../../../core/config/app_config.dart';
import '../../../core/storage/preferences.dart';
import '../../billing/application/billing_providers.dart';
import '../../catalog/application/catalog_providers.dart';
import '../data/inbox_api.dart';

final inboxApiProvider = Provider<InboxApi>((ref) => InboxApi(ref.watch(backendProvider)));

final newsBridgeProvider = Provider<NewsBridge>((ref) => const NewsBridge());

final _plusProvider = Provider<bool>(
  (ref) => ref.watch(rightsProvider.select((rights) => rights.hasPlus(DateTime.now()))),
);

/// The news for the user's audience, newest first (ADR-056).
final inboxProvider = FutureProvider<List<Notice>>(
  (ref) => ref.read(inboxApiProvider).notices(plus: ref.watch(_plusProvider)),
);

final newsSettingsProvider = Provider<NewsSettings>(
  (ref) =>
      NewsSettings.fromJson(ref.watch(catalogProvider).value?.catalog.settings['notifications']),
);

/// The newest news the user has seen: anything published after it is new.
class InboxSeenNotifier extends Notifier<DateTime?> {
  static const _key = 'inbox.seenAt';

  @override
  DateTime? build() => DateTime.tryParse(ref.watch(preferencesProvider).getString(_key) ?? '');

  /// The inbox is open: everything in it is seen.
  Future<void> markAllSeen() async {
    final latest = (await ref.read(inboxProvider.future)).firstOrNull?.publishedAt;
    if (latest == null || (state != null && !latest.isAfter(state!))) return;
    state = latest;
    await ref.read(preferencesProvider).setString(_key, latest.toUtc().toIso8601String());
  }

  Future<void> refresh() {
    ref.invalidate(inboxProvider);
    return markAllSeen();
  }
}

final inboxSeenProvider = NotifierProvider<InboxSeenNotifier, DateTime?>(InboxSeenNotifier.new);

/// The dot on Home's bell.
final inboxUnreadProvider = Provider<bool>((ref) {
  final latest = ref.watch(inboxProvider).value?.firstOrNull?.publishedAt;
  final seen = ref.watch(inboxSeenProvider);
  return latest != null && (seen == null || latest.isAfter(seen));
});

/// « Tell me about news »: off until the user turns it on (ADR-056). Keeps the time it was
/// turned on, so that older news is never notified.
class NewsAlertsNotifier extends Notifier<DateTime?> {
  static const _key = 'inbox.alertsSince';

  @override
  DateTime? build() => DateTime.tryParse(ref.watch(preferencesProvider).getString(_key) ?? '');

  /// Turned on once Android allows notifications; false when it does not.
  Future<bool> enable() async {
    if (!await ref.read(newsBridgeProvider).allow()) return false;
    final now = DateTime.now().toUtc();
    await ref.read(preferencesProvider).setString(_key, now.toIso8601String());
    state = now;
    return true;
  }

  Future<void> disable() async {
    await ref.read(preferencesProvider).remove(_key);
    state = null;
  }
}

final newsAlertsProvider = NotifierProvider<NewsAlertsNotifier, DateTime?>(
  NewsAlertsNotifier.new,
);

/// The background check follows the switch, the back-office setting, the audience and what the
/// user has seen. Kept alive by the app's shell.
final newsScheduleProvider = Provider<void>((ref) {
  final since = ref.watch(newsAlertsProvider);
  final settings = ref.watch(newsSettingsProvider);
  final config = ref.watch(appConfigProvider);
  final bridge = ref.read(newsBridgeProvider);
  if (since == null || !settings.newContent || !config.hasServer) {
    unawaited(bridge.cancel());
    return;
  }
  final seen = ref.watch(inboxSeenProvider);
  unawaited(
    bridge.schedule(
      server: config.serverUrl,
      key: config.serverKey,
      hours: settings.checkIntervalHours,
      plus: ref.watch(_plusProvider),
      since: seen != null && seen.isAfter(since) ? seen : since,
    ),
  );
});
