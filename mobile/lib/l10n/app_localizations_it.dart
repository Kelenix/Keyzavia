// ignore: unused_import
import 'package:intl/intl.dart' as intl;
import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for Italian (`it`).
class AppLocalizationsIt extends AppLocalizations {
  AppLocalizationsIt([String locale = 'it']) : super(locale);

  @override
  String get appName => 'Keyzavia';

  @override
  String get slogan => 'La tua tastiera. Il tuo stile.';

  @override
  String get navHome => 'Home';

  @override
  String get navExplore => 'Esplora';

  @override
  String get navCreate => 'Crea';

  @override
  String get navMyThemes => 'I miei temi';

  @override
  String get navProfile => 'Profilo';

  @override
  String get emptyTitle => 'Ancora niente qui';

  @override
  String get errorGeneric => 'Si è verificato un problema. Riprova.';

  @override
  String get actionContinue => 'Continua';

  @override
  String get actionLater => 'Più tardi';

  @override
  String get actionCancel => 'Annulla';

  @override
  String onboardingStep(int step, int total) {
    return 'Passo $step di $total';
  }

  @override
  String get welcomeTitle => 'Benvenuto su Keyzavia';

  @override
  String get welcomeBody =>
      'Una tastiera che ti somiglia: temi, colori e font per tutti i tuoi messaggi.';

  @override
  String get welcomeAction => 'Inizia';

  @override
  String get privacyTitle => 'Prima di tutto la tua privacy';

  @override
  String get privacyPromiseLocal => 'Ciò che scrivi resta sul tuo telefono.';

  @override
  String get privacyPromiseNothingKept =>
      'Nessun messaggio, password o appunto viene mai registrato.';

  @override
  String get privacyPromiseOffline =>
      'I suggerimenti sono calcolati sul tuo telefono, senza Internet.';

  @override
  String get privacyAndroidWarning =>
      'Quando attivi Keyzavia, Android mostra lo stesso avviso previsto per ogni tastiera: una tastiera potrebbe raccogliere ciò che scrivi. Keyzavia non lo fa.';

  @override
  String get ageQuestion => 'Quanti anni hai?';

  @override
  String get ageMinor => 'Meno di 18 anni';

  @override
  String get ageAdult => '18 anni o più';

  @override
  String get statisticsTitle => 'Condividi statistiche di utilizzo anonime';

  @override
  String get statisticsBody =>
      'Aiuta a migliorare Keyzavia: schermate aperte, temi applicati. Mai ciò che scrivi.';

  @override
  String get statisticsMinor =>
      'Per chi ha meno di 18 anni non viene raccolta alcuna statistica di utilizzo.';

  @override
  String get enableTitle => 'Attiva Keyzavia';

  @override
  String get enableBody => 'Android ti chiede di farlo tu stesso, nelle sue impostazioni:';

  @override
  String get enableStep1 => 'Tocca «Apri le impostazioni».';

  @override
  String get enableStep2 => 'Attiva Keyzavia.';

  @override
  String get enableStep3 => 'Conferma i messaggi di Android.';

  @override
  String get enableStep4 => 'Torna qui con il tasto Indietro.';

  @override
  String get enableAction => 'Apri le impostazioni';

  @override
  String get enableDone => 'Keyzavia è attivata';

  @override
  String get selectTitle => 'Scegli Keyzavia';

  @override
  String get selectBody =>
      'Nell\'elenco che si apre, tocca Keyzavia: diventa la tastiera con cui scrivi.';

  @override
  String get selectAction => 'Scegli la tastiera';

  @override
  String get selectDone => 'Keyzavia è la tua tastiera';

  @override
  String get themeTitle => 'Scegli il tuo primo tema';

  @override
  String get themeBody => 'Gratuiti e inclusi. Molti altri ti aspettano in Esplora.';

  @override
  String get themeAutomatic => 'Automatico';

  @override
  String get themeAutomaticHint => 'Chiaro o scuro, come il tuo telefono';

  @override
  String get themeApply => 'Applica questo tema';

  @override
  String get themeApplied => 'Tema applicato';

  @override
  String get tryTitle => 'Prova la tua tastiera';

  @override
  String get tryHint => 'Scrivi un messaggio qui…';

