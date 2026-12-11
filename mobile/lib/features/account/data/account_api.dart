import 'package:supabase/supabase.dart';

import '../../../core/backend/backend.dart';

/// Why a code was sent (ADR-052): to add the e-mail to this phone's anonymous user, or to sign in
/// to the account that already has it.
enum CodePurpose { link, signIn }

enum AccountFailure { invalidEmail, tooSoon, wrongCode }

class AccountException implements Exception {
  const AccountException(this.failure);

  final AccountFailure failure;
}

/// The optional account (ADR-052, ADR-054) and what follows it from phone to phone (ADR-055):
/// favorite themes, keyboard settings, age group and statistics consent.
class AccountApi {
  const AccountApi(this.backend);

  final Backend? backend;

  Future<SupabaseClient> _client() async {
    final server = backend ?? (throw const ServerUnavailable());
    await server.ensureSession();
    return server.client;
  }

  /// The account's e-mail; null for an anonymous user.
  String? get email {
    final user = backend?.client.auth.currentUser;
    return user == null || user.isAnonymous ? null : user.email;
  }

  /// Each change of user: session restored, sign-in, sign-out.
  Stream<void> get changes =>
      backend?.client.auth.onAuthStateChange.map((_) {}) ?? const Stream.empty();

  Future<String> userId() async => (await _client()).auth.currentUser!.id;

  /// Sends a 6-digit code to [address], written in [language]. The address is added to the
  /// anonymous user; when an account already has it, the code signs in to that account.
  Future<CodePurpose> requestCode(String address, String language) async {
    final auth = (await _client()).auth;
    try {
      await auth.updateUser(UserAttributes(email: address, data: {'locale': language}));
      return CodePurpose.link;
    } on AuthException catch (error) {
      if (error.code != 'email_exists') throw _failure(error);
    }
    try {
      await auth.signInWithOtp(email: address, shouldCreateUser: false);
      return CodePurpose.signIn;
    } on AuthException catch (error) {
      throw _failure(error);
    }
  }

  /// Checks the code and says what it did: [purpose], or a sign-in when the code was the one of
  /// the store reviewers' account.
  Future<CodePurpose> verify(String address, String code, CodePurpose purpose) async {
    final client = await _client();
    try {
      await client.auth.verifyOTP(
        email: address,
        token: code,
        type: purpose == CodePurpose.link ? OtpType.emailChange : OtpType.email,
      );
      return purpose;
    } on AuthException catch (error) {
      final failure = _failure(error);
      if (failure case AccountException(failure: AccountFailure.wrongCode)) {
        if (await _reviewSignIn(client, address, code)) return CodePurpose.signIn;
      }
      throw failure;
    }
  }

  /// Store reviewers cannot read the e-mail: their account has a fixed code, known to the server
  /// alone, which answers it with a one-time sign-in (ADR-062). False for any other code.
  Future<bool> _reviewSignIn(SupabaseClient client, String address, String code) async {
    final FunctionResponse answer;
    try {
      answer = await client.functions.invoke(
        'review-access',
        body: {'email': address, 'code': code},
      );
    } on FunctionException {
      return false;
    }
    await client.auth.verifyOTP(
      tokenHash: (answer.data as Map<String, Object?>)['tokenHash']! as String,
      type: OtpType.magiclink,
    );
    return true;
  }

  /// Leaves the session; the next request opens a new anonymous user. Offline, the session is
  /// gone from the phone all the same.
  Future<void> signOut() async {
    final auth = (backend ?? (throw const ServerUnavailable())).client.auth;
    try {
      await auth.signOut();
    } on Object catch (error) {
      if (!isOffline(error)) rethrow;
    }
  }

  /// Erases the user and their data on the server (ADR-054), then leaves the session.
  Future<void> delete() async {
    await (await _client()).functions.invoke('account-delete');
    await signOut();
  }

  /// The service's answers the user can act on; anything else (offline...) goes up as it is.
  static Object _failure(AuthException error) => switch (error.code) {
    'email_address_invalid' || 'validation_failed' => const AccountException(
      AccountFailure.invalidEmail,
    ),
    'over_email_send_rate_limit' || 'over_request_rate_limit' => const AccountException(
      AccountFailure.tooSoon,
    ),
    'otp_expired' => const AccountException(AccountFailure.wrongCode),
    _ => error,
  };

  Future<Set<String>> favorites() async {
    final rows = await (await _client())
        .from('favorites')
        .select('theme_id')
        .not('theme_id', 'is', null);
    return {for (final row in rows) row['theme_id']! as String};
  }

  /// Makes [themeIds] the user's favorite themes on the server.
  Future<void> saveFavorites(Set<String> themeIds) async {
    final client = await _client();
    final saved = await favorites();
    final removed = saved.difference(themeIds);
    final added = themeIds.difference(saved);
    if (removed.isNotEmpty) {
      await client.from('favorites').delete().inFilter('theme_id', removed.toList());
    }
    if (added.isNotEmpty) {
      await client.from('favorites').insert([
        for (final id in added) {'theme_id': id},
      ]);
    }
  }

  /// The keyboard settings saved with the user; null if none.
  Future<Map<String, Object?>?> settings() async {
    final row = await (await _client()).from('user_preferences').select('settings').maybeSingle();
    final settings = row?['settings'] as Map<String, Object?>?;
    return settings == null || settings.isEmpty ? null : settings;
  }

  /// The document the app writes for the keyboard (checked field by field by the server).
  Future<void> saveSettings(Map<String, Object?> settings) async {
    await (await _client()).from('user_preferences').upsert({'settings': settings});
  }

  /// The age group, and the statistics consent as a new row: the proof of the user's choice
  /// under the privacy policy of [policy] (a date).
  Future<void> savePrivacy({
    required bool adult,
    required bool statistics,
    required String policy,
  }) async {
    final client = await _client();
    await client
        .from('profiles')
        .update({'age_range': adult ? 'adult' : 'under_18'})
        .eq('id', client.auth.currentUser!.id);
    await client.from('consents').insert({
      'purpose': 'analytics',
      'granted': statistics,
      'policy_version': policy,
    });
  }
}
