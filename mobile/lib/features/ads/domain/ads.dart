/// AdMob ad units of the four formats of INTAKE §13.
class AdUnits {
  const AdUnits({
    required this.banner,
    required this.native,
    required this.interstitial,
    required this.rewarded,
  });

  /// Google's public test units for Android: the only ones used in development (§13).
  static const googleTest = AdUnits(
    banner: 'ca-app-pub-3940256099942544/9214589741',
    native: 'ca-app-pub-3940256099942544/2247696110',
    interstitial: 'ca-app-pub-3940256099942544/1033173712',
    rewarded: 'ca-app-pub-3940256099942544/5224354917',
  );

  /// Our own units, given at build time (docs/manual-tasks.md); without them, no ads at all.
  static AdUnits? fromEnvironment() {
    const units = AdUnits(
      banner: String.fromEnvironment('ADMOB_BANNER_ID'),
      native: String.fromEnvironment('ADMOB_NATIVE_ID'),
      interstitial: String.fromEnvironment('ADMOB_INTERSTITIAL_ID'),
      rewarded: String.fromEnvironment('ADMOB_REWARDED_ID'),
    );
    final all = [units.banner, units.native, units.interstitial, units.rewarded];
    return all.any((unit) => unit.isEmpty) ? null : units;
  }

  final String banner;
  final String native;
  final String interstitial;
  final String rewarded;
}

enum AdFormat { banner, native, interstitial, rewarded }

/// The ad settings of the back-office (`app_settings.ads`, §15.6): each format can be turned off.
class AdsSettings {
  const AdsSettings({
    this.formats = const {...AdFormat.values},
    this.interstitialInterval = const Duration(minutes: 4),
  });

  factory AdsSettings.fromJson(Object? json) {
    if (json is! Map<String, Object?>) return const AdsSettings();
    return AdsSettings(
      formats: {
        for (final format in AdFormat.values)
          if (json[format.name] != false) format,
      },
      interstitialInterval: Duration(
        seconds: (json['interstitialMinIntervalSeconds'] as num?)?.toInt() ?? 240,
      ),
    );
  }

  final Set<AdFormat> formats;

  /// H8: at most one interstitial in this time.
  final Duration interstitialInterval;
}

/// The rewarded videos' settings (`app_settings.rewards`, H7).
class RewardSettings {
  const RewardSettings({this.dailyLimit = 3, this.duration = const Duration(hours: 24)});

  factory RewardSettings.fromJson(Object? json) => json is Map<String, Object?>
      ? RewardSettings(
          dailyLimit: (json['dailyLimit'] as num?)?.toInt() ?? 3,
          duration: Duration(hours: (json['durationHours'] as num?)?.toInt() ?? 24),
        )
      : const RewardSettings();

  final int dailyLimit;
  final Duration duration;
}

/// An interstitial is due (§13, H8): never during an important action (a purchase, a download),
/// and at most once per [AdsSettings.interstitialInterval], counted from the app's start too.
bool interstitialDue({
  required DateTime now,
  required DateTime lastShown,
  required Duration interval,
  required bool busy,
}) => !busy && now.difference(lastShown) >= interval;
