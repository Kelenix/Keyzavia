import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/storage/preferences.dart';

/// Age group asked at onboarding (ADR-015). Minors get non-personalized ads and no usage
/// statistics (ADR-024).
enum AgeGroup { minor, adult }

/// Date of the privacy policy the consents are given under (web/public/privacy.html).
const privacyPolicyVersion = '2026-12-10';

class PrivacyChoices {
  const PrivacyChoices({this.ageGroup, this.statistics = false});

  final AgeGroup? ageGroup;

  /// Explicit consent to behavioral usage statistics (H9); never set for minors.
  final bool statistics;

  bool get canConsent => ageGroup == AgeGroup.adult;
}

class PrivacyNotifier extends Notifier<PrivacyChoices> {
  static const _ageKey = 'privacy.ageGroup';
  static const _statisticsKey = 'privacy.statistics';

  @override
  PrivacyChoices build() {
    final preferences = ref.watch(preferencesProvider);
    return PrivacyChoices(
      ageGroup: AgeGroup.values.asNameMap()[preferences.getString(_ageKey)],
      statistics: preferences.getBool(_statisticsKey) ?? false,
    );
  }

  Future<void> setAgeGroup(AgeGroup ageGroup) async {
    final preferences = ref.read(preferencesProvider);
    await preferences.setString(_ageKey, ageGroup.name);
    if (ageGroup == AgeGroup.minor) await preferences.setBool(_statisticsKey, false);
    state = PrivacyChoices(
      ageGroup: ageGroup,
      statistics: ageGroup == AgeGroup.adult && state.statistics,
    );
  }

  Future<void> setStatistics(bool consent) async {
    if (!state.canConsent) return;
    await ref.read(preferencesProvider).setBool(_statisticsKey, consent);
    state = PrivacyChoices(ageGroup: state.ageGroup, statistics: consent);
  }
}

final privacyProvider = NotifierProvider<PrivacyNotifier, PrivacyChoices>(PrivacyNotifier.new);
