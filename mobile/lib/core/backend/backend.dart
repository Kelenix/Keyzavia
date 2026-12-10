import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:http/http.dart' as http;
import 'package:supabase/supabase.dart';

import '../config/app_config.dart';
import 'patient_client.dart';

/// No server in this build (see [AppConfig.hasServer]).
class ServerUnavailable implements Exception {
  const ServerUnavailable();
}

/// The server could not be reached (no connection, server down).
bool isOffline(Object error) =>
    error is SocketException ||
    error is http.ClientException ||
    error is AuthRetryableFetchException ||
    error is FunctionsFetchException ||
    error is ServerUnavailable;

/// Where the session of this installation is kept: Android's encrypted storage (Keystore), one
/// per server, so that a build pointed at another server (local, hosted) never hands it a
/// session it did not issue, which it would refuse.
class SessionStore {
  const SessionStore(this.server, [this._storage = const FlutterSecureStorage()]);

  final String server;
  final FlutterSecureStorage _storage;

  String get _key => 'auth.session@$server';

  Future<String?> read() => _storage.read(key: _key);
  Future<void> save(String session) => _storage.write(key: _key, value: session);
  Future<void> clear() => _storage.delete(key: _key);
}

/// The app's link to the Keyzavia server (self-hosted Supabase, ADR-003). Only the app talks to
/// the server; the keyboard never does (H15).
class Backend {
  Backend({
    required this.url,
    required String key,
    SessionStore? store,
    http.Client? httpClient,
  }) : client = SupabaseClient(
         url,
         key,
         httpClient: httpClient ?? PatientClient(),
         // E-mail codes only (ADR-052): no link opens the app, so no PKCE verifier to keep.
         authOptions: const AuthClientOptions(authFlowType: AuthFlowType.implicit),
       ),
       _store = store ?? SessionStore(url);

  final String url;
  final SupabaseClient client;
  final SessionStore _store;
  StreamSubscription<AuthState>? _changes;
  late final Future<void> _restored = _restore();
  Future<void>? _signingIn;

  /// A public catalog file (thumbnails, previews).
  Uri catalogFile(String path) => Uri.parse('$url/storage/v1/object/public/catalog/$path');

  /// A path returned by the server, such as a signed download URL.
  Uri resolve(String path) => Uri.parse('$url$path');

  /// The user of this installation: the saved session, or else a new anonymous one, opened with
  /// the catalog (H3, ADR-023). Needs the network only the first time.
  Future<void> ensureSession() => _signingIn ??= _signIn().whenComplete(() => _signingIn = null);

  Future<void> _signIn() async {
    await _restored;
    if (client.auth.currentSession != null) return;
    final response = await client.auth.signInAnonymously();
    // Saved before going on: the rights attached to this identity survive the app being closed
    // at once (the listener below only hears of it a moment later).
    await _store.save(jsonEncode(response.session!.toJson()));
  }

  /// Takes the saved session back without the network: an expired token is refreshed at the next
  /// request. A phone offline at start-up thus keeps its identity and the rights attached to it.
  Future<void> _restore() async {
    final saved = await _store.read();
    if (saved != null) {
      try {
        await client.auth.setInitialSession(saved);
      } on AuthException {
        await _store.clear();
      }
    }
    _changes = client.auth.onAuthStateChange.listen(
      (change) {
        final session = change.session;
        session == null ? _store.clear() : _store.save(jsonEncode(session.toJson()));
      },
      // Failed refreshes (offline) are retried by the client itself.
      onError: (Object _) {},
    );
  }

  Future<void> dispose() async {
    await _changes?.cancel();
    await client.dispose();
  }
}

/// Null in a build without a server.
final backendProvider = Provider<Backend?>((ref) {
  final config = ref.watch(appConfigProvider);
  if (!config.hasServer) return null;
  final backend = Backend(url: config.serverUrl, key: config.serverKey);
  ref.onDispose(backend.dispose);
  return backend;
});
