import 'dart:convert';
import 'dart:io';

import 'package:http/http.dart' as http;

import '../../../core/backend/backend.dart';
import '../../../core/backend/patient_client.dart';
import '../../../core/storage/files.dart';
import '../domain/catalog.dart';

/// Reads the published catalog from the server and keeps the last copy on the phone, so that the
/// app can be browsed offline (INTAKE §18). Everything here is public: the server only returns
/// what is published (RLS).
class CatalogRepository {
  CatalogRepository({required this.backend, required this.cacheFile});

  final Backend? backend;
  final File cacheFile;

  static const _themeColumns =
      'id,slug,name,description,tags,access_type,reward_eligible,version,size_bytes,license,published_at,'
      'download_count,category:categories(slug),assets:theme_assets(kind,path,version)';

  /// The copy saved by the last [fetch]; null if there is none (first start) or it is unreadable.
  Future<Catalog?> cached() async {
    try {
      return Catalog.fromJson(jsonDecode(await cacheFile.readAsString()) as Map<String, Object?>);
    } catch (_) {
      return null;
    }
  }

  Future<Catalog> fetch() async {
    final server = backend ?? (throw const ServerUnavailable());
    await server.ensureSession();
    final client = server.client;
    final [
      categories,
      themes,
      collections,
      trends,
      stickerPacks,
      fonts,
      sounds,
      products,
      settings,
    ] = await Future.wait<Object?>([
      client.from('categories').select('slug,name,icon').order('position'),
      client.from('themes').select(_themeColumns).order('position'),
      client
          .from('collections')
          .select('slug,kind,name,description,items:collection_items(theme_id,position)')
          .order('position'),
      client.rpc<List<dynamic>>('theme_trends'),
      client
          .from('sticker_packs')
          .select('id,slug,name,description,access_type,cover_path,stickers(size_bytes)')
          .order('position'),
      client
          .from('fonts')
          .select('id,slug,family,access_type,is_bundled,size_bytes,preview_path,license')
          .order('position'),
      client
          .from('sounds')
          .select('id,slug,name,access_type,size_bytes,duration_ms')
          .order('position'),
      client
          .from('products')
          .select(
            'store_product_id,type,kind,name,reference_price_micros,reference_currency,'
            'items:product_items(theme_id,sticker_pack_id,font_id,sound_id)',
          )
          .order('store_product_id'),
      // Only the public settings are readable (RLS): free limits, ads, rewards...
      client.from('app_settings').select('key,value'),
    ]);
    final rows = <String, Object?>{
      'fetchedAt': DateTime.now().toUtc().toIso8601String(),
      'categories': categories,
      'themes': themes,
      'collections': collections,
      'trends': trends,
      'sticker_packs': stickerPacks,
      'fonts': fonts,
      'sounds': sounds,
      'products': products,
      'settings': settings,
    };
    final catalog = Catalog.fromJson(rows); // Checked before it replaces the saved copy.
    await writeAtomically(cacheFile, utf8.encode(jsonEncode(rows)));
    return catalog;
  }
}

/// Catalog pictures (thumbnails, previews) kept on the phone for offline browsing. Their paths
/// carry the theme version, so a saved picture never goes out of date.
class CatalogImages {
  CatalogImages({required this.backend, required this.directory, http.Client? client})
    : _http = client ?? PatientClient();

  final Backend? backend;
  final Directory directory;
  final http.Client _http;
  final _loading = <String, Future<File>>{};

  // The block body matters: returning the removed future would make it wait for itself.
  Future<File> file(String path) => _loading[path] ??= _load(path).whenComplete(() {
    _loading.remove(path);
  });

  Future<File> _load(String path) async {
    final file = File('${directory.path}/$path');
    if (await file.exists()) return file;
    final server = backend ?? (throw const ServerUnavailable());
    final response = await _http.get(server.catalogFile(path));
    if (response.statusCode != 200) {
      throw HttpException('status ${response.statusCode}', uri: server.catalogFile(path));
    }
    await writeAtomically(file, response.bodyBytes);
    return file;
  }
}
