// ignore: unused_import
import 'package:intl/intl.dart' as intl;
import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for French (`fr`).
class AppLocalizationsFr extends AppLocalizations {
  AppLocalizationsFr([String locale = 'fr']) : super(locale);

  @override
  String get appName => 'Keyzavia';

  @override
  String get slogan => 'Ton clavier. Ton style.';

  @override
  String get navHome => 'Accueil';

  @override
  String get navExplore => 'Explorer';

  @override
  String get navCreate => 'Créer';

  @override
  String get navMyThemes => 'Mes thèmes';

  @override
  String get navProfile => 'Profil';

  @override
  String get emptyTitle => 'Rien ici pour l\'instant';

  @override
  String get myThemesEmptyMessage => 'Les thèmes que tu télécharges ou crées apparaîtront ici.';
}
