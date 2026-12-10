import 'dart:convert';
import 'dart:io';

import 'package:crypto/crypto.dart';
import 'package:http/http.dart' as http;
import 'package:supabase/supabase.dart';

import '../../../core/backend/backend.dart';
import '../../../core/backend/patient_client.dart';
import '../../../core/storage/files.dart';
import '../../catalog/data/catalog_repository.dart';
import '../../catalog/domain/catalog.dart';
import '../domain/downloaded_content.dart';

/// Downloads catalog items into `<files>/<folder of the kind>/<slug>` (INTAKE §8.2, §10, §18).
///
/// The server checks the right to the item and returns short-lived links with the SHA-256
/// fingerprint of each file (function `content-download`, ADR-027, ADR-032). Files are fetched
/// into a staging folder: an interrupted download resumes where it stopped, every file is
/// checked, and the item appears only once complete.
class ContentDownloader {
  ContentDownloader({
    required this.backend,
    required this.filesDirectory,
    required this.images,
    required this.freeSpace,
    http.Client? client,
  }) : _http = client ?? PatientClient();

  final Backend? backend;

  /// The app's private files folder (Android `filesDir`).
  final String filesDirectory;
  final CatalogImages images;
  final Future<int> Function() freeSpace;
  final http.Client _http;

  /// Kept free beyond the item itself, so that the phone never runs out because of us.
  static const _margin = 20 * 1024 * 1024;

  static const _stagingName = '.staging';

  /// Where each kind is kept (docs/keyboard.md). Sticker packs go straight to the keyboard's
  /// folder, which reads them where they are; the other kinds are copied there when used.
  Directory rootOf(ContentKind kind) => Directory(switch (kind) {
    ContentKind.theme => '$filesDirectory/themes',
    ContentKind.stickerPack => '$filesDirectory/keyboard/stickers',
    ContentKind.font => '$filesDirectory/content/fonts',
    ContentKind.sound => '$filesDirectory/content/sounds',
  });

  /// Compared by name: listed paths may use another separator than the ones built here.
  static String _name(FileSystemEntity entity) =>
      entity.uri.pathSegments.lastWhere((segment) => segment.isNotEmpty);

  /// The items of [kind] completely downloaded, most recent first.
  Future<List<DownloadedContent>> installed(ContentKind kind) async {
    final root = rootOf(kind);
    if (!await root.exists()) return [];
    final items = <(DateTime, DownloadedContent)>[];
    await for (final folder in root.list()) {
      if (folder is! Directory || _name(folder) == _stagingName) continue;
      final manifest = File('${folder.path}/${DownloadedContent.manifest}');
      try {
        final json = jsonDecode(await manifest.readAsString()) as Map<String, Object?>;
        items.add((await manifest.lastModified(), DownloadedContent.fromJson(json, folder)));
      } on FileSystemException {
        continue; // Not finished: left out until downloaded again.
      } on FormatException {
        continue;
      }
    }
    items.sort((a, b) => b.$1.compareTo(a.$1));
    return [for (final (_, item) in items) item];
  }

  Future<DownloadedContent> download(
    Downloadable item, {
    required void Function(double progress) onProgress,
  }) async {
    final server = backend ?? (throw const ServerUnavailable());
    await server.ensureSession();
    final Map<String, Object?> package;
    try {
      final response = await server.client.functions.invoke(
        'content-download',
        body: {'kind': item.kind.wire, 'slug': item.slug},
      );
      package = response.data as Map<String, Object?>;
    } on FunctionException catch (error) {
      throw switch (error.status) {
        403 => const EntitlementRequired(),
        404 => const ContentUnavailable(),
        _ => error,
      };
    }
    final files = (package['files']! as List).cast<Map<String, Object?>>();
    final total = files.fold(0, (sum, file) => sum + (file['size']! as int));
    // The staged copy, then the keyboard's copy when it is used (sticker packs are read in place).
    final copies = item.kind == ContentKind.stickerPack ? 1 : 2;
    final needed = copies * total + _margin;
    if (await freeSpace() < needed) throw NotEnoughSpace(needed);

    final version = package['version']! as int;
    final root = rootOf(item.kind);
    final staging = Directory('${root.path}/$_stagingName/${item.slug}-v$version');
    await _dropOtherVersions(staging);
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
    final config = package['config'];
    if (config != null) {
      await writeAtomically(File('${staging.path}/theme.json'), utf8.encode(jsonEncode(config)));
    }
    if (item.thumbnail case final path?) {
      try {
        await (await images.file(path)).copy('${staging.path}/thumbnail.png');
      } on Exception {
        // Only lists show it: a missing picture never blocks the download.
      }
    }
    final target = Directory('${root.path}/${item.slug}');
    final downloaded = DownloadedContent(
      kind: item.kind,
      id: item.id,
      slug: item.slug,
      name: item.name,
      version: version,
      files: [if (config != null) 'theme.json', for (final file in files) file['name']! as String],
      sizeBytes: total,
      directory: target,
      access: item.access,
    );
    await writeAtomically(
      File('${staging.path}/${DownloadedContent.manifest}'),
      utf8.encode(jsonEncode(downloaded.toJson())),
    );
    if (await target.exists()) await target.delete(recursive: true);
    await staging.rename(target.path);
    return downloaded;
  }

  Future<void> delete(DownloadedContent item) => item.directory.delete(recursive: true);

  /// An unfinished download of another version is useless: its files changed.
  Future<void> _dropOtherVersions(Directory keep) async {
    final staging = keep.parent;
    if (!await staging.exists()) return;
    final slug = _name(keep).substring(0, _name(keep).lastIndexOf('-v'));
    await for (final folder in staging.list()) {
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
