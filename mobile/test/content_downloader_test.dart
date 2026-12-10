import 'dart:convert';
import 'dart:io';

import 'package:crypto/crypto.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:keyzavia/core/backend/backend.dart';
import 'package:keyzavia/features/catalog/data/catalog_repository.dart';
import 'package:keyzavia/features/catalog/domain/catalog.dart';
import 'package:keyzavia/features/content/data/content_downloader.dart';
import 'package:keyzavia/features/content/domain/downloaded_content.dart';

import 'support/catalog_fixture.dart';

/// The session kept in memory instead of Android's encrypted storage.
class MemorySessionStore extends SessionStore {
  MemorySessionStore() : super(FakeServer.url);

  String? value;

  @override
  Future<String?> read() async => value;

  @override
  Future<void> save(String session) async => value = session;

  @override
  Future<void> clear() async => value = null;
}

/// A server with a theme (a background, a key sound and a font), a sticker pack and a font.
class FakeServer {
  static const url = 'http://server.test';
  final token = _jwt();
  final files = {
    'background.png': List.generate(5000, (i) => i % 251),
    'sounds/soft-click.wav': List.generate(300, (i) => i % 7),
    'fonts/comfortaa.ttf': List.generate(2000, (i) => i % 13),
  };
  final packages = {
    'sticker_pack/keyzavia-moods': {
      'happy.png': List.generate(4000, (i) => i % 17),
      'sad.png': List.generate(6000, (i) => i % 19),
    },
    'font/comfortaa': {'comfortaa.ttf': List.generate(2000, (i) => i % 13)},
  };
  int signUps = 0;
  int packageStatus = 200;
  final ranges = <String>[];

  /// Bytes served instead of the real ones, to simulate a damaged transfer.
  List<int>? damaged;

  /// Answers 200 with the whole file even when part of it is asked for.
  bool ignoresRanges = false;

  /// The phone lost its connection: nothing reaches the server.
  bool offline = false;

  static String _jwt() {
    String part(Object json) => base64Url.encode(utf8.encode(jsonEncode(json))).replaceAll('=', '');
    final expiry = DateTime.now().add(const Duration(hours: 1)).millisecondsSinceEpoch ~/ 1000;
    return '${part({'alg': 'HS256'})}.${part({'sub': 'user-1', 'exp': expiry})}.signature';
  }

  late final client = MockClient((request) async {
    if (offline) throw http.ClientException('Connection failed', request.url);
    final path = request.url.path;
    if (path == '/auth/v1/signup') {
      signUps++;
      return http.Response(
        jsonEncode({
          'access_token': token,
          'token_type': 'bearer',
          'expires_in': 3600,
          'refresh_token': 'refresh-1',
          'user': {
            'id': 'user-1',
            'aud': 'authenticated',
            'role': 'authenticated',
            'app_metadata': <String, Object>{},
            'user_metadata': <String, Object>{},
            'created_at': '2026-12-09T00:00:00Z',
            'is_anonymous': true,
          },
        }),
        200,
        headers: {'content-type': 'application/json'},
      );
    }
    if (path == '/functions/v1/content-download') {
      expect(request.headers['authorization'], 'Bearer $token'); // The user's own session.
      final {'kind': kind, 'slug': slug} = jsonDecode(request.body) as Map<String, Object?>;
      if (packages['$kind/$slug'] case final package?) {
        return http.Response(
          jsonEncode({
            'kind': kind,
            'slug': slug,
            'version': 1,
            'config': null,
            'files': [
              for (final MapEntry(key: name, value: bytes) in package.entries)
                {
                  'name': name,
                  'url': '/storage/v1/object/sign/content/$kind/$name?token=t',
                  'sha256': sha256.convert(bytes).toString(),
                  'size': bytes.length,
                },
            ],
          }),
          200,
          headers: {'content-type': 'application/json'},
        );
      }
      expect((kind, slug), ('theme', 'sakura-breeze'));
      if (packageStatus != 200) {
        return http.Response(
          '{"error": "refused"}',
          packageStatus,
          headers: {'content-type': 'application/json'},
        );
      }
      return http.Response(
        jsonEncode({
          'slug': 'sakura-breeze',
          'version': 1,
          'config': {
            'schemaVersion': 1,
            'background': {'type': 'image', 'image': 'background.png'},
          },
          'files': [
            for (final MapEntry(key: name, value: bytes) in files.entries)
              {
                'name': name,
                'url': '/storage/v1/object/sign/content/$name?token=t',
                'sha256': sha256.convert(bytes).toString(),
                'size': bytes.length,
              },
          ],
        }),
        200,
        headers: {'content-type': 'application/json'},
      );
    }
    if (path.startsWith('/storage/v1/object/sign/content/')) {
      final name = path.substring('/storage/v1/object/sign/content/'.length);
      final [kind, ...rest] = name.split('/');
      final packaged = packages.entries
          .where((package) => package.key.startsWith('$kind/'))
          .map((package) => package.value[rest.join('/')])
          .nonNulls
          .firstOrNull;
      final bytes = damaged ?? packaged ?? files[name]!;
      final range = request.headers['range'];
      if (range == null || ignoresRanges) return http.Response.bytes(bytes, 200);
      ranges.add(range);
      final start = int.parse(range.substring('bytes='.length, range.length - 1));
      return http.Response.bytes(bytes.sublist(start), 206);
    }
    if (path.startsWith('/storage/v1/object/public/catalog/')) {
      return http.Response.bytes([1, 2, 3], 200);
    }
    return http.Response('not found', 404);
  });
}

