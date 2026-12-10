import 'package:http/http.dart' as http;

/// Gives up on a server that stops answering (INTAKE §25, server unavailable): on a weak mobile
/// network or with an overloaded server, a request could otherwise wait for ever. The failure is
/// an [http.ClientException], which the app treats as being offline (`isOffline`); a download cut
/// this way resumes at the next attempt.
class PatientClient extends http.BaseClient {
  PatientClient({http.Client? inner, this.patience = const Duration(seconds: 30)})
    : _inner = inner ?? http.Client();

  final http.Client _inner;

  /// Longest wait for the answer to start, then between two pieces of it.
  final Duration patience;

  @override
  Future<http.StreamedResponse> send(http.BaseRequest request) async {
    final response = await _inner
        .send(request)
        .timeout(
          patience,
          onTimeout: () => throw http.ClientException('No answer within $patience', request.url),
        );
    final body = response.stream.timeout(
      patience,
      onTimeout: (sink) => sink
        ..addError(http.ClientException('The answer stopped for $patience', request.url))
        ..close(),
    );
    return http.StreamedResponse(
      body,
      response.statusCode,
      contentLength: response.contentLength,
      request: response.request,
      headers: response.headers,
      isRedirect: response.isRedirect,
      persistentConnection: response.persistentConnection,
      reasonPhrase: response.reasonPhrase,
    );
  }

  @override
  void close() => _inner.close();
}
