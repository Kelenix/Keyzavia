import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';

import '../../../l10n/app_localizations.dart';
import '../../../shared/widgets/empty_state.dart';
import '../application/inbox_providers.dart';
import '../data/inbox_api.dart';

/// The news of Keyzavia (ADR-056), opened from Home's bell, and the switch of its notifications.
class InboxScreen extends ConsumerStatefulWidget {
  const InboxScreen({super.key});

  @override
  ConsumerState<InboxScreen> createState() => _InboxScreenState();
}

class _InboxScreenState extends ConsumerState<InboxScreen> {
  @override
  void initState() {
    super.initState();
    unawaited(ref.read(inboxSeenProvider.notifier).markAllSeen().catchError((Object _) {}));
  }

  Future<void> _setAlerts(bool on) async {
    final alerts = ref.read(newsAlertsProvider.notifier);
    if (!on) return alerts.disable();
    final l10n = AppLocalizations.of(context);
    final messenger = ScaffoldMessenger.of(context)..hideCurrentSnackBar();
    if (await alerts.enable()) return;
    messenger.showSnackBar(
      SnackBar(
        content: Text(l10n.inboxAlertsDenied),
        action: SnackBarAction(
          label: l10n.inboxOpenSettings,
          onPressed: ref.read(newsBridgeProvider).openSettings,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final notices = ref.watch(inboxProvider);
    return Scaffold(
      appBar: AppBar(title: Text(l10n.inboxTitle)),
      body: RefreshIndicator(
        onRefresh: () => ref.read(inboxSeenProvider.notifier).refresh().catchError((Object _) {}),
        child: ListView(
          padding: const EdgeInsets.only(bottom: 24),
          children: [
            SwitchListTile(
              secondary: const Icon(Icons.notifications_active_outlined),
              title: Text(l10n.inboxAlerts),
              subtitle: Text(
                l10n.inboxAlertsBody(ref.watch(newsSettingsProvider).checkIntervalHours),
              ),
              value: ref.watch(newsAlertsProvider) != null,
              onChanged: _setAlerts,
            ),
            const Divider(),
            ...switch (notices) {
              AsyncData(:final value) when value.isEmpty => [
                EmptyState(icon: Icons.notifications_none_rounded, title: l10n.inboxEmpty),
              ],
              AsyncData(:final value) => [for (final notice in value) _NoticeTile(notice)],
              AsyncError() => [
                EmptyState(
                  icon: Icons.cloud_off_rounded,
                  title: l10n.offlineDownload,
                  action: OutlinedButton(
                    onPressed: () => ref.invalidate(inboxProvider),
                    child: Text(l10n.retry),
                  ),
                ),
              ],
              _ => [
                const Padding(
                  padding: EdgeInsets.all(32),
                  child: Center(child: CircularProgressIndicator()),
                ),
              ],
            },
          ],
        ),
      ),
    );
  }
}

class _NoticeTile extends StatelessWidget {
  const _NoticeTile(this.notice);

  final Notice notice;

  @override
  Widget build(BuildContext context) {
    final locale = Localizations.localeOf(context);
    final link = notice.link;
    return ListTile(
      leading: const Icon(Icons.campaign_outlined),
      title: Text(notice.title.of(locale.languageCode)),
      subtitle: Text(
        '${notice.body.of(locale.languageCode)}\n'
        '${DateFormat.yMMMd(locale.toLanguageTag()).format(notice.publishedAt.toLocal())}',
      ),
      isThreeLine: true,
      trailing: link == null ? null : const Icon(Icons.chevron_right_rounded),
      onTap: link == null ? null : () => context.go(link),
    );
  }
}
