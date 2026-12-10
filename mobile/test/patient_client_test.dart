import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:keyzavia/core/backend/backend.dart';
import 'package:keyzavia/core/backend/patient_client.dart';

void main() {
  final url = Uri.parse('http://server.test/rest/v1/themes');
  const patience = Duration(milliseconds: 50);

  test('a server that never answers counts as offline once the wait is over', () async {
    final silent = MockClient((request) => Completer<http.Response>().future);
    final client = PatientClient(inner: silent, patience: patience);

    final error = await client.get(url).then<Object?>((_) => null, onError: (Object e) => e);
    expect(error, isA<http.ClientException>());
    expect(isOffline(error!), isTrue);
  });

  test('an answer that stops midway fails, after the part that arrived', () async {
    final body = StreamController<List<int>>()..add([1, 2, 3]); // Never closed.
    final stalled = MockClient.streaming(
      (request, _) async => http.StreamedResponse(body.stream, 206, contentLength: 6),
    );
    final response = await PatientClient(inner: stalled, patience: patience).send(
      http.Request('GET', url),
    );

    final received = <int>[];
    final error = await response.stream
        .forEach(received.addAll)
        .then<Object?>((_) => null, onError: (Object e) => e);
    expect(received, [1, 2, 3]); // Kept by the downloader, which resumes from there.
    expect(isOffline(error!), isTrue);
    await body.close();
  });

  test('a prompt answer passes through unchanged', () async {
    final prompt = MockClient(
      (request) async => http.Response('[]', 200, headers: {'content-type': 'application/json'}),
    );
    final response = await PatientClient(inner: prompt, patience: patience).get(url);

    expect(response.statusCode, 200);
    expect(response.body, '[]');
    expect(response.headers['content-type'], 'application/json');
  });
}
