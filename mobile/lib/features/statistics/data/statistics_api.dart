import '../../../core/backend/backend.dart';

/// The server's statistics functions (ADR-053): the activity counters of an installation, and
/// the consented events, checked again by the server (session, consent, age, quotas).
class StatisticsApi {
  const StatisticsApi(this.backend);

  final Backend? backend;

  Future<Backend> _server() async {
    final server = backend ?? (throw const ServerUnavailable());
    await server.ensureSession();
    return server;
  }

  /// First and last day seen, versions, language, keyboard turned on: no content, no event.
  Future<void> recordActivity({
    required String installation,
    required String appVersion,
    required String osVersion,
    required String language,
    required bool keyboardEnabled,
  }) async {
    await (await _server()).client.rpc<void>(
      'record_activity',
      params: {
        'p_installation': installation,
        'p_app_version': appVersion,
        'p_os_version': osVersion,
        'p_locale': language,
        'p_keyboard_enabled': keyboardEnabled,
      },
    );
  }

  /// Events of the whitelist, each `{name, properties, occurredAt}`, at most 50 at a time.
  Future<void> recordEvents(
    String installation,
    String appVersion,
    List<Map<String, Object?>> events,
  ) async {
    await (await _server()).client.rpc<int>(
      'record_events',
      params: {'p_installation': installation, 'p_app_version': appVersion, 'p_events': events},
    );
  }
}
