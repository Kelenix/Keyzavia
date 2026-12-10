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
  String get errorGeneric => 'Un problème est survenu. Réessaie.';

  @override
  String get actionContinue => 'Continuer';

  @override
  String get actionLater => 'Plus tard';

  @override
  String get actionCancel => 'Annuler';

  @override
  String onboardingStep(int step, int total) {
    return 'Étape $step sur $total';
  }

  @override
  String get welcomeTitle => 'Bienvenue sur Keyzavia';

  @override
  String get welcomeBody =>
      'Un clavier qui te ressemble : thèmes, couleurs et polices pour tous tes messages.';

  @override
  String get welcomeAction => 'Commencer';

  @override
  String get privacyTitle => 'Ta vie privée d\'abord';

  @override
  String get privacyPromiseLocal => 'Ce que tu tapes reste sur ton téléphone.';

  @override
  String get privacyPromiseNothingKept =>
      'Aucun message, mot de passe ni presse-papiers n\'est jamais enregistré.';

  @override
  String get privacyPromiseOffline =>
      'Les suggestions sont calculées sur ton téléphone, sans Internet.';

  @override
  String get privacyAndroidWarning =>
      'Quand tu activeras Keyzavia, Android affichera le même avertissement que pour tout clavier : un clavier pourrait collecter ce que tu tapes. Keyzavia ne le fait pas.';

  @override
  String get ageQuestion => 'Quel âge as-tu ?';

  @override
  String get ageMinor => 'Moins de 18 ans';

  @override
  String get ageAdult => '18 ans ou plus';

  @override
  String get statisticsTitle => 'Partager des statistiques d\'utilisation anonymes';

  @override
  String get statisticsBody =>
      'Aide à améliorer Keyzavia : écrans ouverts, thèmes appliqués. Jamais ce que tu tapes.';

  @override
  String get statisticsMinor =>
      'Aucune statistique d\'utilisation n\'est collectée pour les moins de 18 ans.';

  @override
  String get enableTitle => 'Active Keyzavia';

  @override
  String get enableBody => 'Android te demande de le faire toi-même, dans ses paramètres :';

  @override
  String get enableStep1 => 'Touche « Ouvrir les paramètres ».';

  @override
  String get enableStep2 => 'Active Keyzavia.';

  @override
  String get enableStep3 => 'Confirme les messages d\'Android.';

  @override
  String get enableStep4 => 'Reviens ici avec le bouton Retour.';

  @override
  String get enableAction => 'Ouvrir les paramètres';

  @override
  String get enableDone => 'Keyzavia est activé';

  @override
  String get selectTitle => 'Choisis Keyzavia';

  @override
  String get selectBody =>
      'Dans la liste qui s\'ouvre, touche Keyzavia : il devient le clavier avec lequel tu écris.';

  @override
  String get selectAction => 'Choisir le clavier';

  @override
  String get selectDone => 'Keyzavia est ton clavier';

  @override
  String get themeTitle => 'Choisis ton premier thème';

  @override
  String get themeBody => 'Gratuits et inclus. Beaucoup d\'autres t\'attendent dans Explorer.';

  @override
  String get themeAutomatic => 'Automatique';

  @override
  String get themeAutomaticHint => 'Clair ou sombre, comme ton téléphone';

  @override
  String get themeApply => 'Appliquer ce thème';

  @override
  String get themeApplied => 'Thème appliqué';

  @override
  String get tryTitle => 'Essaie ton clavier';

  @override
  String get tryHint => 'Écris un message ici…';

  @override
  String get tryNotSelected => 'Keyzavia n\'est pas encore le clavier utilisé.';

  @override
  String get doneTitle => 'Tout est prêt !';

  @override
  String get doneBody => 'Modifie les réglages du clavier quand tu veux dans Profil › Clavier.';

  @override
  String get doneAction => 'Découvrir Keyzavia';

  @override
  String get keyboardTitle => 'Clavier';

  @override
  String get keyboardSubtitle => 'Langues, taille, son, suggestions';

  @override
  String get keyboardReady => 'Keyzavia est ton clavier';

  @override
  String get keyboardDisabled => 'Keyzavia est désactivé';

  @override
  String get keyboardNotSelected => 'Keyzavia n\'est pas le clavier utilisé';

  @override
  String get homeKeyboardBanner =>
      'Termine la configuration de Keyzavia pour écrire avec tes thèmes.';

  @override
  String get homeKeyboardAction => 'Configurer';

  @override
  String get languagesSection => 'Langues';

  @override
  String get languagesHint =>
      'Passe de l\'une à l\'autre avec le bouton de langue au-dessus des touches.';

  @override
  String get sizeSection => 'Taille';

  @override
  String keyHeight(int percent) {
    return 'Hauteur des touches : $percent %';
  }

  @override
  String get typingSection => 'Saisie';

  @override
  String get suggestionsTitle => 'Suggestions';

  @override
  String get autocorrectTitle => 'Correction automatique';

  @override
  String get autoCapitalizeTitle => 'Majuscule automatique';

  @override
  String get doubleSpaceTitle => 'Double espace pour un point';

  @override
  String get feedbackSection => 'Son et vibration';

  @override
  String get soundTitle => 'Son des touches';

  @override
  String get volumeLabel => 'Volume';

  @override
  String get vibrationTitle => 'Vibration';

  @override
  String get intensityLabel => 'Intensité';

  @override
  String get learningSection => 'Mots appris';

  @override
  String get learningTitle => 'Apprendre de nouveaux mots';

  @override
  String get learningBody =>
      'Les mots que tu gardes malgré une correction. Enregistrés seulement sur ce téléphone.';

  @override
  String get forgetWords => 'Effacer les mots appris et les récents';

  @override
  String get forgetWordsConfirm =>
      'Effacer les mots appris et les emojis et stickers récents ? C\'est définitif.';

  @override
  String get forgetWordsAction => 'Effacer';

  @override
  String get forgetWordsDone => 'Mots appris et récents effacés';

  @override
  String get tryField => 'Essaie le clavier ici';

  @override
  String get includedThemes => 'Thèmes inclus';

  @override
  String get privacyScreenTitle => 'Confidentialité';

  @override
  String get privacySubtitle => 'Âge, statistiques, mots appris';

  @override
  String get statisticsSection => 'Statistiques';

  @override
  String get supportTitle => 'Aide';

  @override
  String get supportSubtitle => 'Questions fréquentes';

  @override
  String get faqEnableQ => 'Comment activer Keyzavia ?';

  @override
  String get faqEnableA =>
      'Ouvre Profil › Clavier et suis les deux étapes : active Keyzavia dans les paramètres d\'Android, puis choisis-le comme clavier.';

  @override
  String get faqWarningQ => 'Pourquoi Android affiche-t-il un avertissement ?';

  @override
  String get faqWarningA =>
      'Android affiche le même avertissement pour chaque clavier ajouté, car un clavier pourrait techniquement lire ce que tu tapes. Keyzavia ne garde rien et n\'envoie rien : les suggestions sont calculées sur ton téléphone.';

  @override
  String get faqPrivacyQ => 'Keyzavia lit-il mes messages ou mes mots de passe ?';

  @override
  String get faqPrivacyA =>
      'Non. Le clavier ne voit que le champ dans lequel tu écris. Il n\'enregistre jamais tes messages, tes mots de passe ni ton presse-papiers, et n\'envoie jamais ce que tu tapes sur Internet. Dans les champs de mot de passe, il ne propose rien et n\'apprend rien.';

  @override
  String get faqSwitchQ => 'Comment revenir à un autre clavier ?';

  @override
  String get faqSwitchA =>
      'Appuie longuement sur la barre d\'espace pour ouvrir la liste des claviers d\'Android, puis choisis un autre clavier.';

  @override
  String get faqLanguageQ => 'Comment changer de langue ?';

  @override
  String get faqLanguageA =>
      'Touche le bouton de langue dans la barre au-dessus des touches. Choisis les langues que tu utilises dans Profil › Clavier.';

  @override
  String get faqWordsQ => 'Puis-je effacer les mots appris par Keyzavia ?';

  @override
  String get faqWordsA =>
      'Oui, dans Profil › Clavier › Effacer les mots appris et les récents. Ils sont enregistrés seulement sur ce téléphone, comme les emojis et stickers récents.';

  @override
  String get faqOfflineQ => 'Keyzavia fonctionne-t-il sans Internet ?';

  @override
  String get faqOfflineA =>
      'Oui. La saisie, les suggestions et les thèmes déjà sur ton téléphone fonctionnent sans Internet. Une connexion n\'est utile que pour télécharger de nouveaux thèmes.';

  @override
  String get aboutTitle => 'À propos';

  @override
  String get aboutSubtitle => 'Version et licences';

  @override
  String aboutVersion(String version) {
    return 'Version $version';
  }

  @override
  String get aboutOriginal =>
      'Le logo, les thèmes, les stickers et les sons sont des créations originales de Keyzavia.';

  @override
  String get aboutLicenses => 'Licences open source';

  @override
  String get premium => 'Premium';

  @override
  String get free => 'Gratuit';

  @override
  String get seeAll => 'Tout voir';

  @override
  String get catalogUnavailable => 'Catalogue indisponible';

  @override
  String get catalogUnavailableHint =>
      'Vérifie ta connexion. Les thèmes déjà sur ton téléphone restent utilisables.';

  @override
  String get retry => 'Réessayer';

  @override
  String catalogOffline(String date) {
    return 'Hors ligne · catalogue du $date';
  }

  @override
  String sizeKb(String size) {
    return '$size Ko';
  }

  @override
  String sizeMb(String size) {
    return '$size Mo';
  }

  @override
  String get searchHint => 'Rechercher un thème';

  @override
  String get popularCategories => 'Catégories populaires';

  @override
  String get sortTrending => 'Tendances';

  @override
  String get sortNewest => 'Nouveautés';

  @override
  String get sortPopular => 'Les plus populaires';

  @override
  String get freeThemes => 'Thèmes gratuits';

  @override
  String get premiumThemes => 'Collection premium';

  @override
  String get studioTitle => 'Crée ton propre thème';

  @override
  String get studioText => 'Ta photo, tes couleurs, ton style.';

  @override
  String get clearSearch => 'Effacer la recherche';

  @override
  String get allCategories => 'Toutes';

  @override
  String get filterAll => 'Tous';

  @override
  String get sortBy => 'Trier';

  @override
  String get noResults => 'Aucun thème trouvé';

  @override
  String get noResultsHint => 'Essaie un autre mot ou retire un filtre.';

  @override
  String get resetFilters => 'Réinitialiser les filtres';

  @override
  String themeCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count thèmes',
      one: '1 thème',
    );
    return '$_temp0';
  }

  @override
  String get themeUnavailable => 'Ce thème n\'est plus disponible';

  @override
  String get collectionUnavailable => 'Cette collection n\'est plus disponible';

  @override
  String get addFavorite => 'Ajouter aux favoris';

  @override
  String get removeFavorite => 'Retirer des favoris';

  @override
  String themePreview(String name) {
    return 'Aperçu de $name';
  }

  @override
  String downloadCount(int count) {
    final intl.NumberFormat countNumberFormat = intl.NumberFormat.decimalPattern(localeName);
    final String countString = countNumberFormat.format(count);

    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$countString téléchargements',
      one: '1 téléchargement',
      zero: 'Pas encore téléchargé',
    );
    return '$_temp0';
  }

  @override
  String themeVersion(int version) {
    return 'Version $version';
  }

  @override
  String get premiumIncluded => 'Inclus dans Keyzavia Plus';

  @override
  String notEnoughSpace(String size) {
    return 'Espace insuffisant : libère $size sur ton téléphone.';
  }

  @override
  String get corruptedFile => 'Un fichier reçu était abîmé. Réessaie.';

  @override
  String get offlineDownload => 'Pas de connexion. Réessaie une fois en ligne.';

  @override
  String downloading(int percent) {
    return 'Téléchargement… $percent %';
  }

  @override
  String get downloadAndApply => 'Télécharger et appliquer';

  @override
  String get updateTheme => 'Mettre à jour';

  @override
  String get themeInUse => 'Utilisé par le clavier';

  @override
  String get onMyPhone => 'Sur mon téléphone';

  @override
  String get favorites => 'Favoris';

  @override
  String deleteThemeConfirm(String name) {
    return 'Supprimer « $name » de ton téléphone ? Tu pourras le télécharger à nouveau.';
  }

  @override
  String get delete => 'Supprimer';

  @override
  String get themeDeleted => 'Thème supprimé';

  @override
  String get downloadedThemes => 'Téléchargés';

  @override
  String get downloadedEmpty =>
      'Les thèmes que tu télécharges depuis Explorer apparaissent ici et fonctionnent sans Internet.';

  @override
  String storageUsed(String size) {
    return 'Espace utilisé : $size';
  }

  @override
  String get favoritesEmpty => 'Aucun favori';

  @override
  String get favoritesEmptyHint => 'Touche le cœur d\'un thème pour le retrouver ici.';

  @override
  String get contentUnavailable => 'Ce contenu n\'est plus disponible';

  @override
  String get contentSection => 'Emojis, stickers, polices et sons';

  @override
  String get download => 'Télécharger';

  @override
  String get emojisTitle => 'Emojis';

  @override
  String get emojisSubtitle => 'Favoris affichés en premier dans le clavier';

  @override
  String get emojisHint =>
      'Touche un emoji pour l’ajouter aux favoris du clavier ; appui long pour les teintes de peau.';

  @override
  String get emojiSearchHint => 'Rechercher un emoji';

  @override
  String get emojiNoResults => 'Aucun emoji trouvé';

  @override
  String get emojiFavoritesEmpty => 'Tes emojis favoris apparaîtront ici et dans le clavier.';

  @override
  String get emojiGroupSmileys => 'Visages et émotions';

  @override
  String get emojiGroupPeople => 'Personnes';

  @override
  String get emojiGroupAnimals => 'Animaux et nature';

  @override
  String get emojiGroupFood => 'Nourriture et boissons';

  @override
  String get emojiGroupTravel => 'Voyages et lieux';

  @override
  String get emojiGroupActivities => 'Activités';

  @override
  String get emojiGroupObjects => 'Objets';

  @override
  String get emojiGroupSymbols => 'Symboles';

  @override
  String get emojiGroupFlags => 'Drapeaux';

  @override
  String get emojiSkinTones => 'Teintes de peau';

  @override
  String get stickersTitle => 'Stickers';

  @override
  String get stickersSubtitle => 'Des packs à envoyer dans tes conversations';

  @override
  String get stickersHint =>
      'Les packs téléchargés sont dans le clavier et fonctionnent sans Internet.';

  @override
  String get stickersEmpty => 'Aucun pack de stickers pour l\'instant';

  @override
  String stickerCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count stickers',
      one: '1 sticker',
    );
    return '$_temp0';
  }

  @override
  String get stickerPackHint => 'Touche un sticker pour l\'ajouter aux favoris du clavier.';

  @override
  String get stickerPackDownloadHint =>
      'Télécharge le pack pour voir tous ses stickers et les envoyer depuis le clavier.';

  @override
  String get stickerPackDownloaded => 'Pack téléchargé : retrouve-le dans le clavier';

  @override
  String deletePackConfirm(String name) {
    return 'Supprimer « $name » de ton téléphone ? Ses stickers quittent le clavier ; tu pourras le télécharger à nouveau.';
  }

  @override
  String get packDeleted => 'Pack supprimé';

  @override
  String get fontsTitle => 'Polices';

  @override
  String get fontsSubtitle => 'Police des touches et texte stylisé';

  @override
  String get keyFontSection => 'Police des touches';

  @override
  String get keyFontHint =>
      'Change l\'apparence des touches de Keyzavia. Les autres applications gardent leur propre police.';

  @override
  String get themeFont => 'Police du thème';

  @override
  String get styledTextSection => 'Texte stylisé';

  @override
  String get styledTextHint =>
      'Avec le bouton Aa du clavier, écris avec des caractères Unicode qui ressemblent à du gras, de l\'italique… Ce sont des caractères, pas une police : certaines applications les affichent en carrés, les lecteurs d\'écran peuvent mal les lire, et ils ne sont jamais proposés dans les champs de mot de passe.';

  @override
  String get styleBold => 'Gras';

  @override
  String get styleItalic => 'Italique';

  @override
  String get styleScript => 'Calligraphie';

  @override
  String get styleCircled => 'Bulles';

  @override
  String get styleMono => 'Machine à écrire';

  @override
  String get styleDouble => 'Contour';

  @override
  String get soundsTitle => 'Sons';

  @override
  String get soundsSubtitle => 'Effets sonores des touches';

  @override
  String get themeSound => 'Son du thème';

  @override
  String playSound(String name) {
    return 'Écouter $name';
  }

  @override
  String get studioIntroTitle => 'Crée ton propre clavier';

  @override
  String get studioIntro =>
      'À partir d\'une photo, d\'une couleur ou d\'un dégradé. Tes photos restent sur ton téléphone.';

  @override
  String get studioCreate => 'Créer un thème';

  @override
  String studioCount(int count, int limit) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'thèmes créés',
      one: 'thème créé',
    );
    return '$count $_temp0 sur $limit avec la version gratuite';
  }

  @override
  String get studioLimitTitle => 'Limite atteinte';

  @override
  String studioLimitMessage(int limit) {
    return 'La version gratuite permet de créer $limit thèmes. Supprimes-en un pour en créer un autre. Keyzavia Plus permet d\'en créer sans limite.';
  }

  @override
  String get studioNewTheme => 'Nouveau thème';

  @override
  String studioDefaultName(int number) {
    return 'Mon thème $number';
  }

  @override
  String get studioMyCreations => 'Mes créations';

  @override
  String get studioBackground => 'Fond';

  @override
  String get studioColors => 'Couleurs';

  @override
  String get studioKeys => 'Touches';

  @override
  String get studioFont => 'Police';

  @override
  String get studioSound => 'Sons et vibrations';

  @override
  String get studioPhoto => 'Photo';

  @override
  String get studioColor => 'Couleur';

  @override
  String get studioGradient => 'Dégradé';

  @override
  String get studioChoosePhoto => 'Choisir une photo';

  @override
  String get studioChangePhoto => 'Changer de photo';

  @override
  String get studioReframe => 'Recadrer';

  @override
  String get studioReframeHint =>
      'Déplace la photo et agrandis-la avec deux doigts : le cadre montre ce que le clavier affichera.';

  @override
  String get studioPhotoPrivate =>
      'Ta photo reste sur ton téléphone : elle n\'est envoyée nulle part.';

  @override
  String get studioPhotoUnreadable => 'Impossible de lire cette photo. Choisis-en une autre.';

  @override
  String get studioBrightness => 'Luminosité';

  @override
  String studioGradientColor(int number) {
    return 'Couleur $number';
  }

  @override
  String get studioAddColor => 'Ajouter une couleur';

  @override
  String get studioLinear => 'Linéaire';

  @override
  String get studioRadial => 'Circulaire';

  @override
  String get studioAngle => 'Orientation';

  @override
  String get studioKeyColor => 'Touches';

  @override
  String get studioTextColor => 'Lettres';

  @override
  String get studioSpecialKeyColor => 'Touches spéciales';

  @override
  String get studioAccentColor => 'Accent';

  @override
  String get studioShape => 'Forme des touches';

  @override
  String get shapeRounded => 'Arrondie';

  @override
  String get shapeSquare => 'Carrée';

  @override
  String get shapePill => 'Pilule';

  @override
  String get shapeSoft => 'Douce';

  @override
  String get shapeCircle => 'Ronde';

  @override
  String get shapeOutline => 'Contour';

  @override
  String get shapeUnderline => 'Soulignée';

  @override
  String get shapeBubble => 'Bulle';

  @override
  String get studioTransparency => 'Transparence des touches';

  @override
  String get studioBorder => 'Bordure';

  @override
  String get studioBorderColor => 'Couleur de la bordure';

  @override
  String get studioNone => 'Aucune';

  @override
  String get studioShadow => 'Ombre';

  @override
  String get studioEffect => 'Effet à l\'appui';

  @override
  String get effectPop => 'Rebond';

  @override
  String get effectGlow => 'Halo';

  @override
  String get effectRipple => 'Onde';

  @override
  String get studioNoSound => 'Aucun son';

  @override
  String get studioVolume => 'Volume';

  @override
  String get studioVibration => 'Vibration';

  @override
  String get studioVibrationStrength => 'Intensité de la vibration';

  @override
  String get studioTryKeys => 'Touche les lettres pour essayer ton clavier';

  @override
  String get studioSave => 'Enregistrer';

  @override
  String get studioApply => 'Appliquer';

  @override
  String get studioApplied => 'Appliqué';

  @override
  String get studioName => 'Nom du thème';

  @override
  String get studioSaved => 'Thème enregistré';

  @override
  String get studioApplyNow => 'Veux-tu utiliser ce thème dans le clavier maintenant ?';

  @override
  String get studioDiscardTitle => 'Quitter sans enregistrer ?';

  @override
  String get studioDiscardMessage => 'Tes modifications seront perdues.';

  @override
  String get studioKeepEditing => 'Continuer';

  @override
  String get studioDiscard => 'Quitter';

  @override
  String studioDeleteConfirm(String name) {
    return 'Supprimer « $name » ? Le thème et sa photo seront effacés de ton téléphone.';
  }

  @override
  String colorNumber(int number, int total) {
    return 'Couleur $number sur $total';
  }

  @override
  String get studioFontOverridden =>
      'La police choisie dans Polices remplace celle du thème dans le clavier.';

  @override
  String get studioUseThemeFont => 'Utiliser la police du thème';

  @override
  String get studioSoundOverridden =>
      'Le son choisi dans Sons remplace celui du thème dans le clavier.';

  @override
  String get studioUseThemeSound => 'Utiliser le son du thème';

  @override
  String buyFor(String price) {
    return 'Acheter · $price';
  }

  @override
  String productPrice(String name, String price) {
    return '$name · $price';
  }

  @override
  String get notForSale => 'Pas en vente pour le moment.';

  @override
  String get simulatedPurchase => 'Achat simulé : aucun paiement réel.';

  @override
  String get simulatePurchaseTitle => 'Simuler cet achat ?';

  @override
  String get simulateAction => 'Simuler';

  @override
  String get purchaseDone => 'Achat confirmé, profite-en !';

  @override
  String get purchasePending =>
      'Paiement en attente : le contenu se débloque dès que Google Play le confirme.';

  @override
  String get purchaseFailed =>
      'L’achat n’a pas pu être confirmé. Réessaie, ou restaure tes achats dans Mes achats.';

  @override
  String get bought => 'Acheté';

  @override
  String get watchVideo => 'Regarder une vidéo · gratuit 24 h';

  @override
  String videosLeft(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Encore $count vidéos aujourd’hui',
      one: 'Encore 1 vidéo aujourd’hui',
      zero: 'Plus de vidéo aujourd’hui',
    );
    return '$_temp0';
  }

  @override
  String unlockedUntil(String time) {
    return 'Débloqué jusqu’à $time';
  }

  @override
  String get rewardWaiting => 'Vidéo vue. Le thème se débloque dans un instant.';

  @override
  String get rewardNotWatched => 'Regarde la vidéo jusqu’au bout pour débloquer le thème.';

  @override
  String get rewardUnavailable => 'Aucune vidéo disponible pour le moment. Réessaie plus tard.';

  @override
  String themeEnded(String theme) {
    return '« $theme » n\'est plus inclus : le clavier reprend ton dernier thème gratuit.';
  }

  @override
  String get purchasesTitle => 'Mes achats';

  @override
  String get purchasesSubtitle => 'Restaurer, supprimer les publicités';

  @override
  String get purchasesEmpty => 'Aucun achat pour l’instant.';

  @override
  String get restorePurchases => 'Restaurer mes achats';

  @override
  String get restoreHint =>
      'Nouveau téléphone ou réinstallation : tes achats Google Play reviennent.';

  @override
  String restoredCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count achats restaurés',
      one: '1 achat restauré',
      zero: 'Aucun achat à restaurer',
    );
    return '$_temp0';
  }

  @override
  String get removeAdsTitle => 'Supprimer les publicités pour toujours';

  @override
  String get removeAdsHint =>
      'Un seul achat, plus aucune publicité dans l’app. Les thèmes premium restent à part.';

  @override
  String get adsRemoved => 'Sans publicité : merci pour ton soutien !';

  @override
  String get rewardsActive => 'Débloqués par une vidéo';

  @override
  String get purchaseRefunded => 'Remboursé';

  @override
  String get purchaseCancelled => 'Annulé';

  @override
  String get simulated => 'Simulé';

  @override
  String get adLabel => 'Publicité';

  @override
  String get adChoices => 'Choix publicitaires';

  @override
  String get adChoicesSubtitle => 'Modifier ton consentement aux publicités';

  @override
  String get plusTitle => 'Keyzavia Plus';

  @override
  String get plusTagline => 'Tout Keyzavia, sans publicité.';

  @override
  String get plusSubtitle => 'Tes avantages et ton abonnement';

  @override
  String get plusActive => 'Keyzavia Plus est actif';

  @override
  String get plusDiscover => 'Découvrir Keyzavia Plus';

  @override
  String get plusBenefitThemes => 'Tous les thèmes premium inclus';

  @override
  String get plusBenefitFonts => 'Toutes les polices incluses';

  @override
  String get plusBenefitStickers => 'Les packs de stickers premium';

  @override
  String get plusBenefitSounds => 'Les sons de touches avancés';

  @override
  String get plusBenefitNoAds => 'Aucune publicité';

  @override
  String get plusBenefitStudio => 'Le Studio sans limite : thèmes, dégradés, formes et effets';

  @override
  String get plusBenefitNew => 'Les nouveautés incluses dès leur sortie';

  @override
  String plusPerMonth(String price) {
    return '$price / mois';
  }

  @override
  String get plusSubscribe => 'S\'abonner';

  @override
  String get plusTerms =>
      'Abonnement mensuel renouvelé automatiquement au prix indiqué, payé avec ton compte Google Play. Tu peux l\'annuler à tout moment dans Google Play : Keyzavia Plus reste actif jusqu\'à la fin du mois payé. Tes achats définitifs restent à toi, avec ou sans abonnement.';

  @override
  String plusRenews(String date) {
    return 'Se renouvelle le $date.';
  }

  @override
  String plusEnds(String date) {
    return 'Annulé : actif jusqu\'au $date.';
  }

  @override
  String plusGrace(String date) {
    return 'Le dernier paiement a échoué. Mets à jour ton moyen de paiement dans Google Play avant le $date pour garder Keyzavia Plus.';
  }

  @override
  String get plusOnHold =>
      'Suspendu : le paiement n\'a pas abouti. Mets à jour ton moyen de paiement dans Google Play pour le réactiver.';

  @override
  String get plusPending =>
      'Paiement en attente : Keyzavia Plus s\'activera dès qu\'il sera confirmé.';

  @override
  String get plusUnavailable => 'L\'abonnement n\'est pas disponible pour le moment.';

  @override
  String get plusManage => 'Gérer mon abonnement';

  @override
  String get plusManageFailed => 'Impossible d\'ouvrir Google Play.';

  @override
  String get premiumContentEnded =>
      'Ta police ou ton son premium n\'est plus inclus : le clavier reprend celui par défaut.';

  @override
  String get simTitle => 'Simulation Google Play (développement)';

  @override
  String get simNextPayment => 'Prochain paiement';

  @override
  String simPayment(String payment) {
    String _temp0 = intl.Intl.selectLogic(
      payment,
      {
        'pending': 'En attente',
        'declined': 'Refusé',
        'other': 'Accepté',
      },
    );
    return '$_temp0';
  }

  @override
  String simEvent(String event) {
    String _temp0 = intl.Intl.selectLogic(
      event,
      {
        'renew': 'Renouveler',
        'payment_declined': 'Paiement refusé',
        'hold': 'Suspendre',
        'recover': 'Rétablir',
        'cancel': 'Annuler',
        'restart': 'Réactiver',
        'expire': 'Expirer',
        'pay': 'Payer',
        'abandon': 'Abandonner',
        'refund': 'Rembourser',
        'revoke': 'Révoquer',
        'other': '$event',
      },
    );
    return '$_temp0';
  }

  @override
  String get simInvalid => 'Impossible dans l\'état actuel de l\'abonnement.';

  @override
  String get accountTitle => 'Compte';

  @override
  String get accountSubtitle => 'Facultatif : garde tes favoris et réglages';

  @override
  String get accountIntro =>
      'Aucun compte n\'est nécessaire pour utiliser Keyzavia. Avec un compte, tes thèmes favoris et tes réglages du clavier sont enregistrés, et tu les retrouves sur un nouveau téléphone.';

  @override
  String get accountEmail => 'Adresse e-mail';

  @override
  String get accountSendCode => 'Recevoir un code';

  @override
  String accountCodeSent(String email) {
    return 'Nous avons envoyé un code à 6 chiffres à $email. Il est valable 10 minutes.';
  }

  @override
  String get accountExisting =>
      'Cette adresse a déjà un compte Keyzavia : le code t\'y connecte, et tes favoris y sont ajoutés.';

  @override
  String get accountCode => 'Code';

  @override
  String get accountConfirm => 'Valider';

  @override
  String get accountResend => 'Renvoyer un code';

  @override
  String get accountOtherEmail => 'Changer d\'adresse';

  @override
  String get accountInvalidEmail => 'Cette adresse e-mail n\'est pas valide.';

  @override
  String get accountTooSoon => 'Attends une minute avant de demander un nouveau code.';

  @override
  String get accountWrongCode => 'Ce code est faux ou a expiré.';

  @override
  String get accountReady => 'C\'est fait : ton compte est prêt.';

  @override
  String accountSignedIn(String email) {
    return 'Compte connecté : $email';
  }

  @override
  String get accountSignedInBody =>
      'Tes thèmes favoris et tes réglages du clavier sont enregistrés avec ton compte.';

  @override
  String get accountSignOut => 'Se déconnecter';

  @override
  String get accountSignOutBody =>
      'Tes thèmes favoris restent avec ton compte et quittent ce téléphone. Tes réglages du clavier restent sur ce téléphone.';

  @override
  String get accountSignedOut => 'Déconnexion effectuée.';

  @override
  String get accountDelete => 'Supprimer mon compte';

  @override
  String get accountDeleteData => 'Supprimer mes données';

  @override
  String get accountDeleteSubtitle =>
      'Favoris, réglages, consentements et statistiques gardés par Keyzavia';

  @override
  String get accountDeleteTitle => 'Tout supprimer ?';

  @override
  String get accountDeleteBody =>
      'Tes favoris, réglages, consentements et statistiques sont effacés du serveur de Keyzavia. C\'est définitif. Tes achats restent liés à ton compte Google Play. Un abonnement Keyzavia Plus n\'est pas résilié : résilie-le dans Google Play.';

  @override
  String get accountDeleteAction => 'Supprimer';

  @override
  String get accountDeleted => 'Tes données ont été supprimées.';

  @override
  String get privacyPolicy => 'Politique de confidentialité';

  @override
  String get privacyPolicySubtitle => 'Ce que Keyzavia collecte, pourquoi, et tes droits';

  @override
  String get privacyPolicyFailed => 'Aucun navigateur n\'a pu ouvrir la page.';

  @override
  String get inboxTitle => 'Nouveautés';

  @override
  String get inboxEmpty => 'Rien de neuf pour l\'instant.';

  @override
  String get inboxAlerts => 'Me prévenir des nouveautés';

  @override
  String inboxAlertsBody(int hours) {
    return 'Une notification quand Keyzavia publie une nouveauté, vérifiée environ toutes les $hours heures.';
  }

  @override
  String get inboxAlertsDenied =>
      'Les notifications de Keyzavia sont désactivées dans les réglages d\'Android.';

  @override
  String get inboxOpenSettings => 'Réglages';
}
