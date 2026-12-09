import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/backend/backend.dart';
import '../../../core/platform/keyboard_bridge.dart';
import '../../catalog/application/catalog_providers.dart';
import '../../catalog/domain/catalog.dart';
import '../data/content_downloader.dart';
import '../domain/downloaded_content.dart';

final contentDownloaderProvider = Provider<ContentDownloader>(
  (ref) => ContentDownloader(
    backend: ref.watch(backendProvider),
    filesDirectory: ref.watch(platformInfoProvider).filesDirectory,
    images: ref.watch(catalogImagesProvider),
    freeSpace: ref.watch(keyboardBridgeProvider).freeSpace,
  ),
);

/// Identifies a download under way: the same slug may exist for two kinds.
String progressKey(Downloadable item) => '${item.kind.wire}/${item.slug}';

/// Progress (0 to 1) of the downloads under way, by [progressKey].
class DownloadProgressNotifier extends Notifier<Map<String, double>> {
  @override
  Map<String, double> build() => const {};

  /// False if [key] is already downloading.
  bool start(String key) {
    if (state.containsKey(key)) return false;
    state = {...state, key: 0};
    return true;
  }

  /// Redraws at most once per percent.
  void update(String key, double progress) {
    if (progress - (state[key] ?? 0) >= 0.01) state = {...state, key: progress};
  }

  void finish(String key) => state = {...state}..remove(key);
}

final downloadProgressProvider = NotifierProvider<DownloadProgressNotifier, Map<String, double>>(
  DownloadProgressNotifier.new,
);

/// The items of one kind saved on the phone, most recent first.
class DownloadsNotifier extends AsyncNotifier<List<DownloadedContent>> {
  DownloadsNotifier(this.kind);

  final ContentKind kind;

  @override
  Future<List<DownloadedContent>> build() => ref.watch(contentDownloaderProvider).installed(kind);

  Future<DownloadedContent?> find(String slug) async =>
      (await future).where((item) => item.slug == slug).firstOrNull;

  /// Downloads [item], replacing an older copy; null if it is already downloading.
  Future<DownloadedContent?> download(Downloadable item) async {
    final key = progressKey(item);
    final progress = ref.read(downloadProgressProvider.notifier);
    if (!progress.start(key)) return null;
    try {
      final fresh = await ref
          .read(contentDownloaderProvider)
          .download(item, onProgress: (value) => progress.update(key, value));
      state = AsyncData([fresh, ...(await future).where((other) => other.slug != item.slug)]);
      return fresh;
    } finally {
      progress.finish(key);
    }
  }

  Future<void> delete(DownloadedContent item) async {
    await ref.read(contentDownloaderProvider).delete(item);
    state = AsyncData([...(await future).where((other) => other.slug != item.slug)]);
  }
}

final downloadsProvider =
    AsyncNotifierProvider.family<DownloadsNotifier, List<DownloadedContent>, ContentKind>(
      DownloadsNotifier.new,
    );