  @override
  String get tryNotSelected => 'Keyzavia non è ancora la tastiera in uso.';

  @override
  String get doneTitle => 'È tutto pronto!';

  @override
  String get doneBody =>
      'Modifica le impostazioni della tastiera quando vuoi in Profilo › Tastiera.';

  @override
  String get doneAction => 'Scopri Keyzavia';

  @override
  String get keyboardTitle => 'Tastiera';

  @override
  String get keyboardSubtitle => 'Lingue, dimensioni, suono, suggerimenti';

  @override
  String get keyboardReady => 'Keyzavia è la tua tastiera';

  @override
  String get keyboardDisabled => 'Keyzavia è disattivata';

  @override
  String get keyboardNotSelected => 'Keyzavia non è la tastiera in uso';

  @override
  String get homeKeyboardBanner =>
      'Completa la configurazione di Keyzavia per scrivere con i tuoi temi.';

  @override
  String get homeKeyboardAction => 'Configura';

  @override
  String get languagesSection => 'Lingue';

  @override
  String get languagesHint => 'Passa dall\'una all\'altra con il tasto lingua sopra i tasti.';

  @override
  String get sizeSection => 'Dimensioni';

  @override
  String keyHeight(int percent) {
    return 'Altezza dei tasti: $percent %';
  }

  @override
  String get typingSection => 'Digitazione';

  @override
  String get suggestionsTitle => 'Suggerimenti';

  @override
  String get autocorrectTitle => 'Correzione automatica';

  @override
  String get autoCapitalizeTitle => 'Maiuscole automatiche';

  @override
  String get doubleSpaceTitle => 'Doppio spazio per il punto';

  @override
  String get feedbackSection => 'Suono e vibrazione';

  @override
  String get soundTitle => 'Suono dei tasti';

  @override
  String get volumeLabel => 'Volume';

  @override
  String get vibrationTitle => 'Vibrazione';

  @override
  String get intensityLabel => 'Intensità';

  @override
  String get learningSection => 'Parole apprese';

  @override
  String get learningTitle => 'Impara nuove parole';

  @override
  String get learningBody =>
      'Le parole che mantieni nonostante una correzione. Salvate solo su questo telefono.';

  @override
  String get forgetWords => 'Cancella parole apprese e recenti';

  @override
  String get forgetWordsConfirm =>
      'Cancellare le parole apprese e le emoji e gli sticker recenti? L\'operazione è definitiva.';

  @override
  String get forgetWordsAction => 'Cancella';

  @override
  String get forgetWordsDone => 'Parole apprese e recenti cancellate';

  @override
  String get tryField => 'Prova la tastiera qui';

  @override
  String get includedThemes => 'Temi inclusi';

  @override
  String get privacyScreenTitle => 'Privacy';

  @override
  String get privacySubtitle => 'Età, statistiche, parole apprese';

  @override
  String get statisticsSection => 'Statistiche';

  @override
  String get supportTitle => 'Aiuto';

  @override
  String get supportSubtitle => 'Domande frequenti';

  @override
  String get faqEnableQ => 'Come si attiva Keyzavia?';

  @override
  String get faqEnableA =>
      'Apri Profilo › Tastiera e segui i due passi: attiva Keyzavia nelle impostazioni di Android, poi sceglila come tastiera.';

  @override
  String get faqWarningQ => 'Perché Android mostra un avviso?';

  @override
  String get faqWarningA =>
      'Android mostra lo stesso avviso per ogni tastiera aggiunta, perché una tastiera potrebbe tecnicamente leggere ciò che scrivi. Keyzavia non conserva e non invia nulla: i suggerimenti sono calcolati sul tuo telefono.';

  @override
  String get faqPrivacyQ => 'Keyzavia legge i miei messaggi o le mie password?';

  @override
  String get faqPrivacyA =>
      'No. La tastiera vede solo il campo in cui stai scrivendo. Non salva mai i tuoi messaggi, le password o gli appunti e non invia mai ciò che scrivi su Internet. Nei campi password non suggerisce e non impara nulla.';

  @override
  String get faqSwitchQ => 'Come torno a un\'altra tastiera?';

