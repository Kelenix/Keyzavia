import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:keyzavia/core/backend/backend.dart';
import 'package:keyzavia/features/account/data/account_api.dart';

/// The session kept in memory instead of Android's encrypted storage.
class MemorySessionStore extends SessionStore {
  MemorySessionStore() : super(serverUrl);

  static const serverUrl = 'http://server.test';
  String? value;

  @override
  Future<String?> read() async => value;

  @override
  Future<void> save(String session) async => value = session;

  @override
  Future<void> clear() async => value = null;
}

http.Response json(int status, Object body) =>
    http.Response(jsonEncode(body), status, headers: {'content-type': 'application/json'});

/// A new anonymous user, as the auth server opens one; with [email], the session of an account.
http.Response signUp({String? email}) {
  String part(Object value) => base64Url.encode(utf8.encode(jsonEncode(value))).replaceAll('=', '');
  final expiry = DateTime.now().add(const Duration(hours: 1)).millisecondsSinceEpoch ~/ 1000;
  return json(200, {
    'access_token': '${part({'alg': 'HS256'})}.${part({'sub': 'user-1', 'exp': expiry})}.signature',
    'token_type': 'bearer',
    'expires_in': 3600,
    'refresh_token': 'refresh-1',
    'user': {
      'id': 'user-1',
      'aud': 'authenticated',
      'app_metadata': <String, Object>{},
      'user_metadata': <String, Object>{},
      'created_at': '2026-12-09T00:00:00Z',
      'is_anonymous': email == null,
      'email': ?email,
    },
  });
}

/// The e-mail code requests as the real Supabase client sends them (the screens use a fake API):
/// what reaches the auth server, and how its answers are read.
void main() {
  late List<http.Request> sent;
  late Map<String, http.Response> answers;

  /// Answers before [answers] when it gives one: for a path asked twice.
  http.Response? Function(http.Request request)? reply;

  AccountApi connect() {
    final client = MockClient((request) async {
      if (request.url.path == '/auth/v1/signup') return signUp();
      sent.add(request);
      if (reply?.call(request) case final answer?) return answer;
      return answers[request.url.path] ?? json(200, <String, Object>{});
    });
    return AccountApi(
      Backend(
        url: MemorySessionStore.serverUrl,
        key: 'public-key',
        store: MemorySessionStore(),
        httpClient: client,
      ),
    );
  }

  http.Response error(int status, String code) =>
      json(status, {'code': status, 'error_code': code, 'msg': code});

  setUp(() {
    sent = [];
    answers = {};
    reply = null;
  });

  test('a new address is added to the anonymous user, with no PKCE verifier needed', () async {
    answers['/auth/v1/user'] = json(200, {
      'id': 'user-1',
      'aud': 'authenticated',
      'app_metadata': <String, Object>{},
      'user_metadata': {'locale': 'fr'},
      'created_at': '2026-12-09T00:00:00Z',
      'new_email': 'new@keyzavia.test',
    });

    expect(await connect().requestCode('new@keyzavia.test', 'fr'), CodePurpose.link);
    final [request] = sent;
    expect([request.method, request.url.path], ['PUT', '/auth/v1/user']);
    final body = jsonDecode(request.body) as Map<String, Object?>;
    expect(body['email'], 'new@keyzavia.test');
    expect(body['data'], {'locale': 'fr'});
    expect(body['code_challenge'], isNull);
  });

  test('an address that has an account gets a sign-in code instead', () async {
    answers['/auth/v1/user'] = error(422, 'email_exists');

    expect(await connect().requestCode('known@keyzavia.test', 'it'), CodePurpose.signIn);
    final [_, otp] = sent;
    expect(otp.url.path, '/auth/v1/otp');
    final body = jsonDecode(otp.body) as Map<String, Object?>;
    expect(
      [body['email'], body['create_user'], body['code_challenge']],
      ['known@keyzavia.test', false, null],
    );
  });

  test('server refusals become messages the screen can show', () async {
    final api = connect();
    answers['/auth/v1/user'] = error(429, 'over_email_send_rate_limit');
    await expectLater(
      api.requestCode('soon@keyzavia.test', 'en'),
      throwsA(isA<AccountException>().having((e) => e.failure, 'failure', AccountFailure.tooSoon)),
    );
    answers['/auth/v1/verify'] = error(403, 'otp_expired');
    answers['/functions/v1/review-access'] = json(403, {'error': 'wrong_code'});
    await expectLater(
      api.verify('soon@keyzavia.test', '000000', CodePurpose.link),
      throwsA(
        isA<AccountException>().having((e) => e.failure, 'failure', AccountFailure.wrongCode),
      ),
    );
  });

  test('the store reviewers\' fixed code signs in without the e-mail (ADR-062)', () async {
    final api = connect();
    reply = (request) => switch (request.url.path) {
      '/auth/v1/verify' when request.body.contains('token_hash') => signUp(
        email: 'review@keyzavia.test',
      ),
      '/auth/v1/verify' => error(403, 'otp_expired'),
      '/functions/v1/review-access' => json(200, {'tokenHash': 'hash-1'}),
      _ => null,
    };

    expect(
      await api.verify('review@keyzavia.test', '123456789012', CodePurpose.link),
      CodePurpose.signIn,
    );
    final asked = sent.firstWhere((request) => request.url.path.endsWith('review-access'));
    expect(jsonDecode(asked.body), {'email': 'review@keyzavia.test', 'code': '123456789012'});
    expect(api.email, 'review@keyzavia.test');
  });

  test('any other wrong code stays a wrong code', () async {
    answers['/auth/v1/verify'] = error(403, 'otp_expired');
    answers['/functions/v1/review-access'] = json(403, {'error': 'wrong_code'});

    await expectLater(
      connect().verify('someone@keyzavia.test', '000000', CodePurpose.signIn),
      throwsA(
        isA<AccountException>().having((e) => e.failure, 'failure', AccountFailure.wrongCode),
      ),
    );
  });
}
