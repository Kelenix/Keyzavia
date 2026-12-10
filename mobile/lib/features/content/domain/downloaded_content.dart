import 'dart:io';

import '../../catalog/domain/catalog.dart';

/// A catalog item saved on the phone, usable offline. Its folder holds its files, its picture
/// (`thumbnail.png`, if any) and [manifest]. A theme also has `theme.json`, the configuration the
/// keyboard reads.
class DownloadedContent {
  const DownloadedContent({
    required this.kind,
    required this.id,
    required this.slug,
    required this.name,
    required this.version,
    required this.files,
    required this.sizeBytes,
    required this.directory,
    this.access = ContentAccess.free,
  });

  factory DownloadedContent.fromJson(Map<String, Object?> json, Directory directory) =>
      DownloadedContent(
        // Copies made before Inc-6 were all themes.
        kind: ContentKind.values.firstWhere(
          (kind) => kind.wire == json['kind'],
          orElse: () => ContentKind.theme,
        ),
        id: json['id']! as String,
        slug: json['slug']! as String,
        name: LocalizedText.fromJson(json['name']),
        version: json['version']! as int,
        files: (json['files']! as List).cast<String>(),
        sizeBytes: json['sizeBytes']! as int,
        directory: directory,
        // Copies made before Inc-9 were all free: premium items could not be downloaded yet.
        access: ContentAccess.values.asNameMap()[json['access']] ?? ContentAccess.free,
      );

  /// Written last: a folder without it is an unfinished download.
  static const manifest = 'package.json';

  final ContentKind kind;
  final String id;
  final String slug;
  final LocalizedText name;
  final int version;

  /// Relative to [directory]. A theme: `theme.json`, the background, `sounds/<id>.wav` and
  /// `fonts/<slug>.ttf`; a sticker pack: `<sticker>.png`; a font or a sound: its single file
  /// (contract in docs/keyboard.md).
  final List<String> files;
  final int sizeBytes;
  final Directory directory;

  /// Free, or needing a right that may end (a rewarded video): the keyboard checks it (ADR-044).
  final ContentAccess access;

  File get thumbnail => File('${directory.path}/thumbnail.png');

  Map<String, Object?> toJson() => {
    'kind': kind.wire,
    'id': id,
    'slug': slug,
    'name': name.values,
    'version': version,
    'files': files,
    'sizeBytes': sizeBytes,
    'access': access.name,
  };
}

/// Why an item could not be downloaded; each case has its own message.
sealed class DownloadFailure implements Exception {
  const DownloadFailure();
}

/// Premium item without Keyzavia Plus or a purchase.
class EntitlementRequired extends DownloadFailure {
  const EntitlementRequired();
}

/// Withdrawn from the catalog since the list was loaded.
class ContentUnavailable extends DownloadFailure {
  const ContentUnavailable();
}

class NotEnoughSpace extends DownloadFailure {
  const NotEnoughSpace(this.neededBytes);

  final int neededBytes;
}

/// A file did not match its SHA-256 fingerprint; it was deleted and will be downloaded again.
class CorruptedFile extends DownloadFailure {
  const CorruptedFile();
}