  @override
  String get faqSwitchA =>
      'Tieni premuta la barra spaziatrice per aprire l\'elenco delle tastiere di Android, poi scegli un\'altra tastiera.';

  @override
  String get faqLanguageQ => 'Come cambio lingua?';

  @override
  String get faqLanguageA =>
      'Tocca il tasto lingua nella barra sopra i tasti. Scegli le lingue che usi in Profilo › Tastiera.';

  @override
  String get faqWordsQ => 'Posso cancellare le parole apprese da Keyzavia?';

  @override
  String get faqWordsA =>
      'Sì, in Profilo › Tastiera › Cancella parole apprese e recenti. Sono salvate solo su questo telefono, come le emoji e gli sticker recenti.';

  @override
  String get faqOfflineQ => 'Keyzavia funziona senza Internet?';

  @override
  String get faqOfflineA =>
      'Sì. La digitazione, i suggerimenti e i temi già presenti sul telefono funzionano senza Internet. La connessione serve solo per scaricare nuovi temi.';

  @override
  String get aboutTitle => 'Informazioni';

  @override
  String get aboutSubtitle => 'Versione e licenze';

  @override
  String aboutVersion(String version) {
    return 'Versione $version';
  }

  @override
  String get aboutOriginal =>
      'Il logo, i temi, gli sticker e i suoni sono creazioni originali di Keyzavia.';

  @override
  String get aboutLicenses => 'Licenze open source';

  @override
  String get premium => 'Premium';

  @override
  String get free => 'Gratis';

  @override
  String get seeAll => 'Vedi tutti';

  @override
  String get catalogUnavailable => 'Catalogo non disponibile';

  @override
  String get catalogUnavailableHint =>
      'Controlla la connessione. I temi già sul telefono restano utilizzabili.';

  @override
  String get retry => 'Riprova';

  @override
  String catalogOffline(String date) {
    return 'Offline · catalogo del $date';
  }

  @override
  String sizeKb(String size) {
    return '$size KB';
  }

  @override
  String sizeMb(String size) {
    return '$size MB';
  }

  @override
  String get searchHint => 'Cerca un tema';

  @override
  String get popularCategories => 'Categorie popolari';

  @override
  String get sortTrending => 'Di tendenza';

  @override
  String get sortNewest => 'Novità';

  @override
  String get sortPopular => 'I più popolari';

  @override
  String get freeThemes => 'Temi gratuiti';

  @override
  String get premiumThemes => 'Collezione premium';

  @override
  String get studioTitle => 'Crea il tuo tema';

  @override
  String get studioText => 'La tua foto, i tuoi colori, il tuo stile.';

  @override
  String get clearSearch => 'Cancella la ricerca';

  @override
  String get allCategories => 'Tutte';

  @override
  String get filterAll => 'Tutti';

  @override
  String get sortBy => 'Ordina';

  @override
  String get noResults => 'Nessun tema trovato';

  @override
  String get noResultsHint => 'Prova un\'altra parola o togli un filtro.';

  @override
  String get resetFilters => 'Reimposta i filtri';

