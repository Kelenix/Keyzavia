import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:keyzavia/app/app.dart';
import 'package:keyzavia/core/backend/backend.dart';
import 'package:keyzavia/core/config/app_config.dart';
import 'package:keyzavia/core/platform/keyboard_bridge.dart';
import 'package:keyzavia/core/storage/preferences.dart';
import 'package:keyzavia/features/billing/application/billing_providers.dart';
import 'package:keyzavia/features/billing/data/billing_api.dart';
import 'package:keyzavia/features/billing/data/billing_store.dart';
import 'package:keyzavia/features/catalog/application/catalog_providers.dart';
import 'package:keyzavia/features/catalog/data/catalog_repository.dart';
import 'package:keyzavia/features/catalog/domain/catalog.dart';
import 'package:keyzavia/features/content/application/content_providers.dart';
import 'package:keyzavia/features/content/data/content_downloader.dart';
import 'package:keyzavia/features/content/domain/downloaded_content.dart';
import 'package:keyzavia/features/emoji/application/emoji_providers.dart';
import 'package:keyzavia/features/emoji/domain/emoji_catalog.dart';
import 'package:keyzavia/features/keyboard/application/keyboard_providers.dart';
import 'package:keyzavia/features/keyboard/data/keyboard_files.dart';
import 'package:keyzavia/features/keyboard/domain/keyboard_favorites.dart';
import 'package:keyzavia/features/keyboard/domain/keyboard_settings.dart';
import 'package:keyzavia/features/onboarding/application/onboarding_provider.dart';
import 'package:keyzavia/features/studio/application/studio_providers.dart';
import 'package:keyzavia/features/studio/data/studio_repository.dart';
import 'package:keyzavia/features/studio/domain/studio_theme.dart';
import 'package:keyzavia/features/themes/application/theme_providers.dart';
import 'package:keyzavia/features/themes/domain/starter_theme.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:shared_preferences_platform_interface/in_memory_shared_preferences_async.dart';
import 'package:shared_preferences_platform_interface/shared_preferences_async_platform_interface.dart';

import 'catalog_fixture.dart';

/// Android's answers, controlled by the test.
class FakeKeyboardBridge implements KeyboardBridge {
  KeyboardStatus current = const KeyboardStatus(enabled: false, selected: false);
  int settingsOpened = 0;
  int pickerShown = 0;
  int forgotten = 0;
  final played = <String>[];

  @override
  Future<KeyboardStatus> status() async => current;

  @override
  Future<void> openSettings() async => settingsOpened++;

  @override
  Future<void> showPicker() async => pickerShown++;

  final subscriptionsOpened = <String>[];

  @override
  Future<bool> openSubscription(String product) async {
    subscriptionsOpened.add(product);
    return true;
  }

  @override
  Future<int> freeSpace() async => 1 << 30;

  @override
  Future<List<bool>> hasGlyphs(List<String> texts) async => [for (final _ in texts) true];

  @override
  Future<bool> playSound(String path) async {
    played.add(path);
    return true;
  }

  @override
  Future<PlatformInfo> info() => throw UnimplementedError('provided by the harness');

  @override
  Future<bool> forgetLearnedWords() async {
    forgotten++;
    return true;
  }

  @override
  Future<String> dictionaryLicense() async => 'NOTICE';

  /// What the photo picker gives next; null as if the user closed it.
  Size? photo;
  final cropped = <Rect>[];
  final rendered = <PreviewTheme>[];

  @override
  Future<Size?> pickPhoto(String out) async => photo;

  @override
  Future<bool> cropPhoto(String source, String out, Rect area, Size size) async {
    cropped.add(area);
    return true;
  }

  @override
  Future<bool> renderTheme(PreviewTheme theme, String out) async {
    rendered.add(theme);
    return true;
  }
}

/// The shared folder in memory: widget tests cannot wait for real file operations.
class FakeKeyboardFiles extends KeyboardFiles {
  FakeKeyboardFiles() : super(Directory('unused'));

  KeyboardSettings? saved;
  String? applied;
  KeyboardFavorites favorites = const KeyboardFavorites();

  /// Paths of the shared folder written by [install].
  final installed = <String>[];

  @override
  Future<KeyboardSettings> readSettings(String deviceLanguage) async =>
      saved ?? KeyboardSettings.defaults(deviceLanguage);

  @override
  Future<void> writeSettings(KeyboardSettings settings) async => saved = settings;

  @override
  Future<void> applyStarter(StarterTheme theme) async => applied = theme.slug;

  @override
  Future<void> applyDownloaded(DownloadedContent theme) async => applied = theme.slug;

  @override
  Future<void> resetTheme() async => applied = null;

  String? rights;

  @override
  Future<void> writeRights(String token) async => rights = token;

  /// The free theme the keyboard goes back to, as the real files would keep it.
  String? fallback;

  @override
  Future<bool> restoreFallback() async {
    applied = fallback;
    return fallback != null;
  }

