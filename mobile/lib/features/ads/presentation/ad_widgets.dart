import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:google_mobile_ads/google_mobile_ads.dart';

import '../../../app/theme/app_theme.dart';
import '../../../l10n/app_localizations.dart';
import '../application/ads_providers.dart';
import '../domain/ads.dart';

/// Shared life cycle of the ads drawn in a screen: one ad per unit and width, loaded once ads
/// are allowed and dropped as soon as they no longer are (removal of ads bought, consent taken
/// back). Nothing takes any room before an ad has arrived.
abstract class _AdState<W extends ConsumerStatefulWidget, A extends Ad> extends ConsumerState<W> {
  A? _ad;
  bool _loaded = false;
  (String?, int)? _request;

  AdFormat get format;

  /// Starts loading an ad of [unit] [width] wide; null when none fits.
  Future<A?> create(String unit, int width, void Function(Ad) onLoaded);

  Widget show(A ad);

  void _drop() {
    unawaited(_ad?.dispose());
    _ad = null;
    _loaded = false;
  }

  Future<void> _load(String unit, int width) async {
    final ad = await create(
      unit,
      width,
      (loaded) => mounted && identical(loaded, _ad) ? setState(() => _loaded = true) : null,
    );
    if (!mounted || _request != (unit, width)) {
      await ad?.dispose();
      return;
    }
    _ad = ad;
  }

  @override
  void dispose() {
    _drop();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final unit = ref.watch(adUnitProvider(format));
    final width = MediaQuery.sizeOf(context).width.truncate();
    if (_request != (unit, width)) {
      _request = (unit, width);
      _drop();
      if (unit != null) unawaited(_load(unit, width));
    }
    final ad = _ad;
    return ad == null || !_loaded ? const SizedBox.shrink() : show(ad);
  }
}

/// The banner of the theme shop (§13), anchored at the bottom of the screen.
class AdBanner extends ConsumerStatefulWidget {
  const AdBanner({super.key});

  @override
  ConsumerState<AdBanner> createState() => _AdBannerState();
}

class _AdBannerState extends _AdState<AdBanner, BannerAd> {
  @override
  AdFormat get format => AdFormat.banner;

  @override
  Future<BannerAd?> create(String unit, int width, void Function(Ad) onLoaded) async {
    final size = await AdSize.getLargeAnchoredAdaptiveBannerAdSize(width);
    if (size == null) return null;
    final ad = BannerAd(
      adUnitId: unit,
      size: size,
      request: ref.read(adRequestProvider),
      listener: BannerAdListener(onAdLoaded: onLoaded, onAdFailedToLoad: (ad, _) => ad.dispose()),
    );
    unawaited(ad.load());
    return ad;
  }

  /// With or without an ad, it keeps clear the bottom of the screen: the system bar and, in the
  /// shell, the floating navigation bar (ADR-058).
  @override
  Widget build(BuildContext context) => SafeArea(top: false, child: super.build(context));

  @override
  Widget show(BannerAd ad) => SizedBox(
    height: ad.size.height.toDouble(),
    child: Center(
      child: SizedBox(
        width: ad.size.width.toDouble(),
        child: AdWidget(ad: ad),
      ),
    ),
  );
}

/// A native ad among the content gallery's items (§13), labelled as an ad.
class NativeAdCard extends ConsumerStatefulWidget {
  const NativeAdCard({super.key});

  @override
  ConsumerState<NativeAdCard> createState() => _NativeAdCardState();
}

class _NativeAdCardState extends _AdState<NativeAdCard, NativeAd> {
  @override
  AdFormat get format => AdFormat.native;

  @override
  Future<NativeAd?> create(String unit, int width, void Function(Ad) onLoaded) async {
    final colors = Theme.of(context).colorScheme;
    final ad = NativeAd(
      adUnitId: unit,
      request: ref.read(adRequestProvider),
      listener: NativeAdListener(onAdLoaded: onLoaded, onAdFailedToLoad: (ad, _) => ad.dispose()),
      nativeTemplateStyle: NativeTemplateStyle(
        templateType: TemplateType.small,
        mainBackgroundColor: colors.surfaceContainerLow,
        cornerRadius: AppTheme.smallRadius,
        callToActionTextStyle: NativeTemplateTextStyle(
          textColor: colors.onPrimary,
          backgroundColor: colors.primary,
        ),
        primaryTextStyle: NativeTemplateTextStyle(textColor: colors.onSurface),
        secondaryTextStyle: NativeTemplateTextStyle(textColor: colors.onSurfaceVariant),
        tertiaryTextStyle: NativeTemplateTextStyle(textColor: colors.onSurfaceVariant),
      ),
    );
    unawaited(ad.load());
    return ad;
  }

  @override
  Widget show(NativeAd ad) => Padding(
    padding: const EdgeInsets.fromLTRB(16, 8, 16, 8),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(AppLocalizations.of(context).adLabel, style: Theme.of(context).textTheme.labelSmall),
        const SizedBox(height: 4),
        ConstrainedBox(
          constraints: const BoxConstraints(minHeight: 90, maxHeight: 120),
          child: AdWidget(ad: ad),
        ),
      ],
    ),
  );
}
