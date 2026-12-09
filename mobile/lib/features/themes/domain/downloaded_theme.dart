import 'dart:io';

import '../../catalog/domain/catalog.dart';

/// A catalog theme saved on the phone, usable offline. Its folder holds `theme.json` (the
/// configuration the keyboard reads), the files it refers to, `thumbnail.png` and [manifest].
class DownloadedTheme {
  const DownloadedTheme({
    required this.id,
    required this.slug,
    required this.name,
    required this.version,
    required this.files,
    required this.sizeBytes,
    required this.directory,
  });

  factory DownloadedTheme.fromJson(Map<String, Object?> json, Directory directory) =>
      DownloadedTheme(
        id: json['id']! as String,
        slug: json['slug']! as String,
        name: LocalizedText.fromJson(json['name']),
        version: json['version']! as int,
        files: (json['files']! as List).cast<String>(),
        sizeBytes: json['sizeBytes']! as int,
        directory: directory,
      );

  /// Written last: a folder without it is an unfinished download.
  static const manifest = 'package.json';

  final String id;
  final String slug;
  final LocalizedText name;
  final int version;

  /// What the keyboard needs, relative to [directory]: `theme.json`, the background, and
  /// `sounds/<id>.wav` or `fonts/<slug>.ttf` (contract in docs/keyboard.md).
  final List<String> files;
  final int sizeBytes;
  final Directory directory;

  File get thumbnail => File('${directory.path}/thumbnail.png');

  Map<String, Object?> toJson() => {
    'id': id,
    'slug': slug,
    'name': name.values,
    'version': version,
    'files': files,
    'sizeBytes': sizeBytes,
  };
}

/// Why a theme could not be downloaded; each case has its own message.
sealed class DownloadFailure implements Exception {
  const DownloadFailure();
}

/// Premium theme without Keyzavia Plus or a purchase.
class EntitlementRequired extends DownloadFailure {
  const EntitlementRequired();
}

/// Withdrawn from the catalog since the list was loaded.
class ThemeUnavailable extends DownloadFailure {
  const ThemeUnavailable();
}

class NotEnoughSpace extends DownloadFailure {
  const NotEnoughSpace(this.neededBytes);

  final int neededBytes;
}

/// A file did not match its SHA-256 fingerprint; it was deleted and will be downloaded again.
class CorruptedFile extends DownloadFailure {
  const CorruptedFile();
}