void main() {
  late Directory folder;
  late FakeServer server;
  late MemorySessionStore store;
  late Backend backend;
  late ContentDownloader downloader;
  var freeSpace = 1 << 30;
  final theme = testCatalog().theme('sakura-breeze')!;

  Backend connect() => Backend(
    url: FakeServer.url,
    key: 'public-key',
    store: store,
    httpClient: server.client,
  );

  setUp(() async {
    folder = await Directory.systemTemp.createTemp('downloads');
    server = FakeServer();
    store = MemorySessionStore();
    backend = connect();
    freeSpace = 1 << 30;
    downloader = ContentDownloader(
      backend: backend,
      filesDirectory: folder.path,
      images: CatalogImages(
        backend: backend,
        directory: Directory('${folder.path}/cache'),
        client: server.client,
      ),
      freeSpace: () async => freeSpace,
      client: server.client,
    );
  });

  tearDown(() async {
    await backend.dispose();
    await folder.delete(recursive: true);
  });

  Future<DownloadedContent> download([List<double>? progress]) =>
      downloader.download(theme, onProgress: (value) => progress?.add(value));

  test('downloads a theme whole, checked, with an anonymous session kept encrypted', () async {
    final progress = <double>[];
    final downloaded = await download(progress);

    expect(server.signUps, 1);
    expect(store.value, contains(server.token));
    expect(progress.last, 1);
    expect(downloaded.files, [
      'theme.json',
      'background.png',
      'sounds/soft-click.wav',
      'fonts/comfortaa.ttf',
    ]);
    final dir = downloaded.directory.path;
    expect(File('$dir/fonts/comfortaa.ttf').readAsBytesSync(), server.files['fonts/comfortaa.ttf']);
    expect(jsonDecode(File('$dir/theme.json').readAsStringSync())['schemaVersion'], 1);
    expect(File('$dir/thumbnail.png').existsSync(), isTrue);
    expect(downloaded.sizeBytes, 7300);
    expect(Directory('${folder.path}/themes/.staging').listSync(), isEmpty);

    final installed = await downloader.installed(ContentKind.theme);
    expect(installed.single.slug, 'sakura-breeze');
    expect(installed.single.kind, ContentKind.theme);
    expect(installed.single.name.of('fr'), 'Brise de sakura');

    await downloader.delete(installed.single);
    expect(await downloader.installed(ContentKind.theme), isEmpty);
  });

  test('a sticker pack goes straight to the keyboard folder, a font to the app\'s own', () async {
    final catalog = testCatalog();
    final pack = await downloader.download(catalog.stickerPacks.first, onProgress: (_) {});
    expect(pack.directory.path, '${folder.path}/keyboard/stickers/keyzavia-moods');
    expect(pack.files, ['happy.png', 'sad.png']); // No theme.json: packs have no configuration.
    expect(File('${pack.directory.path}/sad.png').lengthSync(), 6000);
    expect(File('${pack.directory.path}/thumbnail.png').existsSync(), isTrue); // The cover.
    expect(Directory('${folder.path}/keyboard/stickers/.staging').listSync(), isEmpty);

    final font = await downloader.download(
      catalog.fonts.firstWhere((font) => font.slug == 'comfortaa'),
      onProgress: (_) {},
    );
    expect(font.files.single, 'comfortaa.ttf');
    expect(font.directory.path, '${folder.path}/content/fonts/comfortaa');

    expect((await downloader.installed(ContentKind.stickerPack)).single.slug, 'keyzavia-moods');
    expect(await downloader.installed(ContentKind.theme), isEmpty);
    expect((await downloader.installed(ContentKind.font)).single.kind, ContentKind.font);
  });

  test('a copy saved before content kinds existed is read as a theme', () async {
    await download();
    final manifest = File('${folder.path}/themes/sakura-breeze/${DownloadedContent.manifest}');
    final json = jsonDecode(manifest.readAsStringSync()) as Map<String, Object?>;
    manifest.writeAsStringSync(jsonEncode(json..remove('kind')));
    expect((await downloader.installed(ContentKind.theme)).single.kind, ContentKind.theme);
  });

  test('the next start reuses the saved session without signing up again', () async {
    await backend.ensureSession();
    final again = connect();
    addTearDown(again.dispose);
    await again.ensureSession();
    expect(server.signUps, 1);
    expect(again.client.auth.currentUser?.id, 'user-1');
  });

  test('an interrupted download resumes where it stopped', () async {
    final part = File('${folder.path}/themes/.staging/sakura-breeze-v1/background.png.part');
    part.createSync(recursive: true);
    part.writeAsBytesSync(server.files['background.png']!.sublist(0, 1200));

    final downloaded = await download();
    expect(server.ranges, ['bytes=1200-']);
    expect(
      File('${downloaded.directory.path}/background.png').readAsBytesSync(),
      server.files['background.png'],
    );
  });

  test('starts over when the server sends the whole file again', () async {
    server.ignoresRanges = true;
    final part = File('${folder.path}/themes/.staging/sakura-breeze-v1/background.png.part');
    part.createSync(recursive: true);
    part.writeAsBytesSync(server.files['background.png']!.sublist(0, 1200));

    final downloaded = await download();
    expect(
      File('${downloaded.directory.path}/background.png').readAsBytesSync(),
      server.files['background.png'],
    );
  });

  test('a damaged file is refused, deleted and downloaded again next time', () async {
    server.damaged = List.filled(5000, 0);
    await expectLater(download(), throwsA(isA<CorruptedFile>()));
    expect(await downloader.installed(ContentKind.theme), isEmpty);
    expect(
      File('${folder.path}/themes/.staging/sakura-breeze-v1/background.png.part').existsSync(),
      isFalse,
    );

    server.damaged = null;
    expect((await download()).slug, 'sakura-breeze');
  });

  test('premium without a right, withdrawn theme, full phone', () async {
    server.packageStatus = 403;
    await expectLater(download(), throwsA(isA<EntitlementRequired>()));
    server.packageStatus = 404;
    await expectLater(download(), throwsA(isA<ContentUnavailable>()));

    server.packageStatus = 200;
    freeSpace = 1000;
    await expectLater(download(), throwsA(isA<NotEnoughSpace>()));
    expect(Directory('${folder.path}/themes').existsSync(), isFalse); // Nothing fetched.
  });

  test('offline, the failure is told apart from other errors', () async {
    await backend.ensureSession();
    server.offline = true;
    await expectLater(download(), throwsA(predicate<Object>(isOffline)));
  });

  test('without a server in the build, nothing is attempted', () async {
    final offline = ContentDownloader(
      backend: null,
      filesDirectory: folder.path,
      images: CatalogImages(backend: null, directory: folder),
      freeSpace: () async => freeSpace,
    );
    await expectLater(
      offline.download(theme, onProgress: (_) {}),
      throwsA(isA<ServerUnavailable>()),
    );
    expect(isOffline(const ServerUnavailable()), isTrue);
  });
}
