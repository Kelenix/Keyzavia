// ignore: unused_import
import 'package:intl/intl.dart' as intl;
import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for English (`en`).
class AppLocalizationsEn extends AppLocalizations {
  AppLocalizationsEn([String locale = 'en']) : super(locale);

  @override
  String get appName => 'Keyzavia';

  @override
  String get slogan => 'Your keys. Your style.';

  @override
  String get navHome => 'Home';

  @override
  String get navExplore => 'Explore';

  @override
  String get navCreate => 'Create';

  @override
  String get navMyThemes => 'My themes';

  @override
  String get navProfile => 'Profile';

  @override
  String get emptyTitle => 'Nothing here yet';

  @override
  String get myThemesEmptyMessage => 'Themes you download or create will appear here.';
}
