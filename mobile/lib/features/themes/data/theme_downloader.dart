import 'dart:convert';
import 'dart:io';

import 'package:crypto/crypto.dart';
import 'package:http/http.dart' as http;
import 'package:supabase/supabase.dart';

import '../../../core/backend/backend.dart';
import '../../../core/storage/files.dart';
import '../../catalog/data/catalog_repository.dart';
import '../../catalog/domain/catalog.dart';
import '../domain/downloaded_theme.dart';

/// Downloads catalog themes into `<files>/themes/<slug>` (INTAKE §8.2, §18).
///
/// The server checks the right to the theme and returns short-lived links with the SHA-256
/// fingerprint of each file (function `theme-download`, ADR-027). Files are fetched into a
/// staging folder: an interrupted download resumes where it stopped, every file is checked, and
/// the theme appears only once complete.
class ThemeDownloader {
  ThemeDownloader({
    required this.backend,
    required this.root,
    required this.images,
    required this.freeSpace,
    http.Client? client,
  }) : _http = client ?? http.Client();

  final Backend? backend;
  final Directory root;
  final CatalogImages images;
  final Future<int> Function() freeSpace;
  final http.Client _http;

  /// Kept free beyond the theme itself, so that the phone never runs out because of us.
  static const _margin = 20 * 1024 * 1024;

  static const _stagingName = '.staging';

  Directory get _staging => Directory('${root.path}/$_stagingName');

  /// Compared by name: listed paths may use another separator than the ones built here.
  static String _name(FileSystemEntity entity) =>
      entity.uri.pathSegments.lastWhere((segment) => segment.isNotEmpty);

  /// The themes completely downloaded, most recent first.
  Future<List<DownloadedTheme>> installed() async {
    if (!await root.exists()) return [];
    final themes = <(DateTime, DownloadedTheme)>[];
    await for (final folder in root.list()) {
      if (folder is! Directory || _name(folder) == _stagingName) continue;
      final manifest = File('${folder.path}/${DownloadedTheme.manifest}');
      try {
        final json = jsonDecode(await manifest.readAsString()) as Map<String, Object?>;
        themes.add((await manifest.lastModified(), DownloadedTheme.fromJson(json, folder)));
      } on FileSystemException {
        continue; // Not finished: left out until downloaded again.
      } on FormatException {
        continue;
      }
    }
    themes.sort((a, b) => b.$1.compareTo(a.$1));
    return [for (final (_, theme) in themes) theme];
  }

  Future<DownloadedTheme> download(
    CatalogTheme theme, {
    required void Function(double progress) onProgress,
  }) async {
    final server = backend ?? (throw const ServerUnavailable());
    await server.ensureSession();
    final Map<String, Object?> package;
    try {
      final response = await server.client.functions.invoke(
        'theme-download',
        body: {'slug': theme.slug},
      );
      package = response.data as Map<String, Object?>;
    } on FunctionException catch (error) {
      throw switch (error.status) {
        403 => const EntitlementRequired(),
        404 => const ThemeUnavailable(),
        _ => error,
      };
    }
    final files = (package['files']! as List).cast<Map<String, Object?>>();
    final total = files.fold(0, (sum, file) => sum + (file['size']! as int));
    // The staged copy, then the keyboard's copy when it is applied.
    final needed = 2 * total + _margin;
    if (await freeSpace() < needed) throw NotEnoughSpace(needed);

    final version = package['version']! as int;
    final staging = Directory('${_staging.path}/${theme.slug}-v$version');
    await _dropOtherVersions(theme.slug, staging);
    var done = 0;
    for (final file in files) {
      final size = file['size']! as int;
      await _fetch(
        server.resolve(file['url']! as String),
        File('${staging.path}/${file['name']}'),
        size: size,
        sha256: file['sha256']! as String,
        onBytes: (received) => onProgress(total == 0 ? 1 : (done + received) / total),
      );
      done += size;
    }
    await writeAtomically(
      File('${staging.path}/theme.json'),
      utf8.encode(jsonEncode(package['config'])),
    );
    if (theme.thumbnail case final path?) {
      try {
        await (await images.file(path)).copy('${staging.path}/thumbnail.png');
      } on Exception {
        // Only My themes shows it: a missing picture never blocks the theme.
      }
    }
    final target = Directory('${root.path}/${theme.slug}');
    final downloaded = DownloadedTheme(
      id: theme.id,
      slug: theme.slug,
      name: theme.name,
      version: version,
      files: ['theme.json', for (final file in files) file['name']! as String],
      sizeBytes: total,
      directory: target,
    );
    await writeAtomically(
      File('${staging.path}/${DownloadedTheme.manifest}'),
      utf8.encode(jsonEncode(downloaded.toJson())),
    );
    if (await target.exists()) await target.delete(recursive: true);
    await staging.rename(target.path);
    return downloaded;
  }

  Future<void> delete(DownloadedTheme theme) => theme.directory.delete(recursive: true);

  /// An unfinished download of another version is useless: its files changed.
  Future<void> _dropOtherVersions(String slug, Directory keep) async {
    if (!await _staging.exists()) return;
    await for (final folder in _staging.list()) {
      final name = _name(folder);
      if (name.startsWith('$slug-v') && name != _name(keep)) {
        await folder.delete(recursive: true);
      }
    }
  }

  /// Downloads one file, resuming a partial copy (HTTP Range), and checks its fingerprint.
  Future<void> _fetch(
    Uri url,
    File target, {
    required int size,
    required String sha256,
    required void Function(int received) onBytes,
  }) async {
    if (await target.exists() && await _matches(target, size, sha256)) {
      onBytes(size); // Finished during an earlier attempt.
      return;
    }
    final part = File('${target.path}.part');
    await part.parent.create(recursive: true);
    var received = await part.exists() ? await part.length() : 0;
    if (received >= size) received = 0;
    final request = http.Request('GET', url);
    if (received > 0) request.headers['range'] = 'bytes=$received-';
    final response = await _http.send(request);
    if (response.statusCode == 200) {
      received = 0; // The whole file came back: start over.
    } else if (response.statusCode != 206) {
      throw HttpException('status ${response.statusCode}', uri: url);
    }
    final sink = part.openWrite(mode: received == 0 ? FileMode.write : FileMode.append);
    try {
      await for (final chunk in response.stream) {
        sink.add(chunk);
        received += chunk.length;
        onBytes(received);
      }
    } finally {
      await sink.close();
    }
    if (!await _matches(part, size, sha256)) {
      await part.delete();
      throw const CorruptedFile();
    }
    await part.rename(target.path);
  }

  static Future<bool> _matches(File file, int size, String expected) async =>
      await file.length() == size &&
      (await sha256.bind(file.openRead()).first).toString() == expected;
}