  @override
  String themeCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count temi',
      one: '1 tema',
    );
    return '$_temp0';
  }

  @override
  String get themeUnavailable => 'Questo tema non è più disponibile';

  @override
  String get collectionUnavailable => 'Questa collezione non è più disponibile';

  @override
  String get addFavorite => 'Aggiungi ai preferiti';

  @override
  String get removeFavorite => 'Rimuovi dai preferiti';

  @override
  String themePreview(String name) {
    return 'Anteprima di $name';
  }

  @override
  String downloadCount(int count) {
    final intl.NumberFormat countNumberFormat = intl.NumberFormat.decimalPattern(localeName);
    final String countString = countNumberFormat.format(count);

    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$countString download',
      one: '1 download',
      zero: 'Non ancora scaricato',
    );
    return '$_temp0';
  }

  @override
  String themeVersion(int version) {
    return 'Versione $version';
  }

  @override
  String get premiumIncluded => 'Incluso in Keyzavia Plus';

  @override
  String notEnoughSpace(String size) {
    return 'Spazio insufficiente: libera $size sul telefono.';
  }

  @override
  String get corruptedFile => 'Un file scaricato era danneggiato. Riprova.';

  @override
  String get offlineDownload => 'Nessuna connessione. Riprova quando sei online.';

  @override
  String downloading(int percent) {
    return 'Download… $percent%';
  }

  @override
  String get downloadAndApply => 'Scarica e applica';

  @override
  String get updateTheme => 'Aggiorna';

  @override
  String get themeInUse => 'In uso sulla tastiera';

  @override
  String get onMyPhone => 'Sul mio telefono';

  @override
  String get favorites => 'Preferiti';

  @override
  String deleteThemeConfirm(String name) {
    return 'Eliminare «$name» dal telefono? Potrai scaricarlo di nuovo.';
  }

  @override
  String get delete => 'Elimina';

  @override
  String get themeDeleted => 'Tema eliminato';

  @override
  String get downloadedThemes => 'Scaricati';

  @override
  String get downloadedEmpty => 'I temi che scarichi da Esplora appaiono qui e funzionano offline.';

  @override
  String storageUsed(String size) {
    return 'Spazio usato: $size';
  }

  @override
  String get favoritesEmpty => 'Nessun preferito';

  @override
  String get favoritesEmptyHint => 'Tocca il cuore di un tema per ritrovarlo qui.';

  @override
  String get contentUnavailable => 'Questo contenuto non è più disponibile';

  @override
  String get contentSection => 'Emoji, sticker, caratteri e suoni';

  @override
  String get download => 'Scarica';

  @override
  String get emojisTitle => 'Emoji';

  @override
  String get emojisSubtitle => 'Preferiti mostrati per primi nella tastiera';

  @override
  String get emojisHint =>
      'Tocca un’emoji per aggiungerla ai preferiti della tastiera; tieni premuto per le tonalità della pelle.';

  @override
  String get emojiSearchHint => 'Cerca un\'emoji';

  @override
  String get emojiNoResults => 'Nessuna emoji trovata';

  @override
  String get emojiFavoritesEmpty => 'Le tue emoji preferite appariranno qui e nella tastiera.';

  @override
  String get emojiGroupSmileys => 'Faccine ed emozioni';

  @override
  String get emojiGroupPeople => 'Persone';

  @override
  String get emojiGroupAnimals => 'Animali e natura';

  @override
  String get emojiGroupFood => 'Cibo e bevande';

  @override
  String get emojiGroupTravel => 'Viaggi e luoghi';

  @override
  String get emojiGroupActivities => 'Attività';

  @override
  String get emojiGroupObjects => 'Oggetti';

  @override
  String get emojiGroupSymbols => 'Simboli';

  @override
  String get emojiGroupFlags => 'Bandiere';

  @override
  String get emojiSkinTones => 'Tonalità della pelle';

  @override
  String get stickersTitle => 'Sticker';

  @override
  String get stickersSubtitle => 'Pacchetti da inviare nelle tue conversazioni';

  @override
  String get stickersHint =>
      'I pacchetti scaricati sono nella tastiera e funzionano senza Internet.';

  @override
  String get stickersEmpty => 'Ancora nessun pacchetto di sticker';

  @override
  String stickerCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count sticker',
      one: '1 sticker',
    );
    return '$_temp0';
  }

  @override
  String get stickerPackHint => 'Tocca uno sticker per aggiungerlo ai preferiti della tastiera.';

  @override
  String get stickerPackDownloadHint =>
      'Scarica il pacchetto per vedere tutti i suoi sticker e inviarli dalla tastiera.';

  @override
  String get stickerPackDownloaded => 'Pacchetto scaricato: lo trovi nella tastiera';

  @override
  String deletePackConfirm(String name) {
    return 'Eliminare «$name» dal telefono? I suoi sticker escono dalla tastiera; potrai scaricarlo di nuovo.';
  }

  @override
  String get packDeleted => 'Pacchetto eliminato';

  @override
  String get fontsTitle => 'Caratteri';

  @override
  String get fontsSubtitle => 'Carattere dei tasti e testo stilizzato';

  @override
  String get keyFontSection => 'Carattere dei tasti';

  @override
  String get keyFontHint =>
      'Cambia l\'aspetto dei tasti di Keyzavia. Le altre app mantengono il proprio carattere.';

  @override
  String get themeFont => 'Carattere del tema';

  @override
  String get styledTextSection => 'Testo stilizzato';

  @override
  String get styledTextHint =>
      'Con il tasto Aa della tastiera, scrivi con caratteri Unicode che sembrano grassetto, corsivo… Sono caratteri, non un font: alcune app li mostrano come quadrati, gli screen reader possono leggerli male e non sono mai proposti nei campi password.';

  @override
  String get styleBold => 'Grassetto';

  @override
  String get styleItalic => 'Corsivo';

  @override
  String get styleScript => 'Calligrafico';

  @override
  String get styleCircled => 'Bolle';

  @override
  String get styleMono => 'Macchina da scrivere';

  @override
  String get styleDouble => 'Contorno';

  @override
  String get soundsTitle => 'Suoni';

  @override
  String get soundsSubtitle => 'Effetti sonori dei tasti';

  @override
  String get themeSound => 'Suono del tema';

  @override
  String playSound(String name) {
    return 'Ascolta $name';
  }

  @override
  String get studioIntroTitle => 'Crea la tua tastiera';

  @override
  String get studioIntro =>
      'Da una foto, un colore o una sfumatura. Le tue foto restano sul telefono.';

  @override
  String get studioCreate => 'Crea un tema';

  @override
  String studioCount(int count, int limit) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'temi creati',
      one: 'tema creato',
    );
    return '$count $_temp0 su $limit con la versione gratuita';
  }

  @override
  String get studioLimitTitle => 'Limite raggiunto';

  @override
  String studioLimitMessage(int limit) {
    return 'La versione gratuita permette di creare $limit temi. Eliminane uno per crearne un altro. Keyzavia Plus permette di crearne senza limiti.';
  }

  @override
  String get studioNewTheme => 'Nuovo tema';

  @override
  String studioDefaultName(int number) {
    return 'Il mio tema $number';
  }

  @override
  String get studioMyCreations => 'Le mie creazioni';

  @override
  String get studioBackground => 'Sfondo';

  @override
  String get studioColors => 'Colori';

  @override
  String get studioKeys => 'Tasti';

  @override
  String get studioFont => 'Carattere';

  @override
  String get studioSound => 'Suoni e vibrazione';

  @override
  String get studioPhoto => 'Foto';

  @override
  String get studioColor => 'Colore';

  @override
  String get studioGradient => 'Sfumatura';

  @override
  String get studioChoosePhoto => 'Scegli una foto';

  @override
  String get studioChangePhoto => 'Cambia foto';

  @override
  String get studioReframe => 'Ritaglia';

  @override
  String get studioReframeHint =>
      'Sposta la foto e ingrandiscila con due dita: la cornice mostra ciò che la tastiera visualizzerà.';

  @override
  String get studioPhotoPrivate =>
      'La tua foto resta sul telefono: non viene inviata da nessuna parte.';

  @override
  String get studioPhotoUnreadable => 'Impossibile leggere questa foto. Scegline un\'altra.';

  @override
  String get studioBrightness => 'Luminosità';

  @override
  String studioGradientColor(int number) {
    return 'Colore $number';
  }

  @override
  String get studioAddColor => 'Aggiungi un colore';

  @override
  String get studioLinear => 'Lineare';

  @override
  String get studioRadial => 'Radiale';

  @override
  String get studioAngle => 'Direzione';

  @override
  String get studioKeyColor => 'Tasti';

  @override
  String get studioTextColor => 'Lettere';

  @override
  String get studioSpecialKeyColor => 'Tasti speciali';

  @override
  String get studioAccentColor => 'Accento';

  @override
  String get studioShape => 'Forma dei tasti';

  @override
  String get shapeRounded => 'Arrotondata';

  @override
  String get shapeSquare => 'Quadrata';

  @override
  String get shapePill => 'Pillola';

  @override
  String get shapeSoft => 'Morbida';

  @override
  String get shapeCircle => 'Tonda';

  @override
  String get shapeOutline => 'Contorno';

  @override
  String get shapeUnderline => 'Sottolineata';

  @override
  String get shapeBubble => 'Bolla';

  @override
  String get studioTransparency => 'Trasparenza dei tasti';

  @override
  String get studioBorder => 'Bordo';

  @override
  String get studioBorderColor => 'Colore del bordo';

  @override
  String get studioNone => 'Nessuno';

  @override
  String get studioShadow => 'Ombra';

  @override
  String get studioEffect => 'Effetto alla pressione';

  @override
  String get effectPop => 'Rimbalzo';

  @override
  String get effectGlow => 'Alone';

  @override
  String get effectRipple => 'Onda';

  @override
  String get studioNoSound => 'Nessun suono';

  @override
  String get studioVolume => 'Volume';

  @override
  String get studioVibration => 'Vibrazione';

  @override
  String get studioVibrationStrength => 'Intensità della vibrazione';

  @override
  String get studioTryKeys => 'Tocca le lettere per provare la tastiera';

  @override
  String get studioSave => 'Salva';

  @override
  String get studioApply => 'Applica';

  @override
  String get studioApplied => 'Applicato';

  @override
  String get studioName => 'Nome del tema';

  @override
  String get studioSaved => 'Tema salvato';

  @override
  String get studioApplyNow => 'Vuoi usare questo tema nella tastiera adesso?';

  @override
  String get studioDiscardTitle => 'Uscire senza salvare?';

  @override
  String get studioDiscardMessage => 'Le tue modifiche andranno perse.';

  @override
  String get studioKeepEditing => 'Continua';

  @override
  String get studioDiscard => 'Esci';

  @override
  String studioDeleteConfirm(String name) {
    return 'Eliminare «$name»? Il tema e la sua foto saranno cancellati dal telefono.';
  }

  @override
  String colorNumber(int number, int total) {
    return 'Colore $number di $total';
  }

  @override
  String get studioFontOverridden =>
      'Il carattere scelto in Caratteri sostituisce quello del tema nella tastiera.';

  @override
  String get studioUseThemeFont => 'Usa il carattere del tema';

  @override
  String get studioSoundOverridden =>
      'Il suono scelto in Suoni sostituisce quello del tema nella tastiera.';

  @override
  String get studioUseThemeSound => 'Usa il suono del tema';

  @override
  String buyFor(String price) {
    return 'Acquista · $price';
  }

  @override
  String productPrice(String name, String price) {
    return '$name · $price';
  }

  @override
  String get notForSale => 'Non in vendita al momento.';

  @override
  String get simulatedPurchase => 'Acquisto simulato: nessun pagamento reale.';

  @override
  String get simulatePurchaseTitle => 'Simulare questo acquisto?';

  @override
  String get simulateAction => 'Simula';

  @override
  String get purchaseDone => 'Acquisto confermato, buon divertimento!';

  @override
  String get purchasePending =>
      'Pagamento in sospeso: il contenuto si sblocca appena Google Play lo conferma.';

  @override
  String get purchaseFailed =>
      'Impossibile confermare l’acquisto. Riprova o ripristina i tuoi acquisti in I miei acquisti.';

  @override
  String get bought => 'Acquistato';

  @override
  String get watchVideo => 'Guarda un video · gratis per 24 h';

  @override
  String videosLeft(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Ancora $count video oggi',
      one: 'Ancora 1 video oggi',
      zero: 'Nessun video rimasto oggi',
    );
    return '$_temp0';
  }

  @override
  String unlockedUntil(String time) {
    return 'Sbloccato fino alle $time';
  }

  @override
  String get rewardWaiting => 'Video guardato. Il tema si sblocca tra un attimo.';

  @override
  String get rewardNotWatched => 'Guarda il video fino alla fine per sbloccare il tema.';

  @override
  String get rewardUnavailable => 'Nessun video disponibile al momento. Riprova più tardi.';

  @override
  String themeEnded(String theme) {
    return '«$theme» non è più incluso: la tastiera torna al tuo ultimo tema gratuito.';
  }

  @override
  String get purchasesTitle => 'I miei acquisti';

  @override
  String get purchasesSubtitle => 'Ripristina, rimuovi la pubblicità';

  @override
  String get purchasesEmpty => 'Nessun acquisto per ora.';

  @override
  String get restorePurchases => 'Ripristina i miei acquisti';

  @override
  String get restoreHint =>
      'Nuovo telefono o reinstallazione: i tuoi acquisti Google Play tornano.';

  @override
  String restoredCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count acquisti ripristinati',
      one: '1 acquisto ripristinato',
      zero: 'Nessun acquisto da ripristinare',
    );
    return '$_temp0';
  }

  @override
  String get removeAdsTitle => 'Rimuovi la pubblicità per sempre';

  @override
  String get removeAdsHint =>
      'Un solo acquisto, niente più pubblicità nell’app. I temi premium restano a parte.';

  @override
  String get adsRemoved => 'Senza pubblicità: grazie per il tuo supporto!';

  @override
  String get rewardsActive => 'Sbloccati con un video';

  @override
  String get purchaseRefunded => 'Rimborsato';

  @override
  String get purchaseCancelled => 'Annullato';

  @override
  String get simulated => 'Simulato';

  @override
  String get adLabel => 'Pubblicità';

  @override
  String get adChoices => 'Scelte pubblicitarie';

  @override
  String get adChoicesSubtitle => 'Modifica il tuo consenso alla pubblicità';

  @override
  String get plusTitle => 'Keyzavia Plus';

  @override
  String get plusTagline => 'Tutto Keyzavia, senza pubblicità.';

  @override
  String get plusSubtitle => 'I tuoi vantaggi e il tuo abbonamento';

  @override
  String get plusActive => 'Keyzavia Plus è attivo';

  @override
  String get plusDiscover => 'Scopri Keyzavia Plus';

  @override
  String get plusBenefitThemes => 'Tutti i temi premium inclusi';

  @override
  String get plusBenefitFonts => 'Tutti i font inclusi';

  @override
  String get plusBenefitStickers => 'I pacchetti di sticker premium';

  @override
  String get plusBenefitSounds => 'I suoni dei tasti avanzati';

  @override
  String get plusBenefitNoAds => 'Nessuna pubblicità';

  @override
  String get plusBenefitStudio => 'Lo Studio senza limiti: temi, sfumature, forme ed effetti';

  @override
  String get plusBenefitNew => 'Le novità incluse appena escono';

  @override
  String plusPerMonth(String price) {
    return '$price / mese';
  }

  @override
  String get plusSubscribe => 'Abbonati';

  @override
  String get plusTerms =>
      'Abbonamento mensile rinnovato automaticamente al prezzo indicato, pagato con il tuo account Google Play. Puoi annullarlo in qualsiasi momento in Google Play: Keyzavia Plus resta attivo fino alla fine del mese pagato. I tuoi acquisti definitivi restano tuoi, con o senza abbonamento.';

  @override
  String plusRenews(String date) {
    return 'Si rinnova il $date.';
  }

  @override
  String plusEnds(String date) {
    return 'Annullato: attivo fino al $date.';
  }

  @override
  String plusGrace(String date) {
    return 'L\'ultimo pagamento non è riuscito. Aggiorna il metodo di pagamento in Google Play entro il $date per mantenere Keyzavia Plus.';
  }

  @override
  String get plusOnHold =>
      'Sospeso: il pagamento non è andato a buon fine. Aggiorna il metodo di pagamento in Google Play per riattivarlo.';

  @override
  String get plusPending =>
      'Pagamento in sospeso: Keyzavia Plus si attiverà appena sarà confermato.';

  @override
  String get plusUnavailable => 'L\'abbonamento non è disponibile al momento.';

  @override
  String get plusManage => 'Gestisci il mio abbonamento';

  @override
  String get plusManageFailed => 'Impossibile aprire Google Play.';

  @override
  String get premiumContentEnded =>
      'Il tuo font o suono premium non è più incluso: la tastiera torna a quello predefinito.';

  @override
  String get simTitle => 'Simulazione Google Play (sviluppo)';

  @override
  String get simNextPayment => 'Prossimo pagamento';

  @override
  String simPayment(String payment) {
    String _temp0 = intl.Intl.selectLogic(
      payment,
      {
        'pending': 'In sospeso',
        'declined': 'Rifiutato',
        'other': 'Accettato',
      },
    );
    return '$_temp0';
  }

  @override
  String simEvent(String event) {
    String _temp0 = intl.Intl.selectLogic(
      event,
      {
        'renew': 'Rinnova',
        'payment_declined': 'Pagamento rifiutato',
        'hold': 'Sospendi',
        'recover': 'Ripristina',
        'cancel': 'Annulla',
        'restart': 'Riattiva',
        'expire': 'Fai scadere',
        'pay': 'Paga',
        'abandon': 'Abbandona',
        'refund': 'Rimborsa',
        'revoke': 'Revoca',
        'other': '$event',
      },
    );
    return '$_temp0';
  }

  @override
  String get simInvalid => 'Impossibile nello stato attuale dell\'abbonamento.';

  @override
  String get accountTitle => 'Account';

  @override
  String get accountSubtitle => 'Facoltativo: conserva preferiti e impostazioni';

  @override
  String get accountIntro =>
      'Non serve un account per usare Keyzavia. Con un account, i tuoi temi preferiti e le impostazioni della tastiera vengono salvati e li ritrovi su un nuovo telefono.';

  @override
  String get accountEmail => 'Indirizzo e-mail';

  @override
  String get accountSendCode => 'Ricevi un codice';

  @override
  String accountCodeSent(String email) {
    return 'Abbiamo inviato un codice di 6 cifre a $email. È valido per 10 minuti.';
  }

  @override
  String get accountExisting =>
      'Questo indirizzo ha già un account Keyzavia: il codice ti fa accedere e i tuoi preferiti vengono aggiunti.';

  @override
  String get accountCode => 'Codice';

  @override
  String get accountConfirm => 'Conferma';

  @override
  String get accountResend => 'Invia un nuovo codice';

  @override
  String get accountOtherEmail => 'Usa un altro indirizzo';

  @override
  String get accountInvalidEmail => 'Questo indirizzo e-mail non è valido.';

  @override
  String get accountTooSoon => 'Attendi un minuto prima di chiedere un nuovo codice.';

  @override
  String get accountWrongCode => 'Questo codice è errato o scaduto.';

  @override
  String get accountReady => 'Fatto: il tuo account è pronto.';

  @override
  String accountSignedIn(String email) {
    return 'Accesso con $email';
  }

  @override
  String get accountSignedInBody =>
      'I tuoi temi preferiti e le impostazioni della tastiera sono salvati con il tuo account.';

  @override
  String get accountSignOut => 'Esci';

  @override
  String get accountSignOutBody =>
      'I tuoi temi preferiti restano con il tuo account e lasciano questo telefono. Le impostazioni della tastiera restano su questo telefono.';

  @override
  String get accountSignedOut => 'Disconnessione effettuata.';

  @override
  String get accountDelete => 'Elimina il mio account';

  @override
  String get accountDeleteData => 'Elimina i miei dati';

  @override
  String get accountDeleteSubtitle =>
      'Preferiti, impostazioni, consensi e statistiche conservati da Keyzavia';

  @override
  String get accountDeleteTitle => 'Eliminare tutto?';

  @override
  String get accountDeleteBody =>
      'I tuoi preferiti, impostazioni, consensi e statistiche vengono cancellati dal server di Keyzavia. L\'operazione è definitiva. I tuoi acquisti restano legati al tuo account Google Play. Un abbonamento Keyzavia Plus non viene annullato: annullalo in Google Play.';

  @override
  String get accountDeleteAction => 'Elimina';

  @override
  String get accountDeleted => 'I tuoi dati sono stati eliminati.';

  @override
  String get privacyPolicy => 'Informativa sulla privacy';

  @override
  String get privacyPolicySubtitle => 'Cosa raccoglie Keyzavia, perché e i tuoi diritti';

  @override
  String get privacyPolicyFailed => 'Nessun browser ha potuto aprire la pagina.';

  @override
  String get inboxTitle => 'Novità';

  @override
  String get inboxEmpty => 'Niente di nuovo per ora.';

  @override
  String get inboxAlerts => 'Avvisami delle novità';

  @override
  String inboxAlertsBody(int hours) {
    return 'Una notifica quando Keyzavia pubblica una novità, controllata circa ogni $hours ore.';
  }

  @override
  String get inboxAlertsDenied =>
      'Le notifiche di Keyzavia sono disattivate nelle impostazioni di Android.';

  @override
  String get inboxOpenSettings => 'Impostazioni';
}
