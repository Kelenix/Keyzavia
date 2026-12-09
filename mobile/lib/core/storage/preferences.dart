import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Small local choices of the app (onboarding done, age group, consent, applied theme).
/// Loaded once in bootstrap() so that every read is synchronous.
final preferencesProvider = Provider<SharedPreferencesWithCache>(
  (ref) => throw StateError('preferencesProvider must be overridden in bootstrap()'),
);