  @override
  Future<KeyboardFavorites> readFavorites() async => favorites;

  @override
  Future<void> writeFavorites(KeyboardFavorites favorites) async => this.favorites = favorites;

  @override
  Future<void> install(String path, File source) async => installed.add(path);

  /// The configuration of the last theme applied from the Studio.
  Map<String, Object?>? studioConfig;

  @override
  Future<void> applyStudio(Map<String, Object?> config, Map<String, File> files) async {
    studioConfig = config;
    applied = 'studio';
    installed.addAll(files.keys);
  }
}

/// Themes of the Studio in memory.
class FakeStudioRepository extends StudioRepository {
  FakeStudioRepository() : super(Directory('unused/studio'));

  final themes = <StudioTheme>[];

  @override
  Future<List<StudioTheme>> list() async =>
      [...themes]..sort((a, b) => b.updatedAt.compareTo(a.updatedAt));

  @override
  Future<void> save(StudioTheme theme, {File? photo, File? background}) async => themes
    ..removeWhere((other) => other.id == theme.id)
    ..add(theme);

  @override
  Future<void> delete(String id) async => themes.removeWhere((theme) => theme.id == id);
}

/// The server: [server] is what it returns, null when the phone is offline.
class FakeCatalogRepository extends CatalogRepository {
  FakeCatalogRepository() : super(backend: null, cacheFile: File('unused'));

  Catalog? saved;
  Catalog? server = testCatalog();
  int fetches = 0;

  @override
  Future<Catalog?> cached() async => saved;

  @override
  Future<Catalog> fetch() async {
    fetches++;
    return server ?? (throw const SocketException('offline'));
  }
}

/// Pictures never arrive in widget tests: tiles show their placeholder.
class FakeCatalogImages extends CatalogImages {
  FakeCatalogImages() : super(backend: null, directory: Directory('unused'));

  @override
  Future<File> file(String path) => Future.error(const ServerUnavailable());
}

/// Downloads succeed at once unless [failure] is set.
class FakeContentDownloader extends ContentDownloader {
  FakeContentDownloader()
    : super(
        backend: null,
        filesDirectory: 'unused',
        images: FakeCatalogImages(),
        freeSpace: () async => 0,
      );

  final items = <DownloadedContent>[];
  DownloadFailure? failure;

  List<DownloadedContent> of(ContentKind kind) => [...items.where((item) => item.kind == kind)];

  @override
  Future<List<DownloadedContent>> installed(ContentKind kind) async => of(kind);

  @override
  Future<DownloadedContent> download(
    Downloadable item, {
    required void Function(double progress) onProgress,
  }) async {
    onProgress(0.5);
    if (failure case final failure?) throw failure;
    final downloaded = DownloadedContent(
      kind: item.kind,
      id: item.id,
      slug: item.slug,
      name: item.name,
      version: item is CatalogTheme ? item.version : 1,
      files: [
        switch (item.kind) {
          ContentKind.theme => 'theme.json',
          ContentKind.stickerPack => 'happy.png',
          ContentKind.font => '${item.slug}.ttf',
          ContentKind.sound => '${item.slug}.wav',
        },
      ],
      sizeBytes: 150 * 1024,
      directory: Directory('unused/${item.slug}'),
      access: item.access,
    );
    items.add(downloaded);
    return downloaded;
  }

  @override
  Future<void> delete(DownloadedContent item) async => items.remove(item);
}

/// The real emoji files in English, read once.
final _emojis = EmojiCatalog.parse(
  File('${EmojiCatalog.folder}/emoji.txt').readAsStringSync(),
  [File('${EmojiCatalog.folder}/en.txt').readAsStringSync()],
);

/// A rights token as the server signs it; the app reads it without checking it (ADR-044).
String rightsToken(
  List<Map<String, Object?>> rights, {
  Duration validity = const Duration(days: 30),
}) {
  String part(Object json) => base64Url.encode(utf8.encode(jsonEncode(json))).replaceAll('=', '');
  final now = DateTime.now().millisecondsSinceEpoch ~/ 1000;
  final payload = {'v': 1, 'iat': now, 'exp': now + validity.inSeconds, 'rights': rights};
  return '${part({'alg': 'ES256'})}.${part(payload)}.signature';
}

/// Google Play, played by the test: every purchase ends as [outcome].
class FakeBillingStore implements BillingStore {
  final _updates = StreamController<List<StorePurchase>>.broadcast();
  StorePurchaseStatus outcome = StorePurchaseStatus.purchased;
  final held = <StorePurchase>[];
  final completed = <String>[];

  @override
  bool get simulated => true;

  @override
  Stream<List<StorePurchase>> get purchases => _updates.stream;

  @override
  Future<Map<String, String>> prices(Iterable<CatalogProduct> products) async => {
    for (final product in products) product.storeId: '€${product.referencePriceMicros! / 1e6}',
  };

