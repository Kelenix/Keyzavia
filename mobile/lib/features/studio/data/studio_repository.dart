import 'dart:convert';
import 'dart:io';

import '../../../core/storage/files.dart';
import '../domain/studio_style.dart';
import '../domain/studio_theme.dart';

/// Themes made in the Studio, one folder each in the app's private files. Nothing is sent
/// anywhere (H11, INTAKE §9: personal photos stay on the phone).
class StudioRepository {
  const StudioRepository(this.directory);

  final Directory directory;

  Directory folderOf(String id) => Directory('${directory.path}/$id');

  /// The last changed first. A folder without a readable `studio.json` (a save cut short) is left out.
  Future<List<StudioTheme>> list() async {
    if (!await directory.exists()) return const [];
    final themes = <StudioTheme>[];
    await for (final folder in directory.list()) {
      try {
        final json = await File('${folder.path}/${StudioTheme.file}').readAsString();
        themes.add(StudioTheme.fromJson(jsonDecode(json) as Map<String, Object?>));
      } catch (_) {
        continue; // Missing, cut short or from an unknown version: not a theme.
      }
    }
    return themes..sort((a, b) => b.updatedAt.compareTo(a.updatedAt));
  }

  /// Copies the [photo] and [background] chosen while editing, then writes `studio.json` last.
  Future<void> save(StudioTheme theme, {File? photo, File? background}) async {
    final folder = folderOf(theme.id);
    await folder.create(recursive: true);
    for (final (file, name) in [
      (photo, StudioTheme.photoFile),
      (background, StudioStyle.backgroundFile),
    ]) {
      final target = '${folder.path}/$name';
      if (file != null && file.path != target) await file.copy(target);
    }
    await writeAtomically(
      File('${folder.path}/${StudioTheme.file}'),
      utf8.encode(jsonEncode(theme.toJson())),
    );
  }

  Future<void> delete(String id) async {
    final folder = folderOf(id);
    if (await folder.exists()) await folder.delete(recursive: true);
  }
}
