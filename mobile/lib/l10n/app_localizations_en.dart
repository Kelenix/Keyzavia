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
  String get forgetWords => 'Erase learned words and recents';

  @override
  String get forgetWordsConfirm =>
      'Erase the learned words and the recent emojis and stickers? This can\'t be undone.';

  @override
  String get forgetWordsAction => 'Erase';

  @override
  String get forgetWordsDone => 'Learned words and recents erased';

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
      'Yes, in Profile › Keyboard › Erase learned words and recents. They are stored only on this phone, like the recent emojis and stickers.';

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

  @override
  String get contentUnavailable => 'This content is no longer available';

  @override
  String get contentSection => 'Emojis, stickers, fonts and sounds';

  @override
  String get download => 'Download';

  @override
  String get emojisTitle => 'Emojis';

  @override
  String get emojisSubtitle => 'Favorites shown first in the keyboard';

  @override
  String get emojisHint =>
      'Tap an emoji to add it to the keyboard’s favorites; touch and hold for skin tones.';

  @override
  String get emojiSearchHint => 'Search an emoji';

  @override
  String get emojiNoResults => 'No emoji found';

  @override
  String get emojiFavoritesEmpty => 'Your favorite emojis will appear here and in the keyboard.';

  @override
  String get emojiGroupSmileys => 'Smileys & emotions';

  @override
  String get emojiGroupPeople => 'People';

  @override
  String get emojiGroupAnimals => 'Animals & nature';

  @override
  String get emojiGroupFood => 'Food & drink';

  @override
  String get emojiGroupTravel => 'Travel & places';

  @override
  String get emojiGroupActivities => 'Activities';

  @override
  String get emojiGroupObjects => 'Objects';

  @override
  String get emojiGroupSymbols => 'Symbols';

  @override
  String get emojiGroupFlags => 'Flags';

  @override
  String get emojiSkinTones => 'Skin tones';

  @override
  String get stickersTitle => 'Stickers';

  @override
  String get stickersSubtitle => 'Packs to send in your conversations';

  @override
  String get stickersHint => 'Downloaded packs are in the keyboard and work without Internet.';

  @override
  String get stickersEmpty => 'No sticker pack yet';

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
  String get stickerPackHint => 'Tap a sticker to add it to the keyboard\'s favorites.';

  @override
  String get stickerPackDownloadHint =>
      'Download the pack to see all its stickers and send them from the keyboard.';

  @override
  String get stickerPackDownloaded => 'Pack downloaded: find it in the keyboard';

  @override
  String deletePackConfirm(String name) {
    return 'Delete “$name” from your phone? Its stickers leave the keyboard; you can download it again.';
  }

  @override
  String get packDeleted => 'Pack deleted';

  @override
  String get fontsTitle => 'Fonts';

  @override
  String get fontsSubtitle => 'Font of the keys and styled text';

  @override
  String get keyFontSection => 'Font of the keys';

  @override
  String get keyFontHint => 'Changes how Keyzavia\'s keys look. Other apps keep their own font.';

  @override
  String get themeFont => 'Font of the theme';

  @override
  String get styledTextSection => 'Styled text';

  @override
  String get styledTextHint =>
      'With the Aa button of the keyboard, write with Unicode characters that look bold, italic… They are characters, not a font: some apps show them as boxes, screen readers may read them badly, and they are never offered in password fields.';

  @override
  String get styleBold => 'Bold';

  @override
  String get styleItalic => 'Italic';

  @override
  String get styleScript => 'Script';

  @override
  String get styleCircled => 'Bubbles';

  @override
  String get styleMono => 'Typewriter';

  @override
  String get styleDouble => 'Outline';

  @override
  String get soundsTitle => 'Sounds';

  @override
  String get soundsSubtitle => 'Sound effects of the keys';

  @override
  String get themeSound => 'Sound of the theme';

  @override
  String playSound(String name) {
    return 'Listen to $name';
  }

  @override
  String get studioIntroTitle => 'Create your own keyboard';

  @override
  String get studioIntro => 'From a photo, a color or a gradient. Your photos stay on your phone.';

  @override
  String get studioCreate => 'Create a theme';

  @override
  String studioCount(int count, int limit) {
    return '$count of $limit themes created with the free version';
  }

  @override
  String get studioLimitTitle => 'Limit reached';

  @override
  String studioLimitMessage(int limit) {
    return 'The free version lets you create $limit themes. Delete one to create another. Keyzavia Plus lets you create as many as you like.';
  }

  @override
  String get studioNewTheme => 'New theme';

  @override
  String studioDefaultName(int number) {
    return 'My theme $number';
  }

  @override
  String get studioMyCreations => 'My creations';

  @override
  String get studioBackground => 'Background';

  @override
  String get studioColors => 'Colors';

  @override
  String get studioKeys => 'Keys';

  @override
  String get studioFont => 'Font';

  @override
  String get studioSound => 'Sounds and vibration';

  @override
  String get studioPhoto => 'Photo';

  @override
  String get studioColor => 'Color';

  @override
  String get studioGradient => 'Gradient';

  @override
  String get studioChoosePhoto => 'Choose a photo';

  @override
  String get studioChangePhoto => 'Change photo';

  @override
  String get studioReframe => 'Reframe';

  @override
  String get studioReframeHint =>
      'Move the photo and zoom with two fingers: the frame shows what the keyboard will display.';

  @override
  String get studioPhotoPrivate => 'Your photo stays on your phone: it is never sent anywhere.';

  @override
  String get studioPhotoUnreadable => 'This photo cannot be read. Choose another one.';

  @override
  String get studioBrightness => 'Brightness';

  @override
  String studioGradientColor(int number) {
    return 'Color $number';
  }

  @override
  String get studioAddColor => 'Add a color';

  @override
  String get studioLinear => 'Linear';

  @override
  String get studioRadial => 'Radial';

  @override
  String get studioAngle => 'Direction';

  @override
  String get studioKeyColor => 'Keys';

  @override
  String get studioTextColor => 'Letters';

  @override
  String get studioSpecialKeyColor => 'Special keys';

  @override
  String get studioAccentColor => 'Accent';

  @override
  String get studioShape => 'Key shape';

  @override
  String get shapeRounded => 'Rounded';

  @override
  String get shapeSquare => 'Square';

  @override
  String get shapePill => 'Pill';

  @override
  String get shapeSoft => 'Soft';

  @override
  String get shapeCircle => 'Circle';

  @override
  String get shapeOutline => 'Outline';

  @override
  String get shapeUnderline => 'Underline';

  @override
  String get shapeBubble => 'Bubble';

  @override
  String get studioTransparency => 'Key transparency';

  @override
  String get studioBorder => 'Border';

  @override
  String get studioBorderColor => 'Border color';

  @override
  String get studioNone => 'None';

  @override
  String get studioShadow => 'Shadow';

  @override
  String get studioEffect => 'Press effect';

  @override
  String get effectPop => 'Pop';

  @override
  String get effectGlow => 'Glow';

  @override
  String get effectRipple => 'Ripple';

  @override
  String get studioNoSound => 'No sound';

  @override
  String get studioVolume => 'Volume';

  @override
  String get studioVibration => 'Vibration';

  @override
  String get studioVibrationStrength => 'Vibration strength';

  @override
  String get studioTryKeys => 'Tap the letters to try your keyboard';

  @override
  String get studioSave => 'Save';

  @override
  String get studioApply => 'Apply';

  @override
  String get studioApplied => 'Applied';

  @override
  String get studioName => 'Theme name';

  @override
  String get studioSaved => 'Theme saved';

  @override
  String get studioApplyNow => 'Do you want to use this theme in the keyboard now?';

  @override
  String get studioDiscardTitle => 'Leave without saving?';

  @override
  String get studioDiscardMessage => 'Your changes will be lost.';

  @override
  String get studioKeepEditing => 'Keep editing';

  @override
  String get studioDiscard => 'Leave';

  @override
  String studioDeleteConfirm(String name) {
    return 'Delete “$name”? The theme and its photo will be erased from your phone.';
  }

  @override
  String colorNumber(int number, int total) {
    return 'Color $number of $total';
  }

  @override
  String get studioFontOverridden =>
      'The font chosen in Fonts replaces the theme\'s font in the keyboard.';

  @override
  String get studioUseThemeFont => 'Use the theme\'s font';

  @override
  String get studioSoundOverridden =>
      'The sound chosen in Sounds replaces the theme\'s sound in the keyboard.';

  @override
  String get studioUseThemeSound => 'Use the theme\'s sound';

  @override
  String buyFor(String price) {
    return 'Buy · $price';
  }

  @override
  String productPrice(String name, String price) {
    return '$name · $price';
  }

  @override
  String get notForSale => 'Not for sale right now.';

  @override
  String get simulatedPurchase => 'Simulated purchase: no real payment.';

  @override
  String get simulatePurchaseTitle => 'Simulate this purchase?';

  @override
  String get simulateAction => 'Simulate';

  @override
  String get purchaseDone => 'Purchase confirmed. Enjoy!';

  @override
  String get purchasePending => 'Payment pending: it unlocks as soon as Google Play confirms it.';

  @override
  String get purchaseFailed =>
      'The purchase could not be confirmed. Try again, or restore your purchases in My purchases.';

  @override
  String get bought => 'Bought';

  @override
  String get watchVideo => 'Watch a video · free for 24 h';

  @override
  String videosLeft(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count videos left today',
      one: '1 video left today',
      zero: 'No video left today',
    );
    return '$_temp0';
  }

  @override
  String unlockedUntil(String time) {
    return 'Unlocked until $time';
  }

  @override
  String get rewardWaiting => 'Video watched. The theme unlocks in a moment.';

  @override
  String get rewardNotWatched => 'Watch the video to the end to unlock the theme.';

  @override
  String get rewardUnavailable => 'No video available right now. Try again later.';

  @override
  String themeEnded(String theme) {
    return '“$theme” is no longer included: the keyboard is back to your last free theme.';
  }

  @override
  String get purchasesTitle => 'My purchases';

  @override
  String get purchasesSubtitle => 'Restore purchases, remove ads';

  @override
  String get purchasesEmpty => 'No purchase yet.';

  @override
  String get restorePurchases => 'Restore my purchases';

  @override
  String get restoreHint => 'New phone or reinstall: your Google Play purchases come back.';

  @override
  String restoredCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count purchases restored',
      one: '1 purchase restored',
      zero: 'No purchase to restore',
    );
    return '$_temp0';
  }

  @override
  String get removeAdsTitle => 'Remove ads for good';

  @override
  String get removeAdsHint => 'One purchase, no more ads in the app. Premium themes stay apart.';

  @override
  String get adsRemoved => 'No ads: thank you for your support!';

  @override
  String get rewardsActive => 'Unlocked by a video';

  @override
  String get purchaseRefunded => 'Refunded';

  @override
  String get purchaseCancelled => 'Cancelled';

  @override
  String get simulated => 'Simulated';

  @override
  String get adLabel => 'Ad';

  @override
  String get adChoices => 'Advertising choices';

  @override
  String get adChoicesSubtitle => 'Change your consent to ads';

  @override
  String get plusTitle => 'Keyzavia Plus';

  @override
  String get plusTagline => 'All of Keyzavia, no ads.';

  @override
  String get plusSubtitle => 'Your benefits and subscription';

  @override
  String get plusActive => 'Keyzavia Plus is active';

  @override
  String get plusDiscover => 'Discover Keyzavia Plus';

  @override
  String get plusBenefitThemes => 'Every premium theme included';

  @override
  String get plusBenefitFonts => 'Every font included';

  @override
  String get plusBenefitStickers => 'Premium sticker packs';

  @override
  String get plusBenefitSounds => 'Advanced key sounds';

  @override
  String get plusBenefitNoAds => 'No ads';

  @override
  String get plusBenefitStudio =>
      'The Studio without limits: themes, gradients, shapes and effects';

  @override
  String get plusBenefitNew => 'New content included as soon as it is out';

  @override
  String plusPerMonth(String price) {
    return '$price / month';
  }

  @override
  String get plusSubscribe => 'Subscribe';

  @override
  String get plusTerms =>
      'Monthly subscription, renewed automatically at the price shown and paid with your Google Play account. Cancel it anytime in Google Play: Keyzavia Plus stays active until the end of the paid month. Your one-time purchases stay yours, with or without a subscription.';

  @override
  String plusRenews(String date) {
    return 'Renews on $date.';
  }

  @override
  String plusEnds(String date) {
    return 'Cancelled: active until $date.';
  }

  @override
  String plusGrace(String date) {
    return 'The last payment failed. Update your payment method in Google Play before $date to keep Keyzavia Plus.';
  }

  @override
  String get plusOnHold =>
      'On hold: the payment did not go through. Update your payment method in Google Play to restore it.';

  @override
  String get plusPending => 'Payment pending: Keyzavia Plus will start as soon as it is confirmed.';

  @override
  String get plusUnavailable => 'The subscription is not available right now.';

  @override
  String get plusManage => 'Manage my subscription';

  @override
  String get plusManageFailed => 'Google Play could not be opened.';

  @override
  String get premiumContentEnded =>
      'Your premium font or sound is no longer included: the keyboard is back to the default one.';

  @override
  String get simTitle => 'Google Play simulation (development)';

  @override
  String get simNextPayment => 'Next payment';

  @override
  String simPayment(String payment) {
    String _temp0 = intl.Intl.selectLogic(
      payment,
      {
        'pending': 'Pending',
        'declined': 'Declined',
        'other': 'Accepted',
      },
    );
    return '$_temp0';
  }

  @override
  String simEvent(String event) {
    String _temp0 = intl.Intl.selectLogic(
      event,
      {
        'renew': 'Renew',
        'payment_declined': 'Payment declined',
        'hold': 'Put on hold',
        'recover': 'Recover',
        'cancel': 'Cancel',
        'restart': 'Restart',
        'expire': 'Expire',
        'pay': 'Pay',
        'abandon': 'Abandon',
        'refund': 'Refund',
        'revoke': 'Revoke',
        'other': '$event',
      },
    );
    return '$_temp0';
  }

  @override
  String get simInvalid => 'Not possible in the subscription\'s current state.';

  @override
  String get accountTitle => 'Account';

  @override
  String get accountSubtitle => 'Optional: keep your favorites and settings';

  @override
  String get accountIntro =>
      'You do not need an account to use Keyzavia. With one, your favorite themes and keyboard settings are saved, and you find them again on a new phone.';

  @override
  String get accountEmail => 'E-mail address';

  @override
  String get accountSendCode => 'Get a code';

  @override
  String accountCodeSent(String email) {
    return 'We sent a 6-digit code to $email. It is valid for 10 minutes.';
  }

  @override
  String get accountExisting =>
      'This address already has a Keyzavia account: the code signs you in to it, and your favorites are added to it.';

  @override
  String get accountCode => 'Code';

  @override
  String get accountConfirm => 'Confirm';

  @override
  String get accountResend => 'Send a new code';

  @override
  String get accountOtherEmail => 'Use another address';

  @override
  String get accountInvalidEmail => 'This e-mail address is not valid.';

  @override
  String get accountTooSoon => 'Wait a minute before asking for a new code.';

  @override
  String get accountWrongCode => 'This code is wrong or has expired.';

  @override
  String get accountReady => 'Done: your account is ready.';

  @override
  String accountSignedIn(String email) {
    return 'Signed in as $email';
  }

  @override
  String get accountSignedInBody =>
      'Your favorite themes and keyboard settings are saved with your account.';

  @override
  String get accountSignOut => 'Sign out';

  @override
  String get accountSignOutBody =>
      'Your favorite themes stay with your account and leave this phone. Your keyboard settings stay on this phone.';

  @override
  String get accountSignedOut => 'You are signed out.';

  @override
  String get accountDelete => 'Delete my account';

  @override
  String get accountDeleteData => 'Delete my data';

  @override
  String get accountDeleteSubtitle =>
      'Favorites, settings, consents and statistics kept by Keyzavia';

  @override
  String get accountDeleteTitle => 'Delete everything?';

  @override
  String get accountDeleteBody =>
      'Your favorites, settings, consents and statistics are erased from Keyzavia\'s server. This cannot be undone. Your purchases stay with your Google Play account. A Keyzavia Plus subscription is not cancelled: cancel it in Google Play.';

  @override
  String get accountDeleteAction => 'Delete';

  @override
  String get accountDeleted => 'Your data has been deleted.';

  @override
  String get privacyPolicy => 'Privacy policy';

  @override
  String get privacyPolicySubtitle => 'What Keyzavia collects, why, and your rights';

  @override
  String get privacyPolicyFailed => 'No browser could open the page.';

  @override
  String get inboxTitle => 'News';

  @override
  String get inboxEmpty => 'Nothing new for now.';

  @override
  String get inboxAlerts => 'Tell me about news';

  @override
  String inboxAlertsBody(int hours) {
    return 'A notification when Keyzavia publishes something new, checked about every $hours hours.';
  }

  @override
  String get inboxAlertsDenied =>
      'Notifications are turned off for Keyzavia in Android\'s settings.';

  @override
  String get inboxOpenSettings => 'Settings';
}
