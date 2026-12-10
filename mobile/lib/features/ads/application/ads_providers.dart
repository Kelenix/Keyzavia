import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:google_mobile_ads/google_mobile_ads.dart';

import '../../../core/backend/backend.dart';
import '../../../core/config/app_config.dart';
import '../../billing/application/billing_providers.dart';
import '../../catalog/application/catalog_providers.dart';
import '../../catalog/domain/catalog.dart';
import '../../content/application/content_providers.dart';
import '../../onboarding/application/onboarding_provider.dart';
import '../../privacy/application/privacy_provider.dart';
import '../domain/ads.dart';

/// Production: AdMob itself calls the server once a rewarded video is watched (SSV). The `dev`
/// flavor puts the server's AdMob simulation in its place (lib/dev/, ADR-046).
final rewardCallbackProvider = Provider<Future<void> Function(String theme)?>((ref) => null);

/// Minors only get non-personalized ads (ADR-015).
final _minorProvider = Provider<bool>(
  (ref) => ref.watch(privacyProvider.select((choices) => choices.ageGroup != AgeGroup.adult)),
);

final adsSettingsProvider = Provider<AdsSettings>(
  (ref) => AdsSettings.fromJson(ref.watch(catalogProvider).value?.catalog.settings['ads']),
);

final rewardSettingsProvider = Provider<RewardSettings>(
  (ref) => RewardSettings.fromJson(ref.watch(catalogProvider).value?.catalog.settings['rewards']),
);

/// True once ads may be requested (§13): an ad-supported user, past the onboarding, whose
/// advertising choices (UMP consent) allow it. The Mobile Ads SDK is not even started otherwise.
class AdsReadyNotifier extends AsyncNotifier<bool> {
  @override
  Future<bool> build() async {
    if (ref.watch(appConfigProvider).adUnits == null) return false;
    if (!ref.watch(onboardingDoneProvider)) return false;
    if (ref.watch(rightsProvider.select((rights) => rights.adFree(DateTime.now())))) return false;
    final minor = ref.watch(_minorProvider);
    final updated = Completer<void>();
    ConsentInformation.instance.requestConsentInfoUpdate(
      ConsentRequestParameters(tagForUnderAgeOfConsent: minor),
      updated.complete,
      // Offline or no message configured: the choices saved before still apply.
      (_) => updated.complete(),
    );
    await updated.future;
    await ConsentForm.loadAndShowConsentFormIfRequired((_) {});
    if (!await ConsentInformation.instance.canRequestAds()) return false;
    await MobileAds.instance.updateRequestConfiguration(
      RequestConfiguration(
        ageRestrictedTreatment: minor
            ? AgeRestrictedTreatment.teen
            : AgeRestrictedTreatment.unspecified,
        maxAdContentRating: MaxAdContentRating.t,
      ),
    );
    await MobileAds.instance.initialize();
    return true;
  }

  /// Opens Google's form of advertising choices, then asks again whether ads may be shown.
  Future<void> showChoices() async {
    await ConsentForm.showPrivacyOptionsForm((_) {}); // Returns once the form is closed.
    ref.invalidateSelf();
  }
}

final adsReadyProvider = AsyncNotifierProvider<AdsReadyNotifier, bool>(AdsReadyNotifier.new);

/// Where the law asks for it (EEA, UK…), a way to change the advertising choices at any time
/// (§13); known once the consent was asked for.
final privacyOptionsRequiredProvider = FutureProvider<bool>((ref) async {
  if (!ref.watch(adsReadyProvider.select((ready) => ready.hasValue))) return false;
  final status = await ConsentInformation.instance.getPrivacyOptionsRequirementStatus();
  return status == PrivacyOptionsRequirementStatus.required;
});

/// The ad unit of [format] when an ad of that format may be shown now; null otherwise.
final adUnitProvider = Provider.family<String?, AdFormat>((ref, format) {
  final units = ref.watch(appConfigProvider).adUnits;
  if (units == null || ref.watch(adsReadyProvider).value != true) return null;
  if (!ref.watch(adsSettingsProvider).formats.contains(format)) return null;
  return switch (format) {
    AdFormat.banner => units.banner,
    AdFormat.native => units.native,
    AdFormat.interstitial => units.interstitial,
    AdFormat.rewarded => units.rewarded,
  };
});

final adRequestProvider = Provider<AdRequest>(
  (ref) => AdRequest(nonPersonalizedAds: ref.watch(_minorProvider)),
);

/// Interstitials (§13, H8): one kept ready, shown at a natural transition (leaving a theme's
/// page) at most once per interval, counted from the app's start, and never while a purchase or
/// a download is running.
class InterstitialController extends Notifier<void> {
  InterstitialAd? _ad;
  DateTime _lastShown = DateTime.now();

