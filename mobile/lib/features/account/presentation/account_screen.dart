import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/backend/backend.dart';
import '../../../l10n/app_localizations.dart';
import '../application/account_providers.dart';
import '../data/account_api.dart';

/// Profile › Account (ADR-052, ADR-054): the optional account by e-mail code, signing out, and
/// deleting the account, or this phone's data without one.
class AccountScreen extends ConsumerWidget {
  const AccountScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final email = ref.watch(accountProvider);
    final account = ref.read(accountProvider.notifier);
    return Scaffold(
      appBar: AppBar(title: Text(l10n.accountTitle)),
      body: ListView(
        padding: EdgeInsets.only(bottom: 32 + MediaQuery.paddingOf(context).bottom),
        children: [
          if (email == null)
            const _SignIn()
          else ...[
            ListTile(
              leading: const Icon(Icons.verified_user_outlined),
              title: Text(l10n.accountSignedIn(email)),
              subtitle: Text(l10n.accountSignedInBody),
            ),
            ListTile(
              leading: const Icon(Icons.logout_rounded),
              title: Text(l10n.accountSignOut),
              onTap: () => _confirmThen(
                context,
                title: l10n.accountSignOut,
                body: l10n.accountSignOutBody,
                action: l10n.accountSignOut,
                run: account.signOut,
                done: l10n.accountSignedOut,
              ),
            ),
          ],
          const Divider(),
          ListTile(
            leading: Icon(
              Icons.delete_forever_outlined,
              color: Theme.of(context).colorScheme.error,
            ),
            title: Text(email == null ? l10n.accountDeleteData : l10n.accountDelete),
            subtitle: Text(l10n.accountDeleteSubtitle),
            onTap: () => _confirmThen(
              context,
              title: l10n.accountDeleteTitle,
              body: l10n.accountDeleteBody,
              action: l10n.accountDeleteAction,
              destructive: true,
              run: account.delete,
              done: l10n.accountDeleted,
            ),
          ),
        ],
      ),
    );
  }
}

/// Asks first, then runs [run] and says how it went.
Future<void> _confirmThen(
  BuildContext context, {
  required String title,
  required String body,
  required String action,
  required Future<void> Function() run,
  required String done,
  bool destructive = false,
}) async {
  final l10n = AppLocalizations.of(context);
  final messenger = ScaffoldMessenger.of(context);
  final colors = Theme.of(context).colorScheme;
  final confirmed = await showDialog<bool>(
    context: context,
    builder: (context) => AlertDialog(
      title: Text(title),
      content: Text(body),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context, false),
          child: Text(l10n.actionCancel),
        ),
        FilledButton(
          style: destructive
              ? FilledButton.styleFrom(
                  backgroundColor: colors.error,
                  foregroundColor: colors.onError,
                )
              : null,
          onPressed: () => Navigator.pop(context, true),
          child: Text(action),
        ),
      ],
    ),
  );
  if (confirmed != true) return;
  try {
    await run();
    messenger
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(done)));
  } on Object catch (error) {
    messenger
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(accountError(l10n, error))));
  }
}

/// What the user is told when an account step fails.
String accountError(AppLocalizations l10n, Object error) => switch (error) {
  AccountException(failure: AccountFailure.invalidEmail) => l10n.accountInvalidEmail,
  AccountException(failure: AccountFailure.tooSoon) => l10n.accountTooSoon,
  AccountException(failure: AccountFailure.wrongCode) => l10n.accountWrongCode,
  _ when isOffline(error) => l10n.offlineDownload,
  _ => l10n.errorGeneric,
};

/// E-mail, then the code received (ADR-052).
class _SignIn extends ConsumerStatefulWidget {
  const _SignIn();

  @override
  ConsumerState<_SignIn> createState() => _SignInState();
}

class _SignInState extends ConsumerState<_SignIn> {
  final _email = TextEditingController();
  final _code = TextEditingController();

  /// Set once a code is sent to [_sentTo].
  CodePurpose? _purpose;
  String _sentTo = '';
  bool _busy = false;

  @override
  void dispose() {
    _email.dispose();
    _code.dispose();
    super.dispose();
  }

  Future<void> _attempt(Future<void> Function() step) async {
    final l10n = AppLocalizations.of(context);
    final messenger = ScaffoldMessenger.of(context);
    setState(() => _busy = true);
    try {
      await step();
    } on Object catch (error) {
      messenger
        ..hideCurrentSnackBar()
        ..showSnackBar(SnackBar(content: Text(accountError(l10n, error))));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _send() => _attempt(() async {
    final address = _email.text.trim();
    final language = Localizations.localeOf(context).languageCode;
    final purpose = await ref.read(accountProvider.notifier).requestCode(address, language);
    setState(() {
      _purpose = purpose;
      _sentTo = address;
      _code.clear();
    });
  });

  Future<void> _verify() => _attempt(() async {
    final messenger = ScaffoldMessenger.of(context);
    final ready = AppLocalizations.of(context).accountReady;
    await ref.read(accountProvider.notifier).verify(_sentTo, _code.text, _purpose!);
    messenger
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(ready)));
  });

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final purpose = _purpose;
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 8),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: 12,
        children: [
          Text(l10n.accountIntro),
          if (purpose == null) ...[
            TextField(
              controller: _email,
              enabled: !_busy,
              keyboardType: TextInputType.emailAddress,
              autofillHints: const [AutofillHints.email],
              autocorrect: false,
              decoration: InputDecoration(labelText: l10n.accountEmail),
              onSubmitted: (_) => _send(),
            ),
            FilledButton(onPressed: _busy ? null : _send, child: Text(l10n.accountSendCode)),
          ] else ...[
            Text(l10n.accountCodeSent(_sentTo)),
            if (purpose == CodePurpose.signIn) Text(l10n.accountExisting),
            TextField(
              controller: _code,
              enabled: !_busy,
              keyboardType: TextInputType.number,
              autofillHints: const [AutofillHints.oneTimeCode],
              decoration: InputDecoration(labelText: l10n.accountCode),
              onSubmitted: (_) => _verify(),
            ),
            FilledButton(onPressed: _busy ? null : _verify, child: Text(l10n.accountConfirm)),
            Wrap(
              alignment: WrapAlignment.spaceBetween,
              children: [
                TextButton(onPressed: _busy ? null : _send, child: Text(l10n.accountResend)),
                TextButton(
                  onPressed: _busy ? null : () => setState(() => _purpose = null),
                  child: Text(l10n.accountOtherEmail),
                ),
              ],
            ),
          ],
        ],
      ),
    );
  }
}
