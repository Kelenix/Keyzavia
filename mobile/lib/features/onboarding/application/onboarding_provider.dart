import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/storage/preferences.dart';

/// True once the first-use journey (INTAKE §7) has been completed; until then every route leads
/// to the onboarding.
class OnboardingDoneNotifier extends Notifier<bool> {
  static const key = 'onboarding.done';

  @override
  bool build() => ref.watch(preferencesProvider).getBool(key) ?? false;

  Future<void> complete() async {
    await ref.read(preferencesProvider).setBool(key, true);
    state = true;
  }
}

final onboardingDoneProvider = NotifierProvider<OnboardingDoneNotifier, bool>(
  OnboardingDoneNotifier.new,
);