  @override
  void build() {
    final unit = ref.watch(adUnitProvider(AdFormat.interstitial));
    ref.onDispose(() => _ad?.dispose());
    if (unit != null) _load(unit);
  }

  void _load(String unit) => InterstitialAd.load(
    adUnitId: unit,
    request: ref.read(adRequestProvider),
    adLoadCallback: InterstitialAdLoadCallback(
      onAdLoaded: (ad) => _ad = ad,
      onAdFailedToLoad: (_) => _ad = null,
    ),
  );

  void maybeShow() {
    final ad = _ad;
    final unit = ref.read(adUnitProvider(AdFormat.interstitial));
    final busy =
        ref.read(purchaseControllerProvider).isNotEmpty ||
        ref.read(downloadProgressProvider).isNotEmpty;
    final due = interstitialDue(
      now: DateTime.now(),
      lastShown: _lastShown,
      interval: ref.read(adsSettingsProvider).interstitialInterval,
      busy: busy,
    );
    if (ad == null || unit == null || !due) return;
    _ad = null;
    _lastShown = DateTime.now();
    ad.fullScreenContentCallback = FullScreenContentCallback(
      onAdDismissedFullScreenContent: (ad) {
        ad.dispose();
        _load(unit);
      },
      onAdFailedToShowFullScreenContent: (ad, _) => ad.dispose(),
    );
    unawaited(ad.show());
  }
}

final interstitialProvider = NotifierProvider<InterstitialController, void>(
  InterstitialController.new,
);

enum RewardOutcome { unlocked, waiting, notWatched, unavailable, offline }

/// Videos still allowed today (H7); null while unknown (offline).
final rewardsLeftProvider = FutureProvider.autoDispose<int?>((ref) async {
  final limit = ref.watch(rewardSettingsProvider).dailyLimit;
  try {
    return (limit - await ref.watch(billingApiProvider).rewardsToday()).clamp(0, limit);
  } on Object catch (error) {
    if (isOffline(error)) return null;
    rethrow;
  }
});

/// Voluntary rewarded videos that unlock a theme for a day (§13). The server grants the right
/// only once AdMob has vouched for the video (SSV); the app then asks for its rights again. Its
/// state: the slug of the theme whose video is running.
class RewardController extends Notifier<String?> {
  @override
  String? build() => null;

  Future<RewardOutcome> watch(CatalogTheme theme) async {
    final unit = ref.read(adUnitProvider(AdFormat.rewarded));
    final backend = ref.read(backendProvider);
    if (unit == null || backend == null || state != null) return RewardOutcome.unavailable;
    state = theme.slug;
    try {
      await backend.ensureSession();
      if (!await _show(unit, backend.client.auth.currentUser!.id, theme.slug)) {
        return RewardOutcome.notWatched;
      }
      await ref.read(rewardCallbackProvider)?.call(theme.slug);
      // AdMob calls the server within seconds: ask for the rights until the theme is unlocked.
      final rights = ref.read(rightsProvider.notifier);
      for (var attempt = 0; attempt < 6; attempt++) {
        await rights.refresh();
        if (ref.read(rightsProvider).rightTo(theme.kind, theme.slug, DateTime.now()) != null) {
          return RewardOutcome.unlocked;
        }
        await Future<void>.delayed(const Duration(seconds: 2));
      }
      return RewardOutcome.waiting;
    } on _NoVideo {
      return RewardOutcome.unavailable;
    } on Object catch (error) {
      if (isOffline(error)) return RewardOutcome.offline;
      rethrow;
    } finally {
      ref.invalidate(rewardsLeftProvider);
      state = null;
    }
  }

  /// Shows a video; true once the user has watched it to the end.
  Future<bool> _show(String unit, String userId, String theme) async {
    final loaded = Completer<RewardedAd?>();
    await RewardedAd.load(
      adUnitId: unit,
      request: ref.read(adRequestProvider),
      rewardedAdLoadCallback: RewardedAdLoadCallback(
        onAdLoaded: loaded.complete,
        onAdFailedToLoad: (_) => loaded.complete(null),
      ),
    );
    final ad = await loaded.future ?? (throw const _NoVideo());
    // AdMob passes these to the server: who watched, and which theme to unlock.
    await ad.setServerSideOptions(ServerSideVerificationOptions(userId: userId, customData: theme));
    var earned = false;
    final closed = Completer<void>();
    ad.fullScreenContentCallback = FullScreenContentCallback(
      onAdDismissedFullScreenContent: (_) => closed.complete(),
      onAdFailedToShowFullScreenContent: (_, _) => closed.complete(),
    );
    await ad.show(onUserEarnedReward: (_, _) => earned = true);
    await closed.future;
    await ad.dispose();
    return earned;
  }
}

/// No video available now (none to show, or the network failed).
class _NoVideo implements Exception {
  const _NoVideo();
}

final rewardControllerProvider = NotifierProvider<RewardController, String?>(RewardController.new);
