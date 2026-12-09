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
  String get errorGeneric => 'Something went wrong. Please try again.';

  @override
  String get actionContinue => 'Continue';

  @override
  String get actionLater => 'Later';

  @override
  String get actionCancel => 'Cancel';

  @override
  String onboardingStep(int step, int total) {
    return 'Step $step of $total';
  }

  @override
  String get welcomeTitle => 'Welcome to Keyzavia';

  @override
  String get welcomeBody =>
      'A keyboard that looks like you: themes, colors and fonts for every message.';

  @override
  String get welcomeAction => 'Get started';

  @override
  String get privacyTitle => 'Your privacy first';

  @override
  String get privacyPromiseLocal => 'What you type stays on your phone.';

  @override
  String get privacyPromiseNothingKept => 'No message, password or clipboard is ever recorded.';

  @override
  String get privacyPromiseOffline =>
      'Suggestions are computed on your phone, without the Internet.';

  @override
  String get privacyAndroidWarning =>
      'When you turn Keyzavia on, Android shows the same warning for every keyboard: a keyboard could collect what you type. Keyzavia doesn\'t.';

  @override
  String get ageQuestion => 'How old are you?';

  @override
  String get ageMinor => 'Under 18';

  @override
  String get ageAdult => '18 or over';

  @override
  String get statisticsTitle => 'Share anonymous usage statistics';

  @override
  String get statisticsBody =>
      'Helps improve Keyzavia: screens opened, themes applied. Never what you type.';

  @override
  String get statisticsMinor => 'No usage statistics are collected for users under 18.';

  @override
  String get enableTitle => 'Turn on Keyzavia';

  @override
  String get enableBody => 'Android asks you to do this yourself, in its settings:';

  @override
  String get enableStep1 => 'Tap “Open settings”.';

  @override
  String get enableStep2 => 'Turn on Keyzavia.';

  @override
  String get enableStep3 => 'Confirm Android\'s messages.';

  @override
  String get enableStep4 => 'Come back here with the Back button.';

  @override
  String get enableAction => 'Open settings';

  @override
  String get enableDone => 'Keyzavia is turned on';

  @override
  String get selectTitle => 'Choose Keyzavia';

  @override
  String get selectBody =>
      'In the list that opens, tap Keyzavia: it becomes the keyboard you type with.';

  @override
  String get selectAction => 'Choose the keyboard';

  @override
  String get selectDone => 'Keyzavia is your keyboard';

  @override
  String get themeTitle => 'Pick your first theme';

  @override
  String get themeBody => 'Free and included. Many more are waiting in Explore.';

  @override
  String get themeAutomatic => 'Automatic';

  @override
  String get themeAutomaticHint => 'Light or dark, like your phone';

  @override
  String get themeApply => 'Apply this theme';

  @override
  String get themeApplied => 'Theme applied';

  @override
  String get tryTitle => 'Try your keyboard';

  @override
  String get tryHint => 'Type a message here…';

  @override
  String get tryNotSelected => 'Keyzavia isn\'t the keyboard in use yet.';

  @override
  String get doneTitle => 'You\'re all set!';

  @override
  String get doneBody => 'Change your keyboard settings anytime in Profile › Keyboard.';

  @override
  String get doneAction => 'Discover Keyzavia';

  @override
  String get keyboardTitle => 'Keyboard';

  @override
  String get keyboardSubtitle => 'Languages, size, sound, suggestions';

  @override
  String get keyboardReady => 'Keyzavia is your keyboard';

  @override
  String get keyboardDisabled => 'Keyzavia is turned off';

  @override
  String get keyboardNotSelected => 'Keyzavia isn\'t the keyboard in use';

  @override
  String get homeKeyboardBanner => 'Finish setting up Keyzavia to type with your themes.';

  @override
  String get homeKeyboardAction => 'Set up';

  @override
  String get languagesSection => 'Languages';

  @override
  String get languagesHint => 'Switch between them with the language button above the keys.';

  @override
  String get sizeSection => 'Size';

  @override
  String keyHeight(int percent) {
    return 'Key height: $percent %';
  }

  @override
  String get typingSection => 'Typing';

  @override
  String get suggestionsTitle => 'Suggestions';

  @override
  String get autocorrectTitle => 'Auto-correction';

  @override
  String get autoCapitalizeTitle => 'Auto-capitalization';

  @override
  String get doubleSpaceTitle => 'Double space types a period';

  @override
  String get feedbackSection => 'Sound and vibration';

  @override
  String get soundTitle => 'Key sound';

  @override
  String get volumeLabel => 'Volume';

  @override
  String get vibrationTitle => 'Vibration';

  @override
  String get intensityLabel => 'Intensity';

  @override
  String get learningSection => 'Learned words';

  @override
  String get learningTitle => 'Learn new words';

  @override
  String get learningBody => 'The words you keep against a correction. Stored only on this phone.';

  @override
  String get forgetWords => 'Erase learned words';

  @override
  String get forgetWordsConfirm => 'Erase all learned words? This can\'t be undone.';

  @override
  String get forgetWordsAction => 'Erase';

  @override
  String get forgetWordsDone => 'Learned words erased';

  @override
  String get tryField => 'Try the keyboard here';

  @override
  String get includedThemes => 'Included themes';

  @override
  String get privacyScreenTitle => 'Privacy';

  @override
  String get privacySubtitle => 'Age, statistics, learned words';

  @override
  String get statisticsSection => 'Statistics';

  @override
  String get supportTitle => 'Help';

  @override
  String get supportSubtitle => 'Frequently asked questions';

  @override
  String get faqEnableQ => 'How do I turn on Keyzavia?';

  @override
  String get faqEnableA =>
      'Open Profile › Keyboard and follow the two steps: turn Keyzavia on in Android\'s settings, then choose it as your keyboard.';

  @override
  String get faqWarningQ => 'Why does Android show a warning?';

  @override
  String get faqWarningA =>
      'Android shows the same warning for every keyboard you add, because a keyboard could technically read what you type. Keyzavia keeps nothing and sends nothing: suggestions are computed on your phone.';

  @override
  String get faqPrivacyQ => 'Does Keyzavia read my messages or passwords?';

  @override
  String get faqPrivacyA =>
      'No. The keyboard only sees the field you are typing in. It never saves your messages, passwords or clipboard and never sends what you type to the Internet. In password fields it suggests nothing and learns nothing.';

  @override
  String get faqSwitchQ => 'How do I go back to another keyboard?';

  @override
  String get faqSwitchA =>
      'Long-press the space bar to open Android\'s keyboard list, then choose another keyboard.';

  @override
  String get faqLanguageQ => 'How do I change the language?';

  @override
  String get faqLanguageA =>
      'Tap the language button in the bar above the keys. Choose the languages you use in Profile › Keyboard.';

  @override
  String get faqWordsQ => 'Can I erase the words Keyzavia learned?';

  @override
  String get faqWordsA =>
      'Yes, in Profile › Keyboard › Erase learned words. They are stored only on this phone.';

  @override
  String get faqOfflineQ => 'Does Keyzavia work offline?';

  @override
  String get faqOfflineA =>
      'Yes. Typing, suggestions and the themes already on your phone work without the Internet. You only need a connection to download new themes.';

  @override
  String get aboutTitle => 'About';

  @override
  String get aboutSubtitle => 'Version and licenses';

  @override
  String aboutVersion(String version) {
    return 'Version $version';
  }

  @override
  String get aboutOriginal =>
      'The logo, themes, stickers and sounds are original Keyzavia creations.';

  @override
  String get aboutLicenses => 'Open source licenses';

  @override
  String get premium => 'Premium';

  @override
  String get free => 'Free';

  @override
  String get seeAll => 'See all';

  @override
  String get catalogUnavailable => 'Catalog unavailable';

  @override
  String get catalogUnavailableHint =>
      'Check your connection. The themes already on your phone still work.';

  @override
  String get retry => 'Try again';

  @override
  String catalogOffline(String date) {
    return 'Offline · catalog of $date';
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
  String get searchHint => 'Search for a theme';

  @override
  String get popularCategories => 'Popular categories';

  @override
  String get sortTrending => 'Trending';

  @override
  String get sortNewest => 'New';

  @override
  String get sortPopular => 'Most popular';

  @override
  String get freeThemes => 'Free themes';

  @override
  String get premiumThemes => 'Premium collection';

  @override
  String get studioTitle => 'Create your own theme';

  @override
  String get studioText => 'Your photo, your colors, your style.';

  @override
  String get clearSearch => 'Clear search';

  @override
  String get allCategories => 'All';

  @override
  String get filterAll => 'All';

  @override
  String get sortBy => 'Sort';

  @override
  String get noResults => 'No theme found';

  @override
  String get noResultsHint => 'Try another word or remove a filter.';

  @override
  String get resetFilters => 'Reset filters';

  @override
  String themeCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count themes',
      one: '1 theme',
    );
    return '$_temp0';
  }

  @override
  String get themeUnavailable => 'This theme is no longer available';

  @override
  String get collectionUnavailable => 'This collection is no longer available';

  @override
  String get addFavorite => 'Add to favorites';

  @override
  String get removeFavorite => 'Remove from favorites';

  @override
  String themePreview(String name) {
    return 'Preview of $name';
  }

  @override
  String downloadCount(int count) {
    final intl.NumberFormat countNumberFormat = intl.NumberFormat.decimalPattern(localeName);
    final String countString = countNumberFormat.format(count);

    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$countString downloads',
      one: '1 download',
      zero: 'Not downloaded yet',
    );
    return '$_temp0';
  }

  @override
  String themeVersion(int version) {
    return 'Version $version';
  }

  @override
  String get premiumIncluded => 'Included in Keyzavia Plus';

  @override
  String notEnoughSpace(String size) {
    return 'Not enough space: free up $size on your phone.';
  }

  @override
  String get corruptedFile => 'A downloaded file was damaged. Please try again.';

  @override
  String get offlineDownload => 'No connection. Try again once you are online.';

  @override
  String downloading(int percent) {
    return 'Downloading… $percent%';
  }

  @override
  String get downloadAndApply => 'Download and apply';

  @override
  String get updateTheme => 'Update';

  @override
  String get themeInUse => 'In use by the keyboard';

  @override
  String get onMyPhone => 'On my phone';

  @override
  String get favorites => 'Favorites';

  @override
  String deleteThemeConfirm(String name) {
    return 'Delete “$name” from your phone? You can download it again later.';
  }

  @override
  String get delete => 'Delete';

  @override
  String get themeDeleted => 'Theme deleted';

  @override
  String get downloadedThemes => 'Downloaded';

  @override
  String get downloadedEmpty => 'Themes you download from Explore appear here and work offline.';

  @override
  String storageUsed(String size) {
    return 'Space used: $size';
  }

  @override
  String get favoritesEmpty => 'No favorites yet';

  @override
  String get favoritesEmptyHint => 'Tap the heart on a theme to find it here.';
}