  @override
  Future<void> buy(CatalogProduct product, {required String accountId}) async {
    final purchase = StorePurchase(
      productId: product.storeId,
      status: outcome,
      token: 'token-${product.storeId}',
    );
    if (outcome == StorePurchaseStatus.purchased) held.add(purchase);
    scheduleMicrotask(() => _updates.add([purchase]));
  }

  @override
  Future<List<StorePurchase>> owned() async => [...held];

  @override
  Future<void> complete(StorePurchase purchase) async => completed.add(purchase.productId);
}

/// The server's billing functions, played by the test: a verified product grants [grants].
class FakeBillingApi extends BillingApi {
  FakeBillingApi() : super(null);

  final grants = <String, List<Map<String, Object?>>>{
    'kz_remove_ads': [
      {'scope': 'remove_ads', 'source': 'purchase', 'until': null},
    ],
    'kz_plus': [
      {'scope': 'plus', 'source': 'subscription', 'until': null},
    ],
    'kz_theme_neon_night': [
      {
        'scope': 'content',
        'kind': 'theme',
        'slug': 'neon-night',
        'source': 'purchase',
        'until': null,
      },
    ],
  };
  final verified = <String>{};
  final extra = <Map<String, Object?>>[];
  bool pending = false;

  /// The subscription the server holds: active once Keyzavia Plus is verified.
  PlusSubscription? plus;

  String get token => rightsToken([for (final id in verified) ...?grants[id], ...extra]);

  @override
  Future<String> accountId() async => 'account';

  @override
  Future<String> rights() async => token;

  @override
  Future<String> verify(String productId, String purchaseToken) async {
    if (pending) throw const PurchasePending();
    if (!grants.containsKey(productId)) throw const PurchaseRejected();
    verified.add(productId);
    if (productId == 'kz_plus') {
      plus = PlusSubscription.fromJson({
        'state': 'active',
        'expires_at': '2027-01-10T12:00:00Z',
        'environment': 'mock',
      });
    }
    return token;
  }

  @override
  Future<PlusSubscription?> subscription() async => plus;

  @override
  Future<int> rewardsToday() async => 0;

  @override
  Future<List<PurchaseRecord>> purchases() async => [
    for (final id in verified)
      PurchaseRecord.fromJson({
        'state': 'purchased',
        'purchased_at': '2026-12-10T09:00:00Z',
        'environment': 'mock',
        'product': {
          'name': {'en': id},
        },
      }),
  ];
}

class AppHarness {
  final bridge = FakeKeyboardBridge();
  final files = FakeKeyboardFiles();
  final catalog = FakeCatalogRepository();
  final downloader = FakeContentDownloader();
  final studio = FakeStudioRepository();
  final store = FakeBillingStore();
  final billing = FakeBillingApi();
  late final SharedPreferencesWithCache preferences;

  Future<void> init({bool onboardingDone = false}) async {
    SharedPreferencesAsyncPlatform.instance = InMemorySharedPreferencesAsync.empty();
    preferences = await SharedPreferencesWithCache.create(
      cacheOptions: const SharedPreferencesWithCacheOptions(),
    );
    if (onboardingDone) await preferences.setBool(OnboardingDoneNotifier.key, true);
  }

  Widget app() => ProviderScope(
    overrides: [
      appConfigProvider.overrideWithValue(const AppConfig(environment: AppEnvironment.dev)),
      preferencesProvider.overrideWithValue(preferences),
      platformInfoProvider.overrideWithValue(
        const PlatformInfo(
          keyboardDirectory: 'unused',
          filesDirectory: 'unused',
          cacheDirectory: 'unused',
          version: '1.0.0-dev',
          hasVibrator: true,
        ),
      ),
      keyboardBridgeProvider.overrideWithValue(bridge),
      keyboardFilesProvider.overrideWithValue(files),
      catalogRepositoryProvider.overrideWithValue(catalog),
      catalogImagesProvider.overrideWithValue(FakeCatalogImages()),
      contentDownloaderProvider.overrideWithValue(downloader),
      studioRepositoryProvider.overrideWithValue(studio),
      billingStoreProvider.overrideWithValue(store),
      billingApiProvider.overrideWithValue(billing),
      emojiCatalogProvider.overrideWithValue(AsyncData(_emojis)),
      // The real list, read here: assets loaded inside a widget test may never arrive.
      starterThemesProvider.overrideWithValue(
        AsyncData(
          StarterTheme.parseAll(
            File('${StarterTheme.folder}/starter-themes.json').readAsStringSync(),
          ),
        ),
      ),
    ],
    child: const KeyzaviaApp(),
  );
}

/// Scrolls the screen's list until [finder] is built and visible, so that a tap lands on it.
Future<void> reveal(WidgetTester tester, Finder finder) async {
  await tester.scrollUntilVisible(finder, 200, scrollable: find.byType(Scrollable).first);
  await tester.pumpAndSettle();
}
