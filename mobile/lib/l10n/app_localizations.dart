import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:intl/intl.dart' as intl;

import 'app_localizations_en.dart';
import 'app_localizations_fr.dart';
import 'app_localizations_it.dart';

// ignore_for_file: type=lint

/// Callers can lookup localized strings with an instance of AppLocalizations
/// returned by `AppLocalizations.of(context)`.
///
/// Applications need to include `AppLocalizations.delegate()` in their app's
/// `localizationDelegates` list, and the locales they support in the app's
/// `supportedLocales` list. For example:
///
/// ```dart
/// import 'l10n/app_localizations.dart';
///
/// return MaterialApp(
///   localizationsDelegates: AppLocalizations.localizationsDelegates,
///   supportedLocales: AppLocalizations.supportedLocales,
///   home: MyApplicationHome(),
/// );
/// ```
///
/// ## Update pubspec.yaml
///
/// Please make sure to update your pubspec.yaml to include the following
/// packages:
///
/// ```yaml
/// dependencies:
///   # Internationalization support.
///   flutter_localizations:
///     sdk: flutter
///   intl: any # Use the pinned version from flutter_localizations
///
///   # Rest of dependencies
/// ```
///
/// ## iOS Applications
///
/// iOS applications define key application metadata, including supported
/// locales, in an Info.plist file that is built into the application bundle.
/// To configure the locales supported by your app, you’ll need to edit this
/// file.
///
/// First, open your project’s ios/Runner.xcworkspace Xcode workspace file.
/// Then, in the Project Navigator, open the Info.plist file under the Runner
/// project’s Runner folder.
///
/// Next, select the Information Property List item, select Add Item from the
/// Editor menu, then select Localizations from the pop-up menu.
///
/// Select and expand the newly-created Localizations item then, for each
/// locale your application supports, add a new item and select the locale
/// you wish to add from the pop-up menu in the Value field. This list should
/// be consistent with the languages listed in the AppLocalizations.supportedLocales
/// property.
abstract class AppLocalizations {
  AppLocalizations(String locale) : localeName = intl.Intl.canonicalizedLocale(locale.toString());

  final String localeName;

  static AppLocalizations of(BuildContext context) {
    return Localizations.of<AppLocalizations>(context, AppLocalizations)!;
  }

  static const LocalizationsDelegate<AppLocalizations> delegate = _AppLocalizationsDelegate();

  /// A list of this localizations delegate along with the default localizations
  /// delegates.
  ///
  /// Returns a list of localizations delegates containing this delegate along with
  /// GlobalMaterialLocalizations.delegate, GlobalCupertinoLocalizations.delegate,
  /// and GlobalWidgetsLocalizations.delegate.
  ///
  /// Additional delegates can be added by appending to this list in
  /// MaterialApp. This list does not have to be used at all if a custom list
  /// of delegates is preferred or required.
  static const List<LocalizationsDelegate<dynamic>> localizationsDelegates =
      <LocalizationsDelegate<dynamic>>[
        delegate,
        GlobalMaterialLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
      ];

  /// A list of this localizations delegate's supported locales.
  static const List<Locale> supportedLocales = <Locale>[Locale('en'), Locale('fr'), Locale('it')];

  /// No description provided for @appName.
  ///
  /// In en, this message translates to:
  /// **'Keyzavia'**
  String get appName;

  /// No description provided for @slogan.
  ///
  /// In en, this message translates to:
  /// **'Your keys. Your style.'**
  String get slogan;

  /// No description provided for @navHome.
  ///
  /// In en, this message translates to:
  /// **'Home'**
  String get navHome;

  /// No description provided for @navExplore.
  ///
  /// In en, this message translates to:
  /// **'Explore'**
  String get navExplore;

  /// No description provided for @navCreate.
  ///
  /// In en, this message translates to:
  /// **'Create'**
  String get navCreate;

  /// No description provided for @navMyThemes.
  ///
  /// In en, this message translates to:
  /// **'My themes'**
  String get navMyThemes;

  /// No description provided for @navProfile.
  ///
  /// In en, this message translates to:
  /// **'Profile'**
  String get navProfile;

  /// No description provided for @emptyTitle.
  ///
  /// In en, this message translates to:
  /// **'Nothing here yet'**
  String get emptyTitle;

  /// No description provided for @errorGeneric.
  ///
  /// In en, this message translates to:
  /// **'Something went wrong. Please try again.'**
  String get errorGeneric;

  /// No description provided for @actionContinue.
  ///
  /// In en, this message translates to:
  /// **'Continue'**
  String get actionContinue;

  /// No description provided for @actionLater.
  ///
  /// In en, this message translates to:
  /// **'Later'**
  String get actionLater;

  /// No description provided for @actionCancel.
  ///
  /// In en, this message translates to:
  /// **'Cancel'**
  String get actionCancel;

  /// No description provided for @onboardingStep.
  ///
  /// In en, this message translates to:
  /// **'Step {step} of {total}'**
  String onboardingStep(int step, int total);

  /// No description provided for @welcomeTitle.
  ///
  /// In en, this message translates to:
  /// **'Welcome to Keyzavia'**
  String get welcomeTitle;

  /// No description provided for @welcomeBody.
  ///
  /// In en, this message translates to:
  /// **'A keyboard that looks like you: themes, colors and fonts for every message.'**
  String get welcomeBody;

  /// No description provided for @welcomeAction.
  ///
  /// In en, this message translates to:
  /// **'Get started'**
  String get welcomeAction;

  /// No description provided for @privacyTitle.
  ///
  /// In en, this message translates to:
  /// **'Your privacy first'**
  String get privacyTitle;

  /// No description provided for @privacyPromiseLocal.
  ///
  /// In en, this message translates to:
  /// **'What you type stays on your phone.'**
  String get privacyPromiseLocal;

  /// No description provided for @privacyPromiseNothingKept.
  ///
  /// In en, this message translates to:
  /// **'No message, password or clipboard is ever recorded.'**
  String get privacyPromiseNothingKept;

  /// No description provided for @privacyPromiseOffline.
  ///
  /// In en, this message translates to:
  /// **'Suggestions are computed on your phone, without the Internet.'**
  String get privacyPromiseOffline;

  /// No description provided for @privacyAndroidWarning.
  ///
  /// In en, this message translates to:
  /// **'When you turn Keyzavia on, Android shows the same warning for every keyboard: a keyboard could collect what you type. Keyzavia doesn\'t.'**
  String get privacyAndroidWarning;

  /// No description provided for @ageQuestion.
  ///
  /// In en, this message translates to:
  /// **'How old are you?'**
  String get ageQuestion;

  /// No description provided for @ageMinor.
  ///
  /// In en, this message translates to:
  /// **'Under 18'**
  String get ageMinor;

  /// No description provided for @ageAdult.
  ///
  /// In en, this message translates to:
  /// **'18 or over'**
  String get ageAdult;

  /// No description provided for @statisticsTitle.
  ///
  /// In en, this message translates to:
  /// **'Share anonymous usage statistics'**
  String get statisticsTitle;

  /// No description provided for @statisticsBody.
  ///
  /// In en, this message translates to:
  /// **'Helps improve Keyzavia: screens opened, themes applied. Never what you type.'**
  String get statisticsBody;

  /// No description provided for @statisticsMinor.
  ///
  /// In en, this message translates to:
  /// **'No usage statistics are collected for users under 18.'**
  String get statisticsMinor;

  /// No description provided for @enableTitle.
  ///
  /// In en, this message translates to:
  /// **'Turn on Keyzavia'**
  String get enableTitle;

  /// No description provided for @enableBody.
  ///
  /// In en, this message translates to:
  /// **'Android asks you to do this yourself, in its settings:'**
  String get enableBody;

  /// No description provided for @enableStep1.
  ///
  /// In en, this message translates to:
  /// **'Tap “Open settings”.'**
  String get enableStep1;

  /// No description provided for @enableStep2.
  ///
  /// In en, this message translates to:
  /// **'Turn on Keyzavia.'**
  String get enableStep2;

  /// No description provided for @enableStep3.
  ///
  /// In en, this message translates to:
  /// **'Confirm Android\'s messages.'**
  String get enableStep3;

  /// No description provided for @enableStep4.
  ///
  /// In en, this message translates to:
  /// **'Come back here with the Back button.'**
  String get enableStep4;

  /// No description provided for @enableAction.
  ///
  /// In en, this message translates to:
  /// **'Open settings'**
  String get enableAction;

  /// No description provided for @enableDone.
  ///
  /// In en, this message translates to:
  /// **'Keyzavia is turned on'**
  String get enableDone;

  /// No description provided for @selectTitle.
  ///
  /// In en, this message translates to:
  /// **'Choose Keyzavia'**
  String get selectTitle;

  /// No description provided for @selectBody.
  ///
  /// In en, this message translates to:
  /// **'In the list that opens, tap Keyzavia: it becomes the keyboard you type with.'**
  String get selectBody;

  /// No description provided for @selectAction.
  ///
  /// In en, this message translates to:
  /// **'Choose the keyboard'**
  String get selectAction;

  /// No description provided for @selectDone.
  ///
  /// In en, this message translates to:
  /// **'Keyzavia is your keyboard'**
  String get selectDone;

  /// No description provided for @themeTitle.
  ///
  /// In en, this message translates to:
  /// **'Pick your first theme'**
  String get themeTitle;

  /// No description provided for @themeBody.
  ///
  /// In en, this message translates to:
  /// **'Free and included. Many more are waiting in Explore.'**
  String get themeBody;

  /// No description provided for @themeAutomatic.
  ///
  /// In en, this message translates to:
  /// **'Automatic'**
  String get themeAutomatic;

  /// No description provided for @themeAutomaticHint.
  ///
  /// In en, this message translates to:
  /// **'Light or dark, like your phone'**
  String get themeAutomaticHint;

  /// No description provided for @themeApply.
  ///
  /// In en, this message translates to:
  /// **'Apply this theme'**
  String get themeApply;

  /// No description provided for @themeApplied.
  ///
  /// In en, this message translates to:
  /// **'Theme applied'**
  String get themeApplied;

  /// No description provided for @tryTitle.
  ///
  /// In en, this message translates to:
  /// **'Try your keyboard'**
  String get tryTitle;

  /// No description provided for @tryHint.
  ///
  /// In en, this message translates to:
  /// **'Type a message here…'**
  String get tryHint;

  /// No description provided for @tryNotSelected.
  ///
  /// In en, this message translates to:
  /// **'Keyzavia isn\'t the keyboard in use yet.'**
  String get tryNotSelected;

  /// No description provided for @doneTitle.
  ///
  /// In en, this message translates to:
  /// **'You\'re all set!'**
  String get doneTitle;

  /// No description provided for @doneBody.
  ///
  /// In en, this message translates to:
  /// **'Change your keyboard settings anytime in Profile › Keyboard.'**
  String get doneBody;

  /// No description provided for @doneAction.
  ///
  /// In en, this message translates to:
  /// **'Discover Keyzavia'**
  String get doneAction;

  /// No description provided for @keyboardTitle.
  ///
  /// In en, this message translates to:
  /// **'Keyboard'**
  String get keyboardTitle;

  /// No description provided for @keyboardSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Languages, size, sound, suggestions'**
  String get keyboardSubtitle;

  /// No description provided for @keyboardReady.
  ///
  /// In en, this message translates to:
  /// **'Keyzavia is your keyboard'**
  String get keyboardReady;

  /// No description provided for @keyboardDisabled.
  ///
  /// In en, this message translates to:
  /// **'Keyzavia is turned off'**
  String get keyboardDisabled;

  /// No description provided for @keyboardNotSelected.
  ///
  /// In en, this message translates to:
  /// **'Keyzavia isn\'t the keyboard in use'**
  String get keyboardNotSelected;

  /// No description provided for @homeKeyboardBanner.
  ///
  /// In en, this message translates to:
  /// **'Finish setting up Keyzavia to type with your themes.'**
  String get homeKeyboardBanner;

  /// No description provided for @homeKeyboardAction.
  ///
  /// In en, this message translates to:
  /// **'Set up'**
  String get homeKeyboardAction;

  /// No description provided for @languagesSection.
  ///
  /// In en, this message translates to:
  /// **'Languages'**
  String get languagesSection;

  /// No description provided for @languagesHint.
  ///
  /// In en, this message translates to:
  /// **'Switch between them with the language button above the keys.'**
  String get languagesHint;

  /// No description provided for @sizeSection.
  ///
  /// In en, this message translates to:
  /// **'Size'**
  String get sizeSection;

  /// No description provided for @keyHeight.
  ///
  /// In en, this message translates to:
  /// **'Key height: {percent} %'**
  String keyHeight(int percent);

  /// No description provided for @typingSection.
  ///
  /// In en, this message translates to:
  /// **'Typing'**
  String get typingSection;

  /// No description provided for @suggestionsTitle.
  ///
  /// In en, this message translates to:
  /// **'Suggestions'**
  String get suggestionsTitle;

  /// No description provided for @autocorrectTitle.
  ///
  /// In en, this message translates to:
  /// **'Auto-correction'**
  String get autocorrectTitle;

  /// No description provided for @autoCapitalizeTitle.
  ///
  /// In en, this message translates to:
  /// **'Auto-capitalization'**
  String get autoCapitalizeTitle;

  /// No description provided for @doubleSpaceTitle.
  ///
  /// In en, this message translates to:
  /// **'Double space types a period'**
  String get doubleSpaceTitle;

  /// No description provided for @feedbackSection.
  ///
  /// In en, this message translates to:
  /// **'Sound and vibration'**
  String get feedbackSection;

  /// No description provided for @soundTitle.
  ///
  /// In en, this message translates to:
  /// **'Key sound'**
  String get soundTitle;

  /// No description provided for @volumeLabel.
  ///
  /// In en, this message translates to:
  /// **'Volume'**
  String get volumeLabel;

  /// No description provided for @vibrationTitle.
  ///
  /// In en, this message translates to:
  /// **'Vibration'**
  String get vibrationTitle;

  /// No description provided for @intensityLabel.
  ///
  /// In en, this message translates to:
  /// **'Intensity'**
  String get intensityLabel;

  /// No description provided for @learningSection.
  ///
  /// In en, this message translates to:
  /// **'Learned words'**
  String get learningSection;

  /// No description provided for @learningTitle.
  ///
  /// In en, this message translates to:
  /// **'Learn new words'**
  String get learningTitle;

  /// No description provided for @learningBody.
  ///
  /// In en, this message translates to:
  /// **'The words you keep against a correction. Stored only on this phone.'**
  String get learningBody;

  /// No description provided for @forgetWords.
  ///
  /// In en, this message translates to:
  /// **'Erase learned words and recents'**
  String get forgetWords;

  /// No description provided for @forgetWordsConfirm.
  ///
  /// In en, this message translates to:
  /// **'Erase the learned words and the recent emojis and stickers? This can\'t be undone.'**
  String get forgetWordsConfirm;

  /// No description provided for @forgetWordsAction.
  ///
  /// In en, this message translates to:
  /// **'Erase'**
  String get forgetWordsAction;

  /// No description provided for @forgetWordsDone.
  ///
  /// In en, this message translates to:
  /// **'Learned words and recents erased'**
  String get forgetWordsDone;

  /// No description provided for @tryField.
  ///
  /// In en, this message translates to:
  /// **'Try the keyboard here'**
  String get tryField;

  /// No description provided for @includedThemes.
  ///
  /// In en, this message translates to:
  /// **'Included themes'**
  String get includedThemes;

  /// No description provided for @privacyScreenTitle.
  ///
  /// In en, this message translates to:
  /// **'Privacy'**
  String get privacyScreenTitle;

  /// No description provided for @privacySubtitle.
  ///
  /// In en, this message translates to:
  /// **'Age, statistics, learned words'**
  String get privacySubtitle;

  /// No description provided for @statisticsSection.
  ///
  /// In en, this message translates to:
  /// **'Statistics'**
  String get statisticsSection;

  /// No description provided for @supportTitle.
  ///
  /// In en, this message translates to:
  /// **'Help'**
  String get supportTitle;

  /// No description provided for @supportSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Frequently asked questions'**
  String get supportSubtitle;

  /// No description provided for @faqEnableQ.
  ///
  /// In en, this message translates to:
  /// **'How do I turn on Keyzavia?'**
  String get faqEnableQ;

  /// No description provided for @faqEnableA.
  ///
  /// In en, this message translates to:
  /// **'Open Profile › Keyboard and follow the two steps: turn Keyzavia on in Android\'s settings, then choose it as your keyboard.'**
  String get faqEnableA;

  /// No description provided for @faqWarningQ.
  ///
  /// In en, this message translates to:
  /// **'Why does Android show a warning?'**
  String get faqWarningQ;

  /// No description provided for @faqWarningA.
  ///
  /// In en, this message translates to:
  /// **'Android shows the same warning for every keyboard you add, because a keyboard could technically read what you type. Keyzavia keeps nothing and sends nothing: suggestions are computed on your phone.'**
  String get faqWarningA;

  /// No description provided for @faqPrivacyQ.
  ///
  /// In en, this message translates to:
  /// **'Does Keyzavia read my messages or passwords?'**
  String get faqPrivacyQ;

  /// No description provided for @faqPrivacyA.
  ///
  /// In en, this message translates to:
  /// **'No. The keyboard only sees the field you are typing in. It never saves your messages, passwords or clipboard and never sends what you type to the Internet. In password fields it suggests nothing and learns nothing.'**
  String get faqPrivacyA;

  /// No description provided for @faqSwitchQ.
  ///
  /// In en, this message translates to:
  /// **'How do I go back to another keyboard?'**
  String get faqSwitchQ;

  /// No description provided for @faqSwitchA.
  ///
  /// In en, this message translates to:
  /// **'Long-press the space bar to open Android\'s keyboard list, then choose another keyboard.'**
  String get faqSwitchA;

  /// No description provided for @faqLanguageQ.
  ///
  /// In en, this message translates to:
  /// **'How do I change the language?'**
  String get faqLanguageQ;

  /// No description provided for @faqLanguageA.
  ///
  /// In en, this message translates to:
  /// **'Tap the language button in the bar above the keys. Choose the languages you use in Profile › Keyboard.'**
  String get faqLanguageA;

  /// No description provided for @faqWordsQ.
  ///
  /// In en, this message translates to:
  /// **'Can I erase the words Keyzavia learned?'**
  String get faqWordsQ;

  /// No description provided for @faqWordsA.
  ///
  /// In en, this message translates to:
  /// **'Yes, in Profile › Keyboard › Erase learned words and recents. They are stored only on this phone, like the recent emojis and stickers.'**
  String get faqWordsA;

  /// No description provided for @faqOfflineQ.
  ///
  /// In en, this message translates to:
  /// **'Does Keyzavia work offline?'**
  String get faqOfflineQ;

  /// No description provided for @faqOfflineA.
  ///
  /// In en, this message translates to:
  /// **'Yes. Typing, suggestions and the themes already on your phone work without the Internet. You only need a connection to download new themes.'**
  String get faqOfflineA;

  /// No description provided for @aboutTitle.
  ///
  /// In en, this message translates to:
  /// **'About'**
  String get aboutTitle;

  /// No description provided for @aboutSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Version and licenses'**
  String get aboutSubtitle;

  /// No description provided for @aboutVersion.
  ///
  /// In en, this message translates to:
  /// **'Version {version}'**
  String aboutVersion(String version);

  /// No description provided for @aboutOriginal.
  ///
  /// In en, this message translates to:
  /// **'The logo, themes, stickers and sounds are original Keyzavia creations.'**
  String get aboutOriginal;

  /// No description provided for @aboutLicenses.
  ///
  /// In en, this message translates to:
  /// **'Open source licenses'**
  String get aboutLicenses;

  /// No description provided for @premium.
  ///
  /// In en, this message translates to:
  /// **'Premium'**
  String get premium;

  /// No description provided for @free.
  ///
  /// In en, this message translates to:
  /// **'Free'**
  String get free;

  /// No description provided for @seeAll.
  ///
  /// In en, this message translates to:
  /// **'See all'**
  String get seeAll;

  /// No description provided for @catalogUnavailable.
  ///
  /// In en, this message translates to:
  /// **'Catalog unavailable'**
  String get catalogUnavailable;

  /// No description provided for @catalogUnavailableHint.
  ///
  /// In en, this message translates to:
  /// **'Check your connection. The themes already on your phone still work.'**
  String get catalogUnavailableHint;

  /// No description provided for @retry.
  ///
  /// In en, this message translates to:
  /// **'Try again'**
  String get retry;

  /// No description provided for @catalogOffline.
  ///
  /// In en, this message translates to:
  /// **'Offline · catalog of {date}'**
  String catalogOffline(String date);

  /// No description provided for @sizeKb.
  ///
  /// In en, this message translates to:
  /// **'{size} KB'**
  String sizeKb(String size);

  /// No description provided for @sizeMb.
  ///
  /// In en, this message translates to:
  /// **'{size} MB'**
  String sizeMb(String size);

  /// No description provided for @searchHint.
  ///
  /// In en, this message translates to:
  /// **'Search for a theme'**
  String get searchHint;

  /// No description provided for @popularCategories.
  ///
  /// In en, this message translates to:
  /// **'Popular categories'**
  String get popularCategories;

  /// No description provided for @sortTrending.
  ///
  /// In en, this message translates to:
  /// **'Trending'**
  String get sortTrending;

  /// No description provided for @sortNewest.
  ///
  /// In en, this message translates to:
  /// **'New'**
  String get sortNewest;

  /// No description provided for @sortPopular.
  ///
  /// In en, this message translates to:
  /// **'Most popular'**
  String get sortPopular;

  /// No description provided for @freeThemes.
  ///
  /// In en, this message translates to:
  /// **'Free themes'**
  String get freeThemes;

  /// No description provided for @premiumThemes.
  ///
  /// In en, this message translates to:
  /// **'Premium collection'**
  String get premiumThemes;

  /// No description provided for @studioTitle.
  ///
  /// In en, this message translates to:
  /// **'Create your own theme'**
  String get studioTitle;

  /// No description provided for @studioText.
  ///
  /// In en, this message translates to:
  /// **'Your photo, your colors, your style.'**
  String get studioText;

  /// No description provided for @clearSearch.
  ///
  /// In en, this message translates to:
  /// **'Clear search'**
  String get clearSearch;

  /// No description provided for @allCategories.
  ///
  /// In en, this message translates to:
  /// **'All'**
  String get allCategories;

  /// No description provided for @filterAll.
  ///
  /// In en, this message translates to:
  /// **'All'**
  String get filterAll;

  /// No description provided for @sortBy.
  ///
  /// In en, this message translates to:
  /// **'Sort'**
  String get sortBy;

  /// No description provided for @noResults.
  ///
  /// In en, this message translates to:
  /// **'No theme found'**
  String get noResults;

  /// No description provided for @noResultsHint.
  ///
  /// In en, this message translates to:
  /// **'Try another word or remove a filter.'**
  String get noResultsHint;

  /// No description provided for @resetFilters.
  ///
  /// In en, this message translates to:
  /// **'Reset filters'**
  String get resetFilters;

  /// No description provided for @themeCount.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 theme} other{{count} themes}}'**
  String themeCount(int count);

  /// No description provided for @themeUnavailable.
  ///
  /// In en, this message translates to:
  /// **'This theme is no longer available'**
  String get themeUnavailable;

  /// No description provided for @collectionUnavailable.
  ///
  /// In en, this message translates to:
  /// **'This collection is no longer available'**
  String get collectionUnavailable;

  /// No description provided for @addFavorite.
  ///
  /// In en, this message translates to:
  /// **'Add to favorites'**
  String get addFavorite;

  /// No description provided for @removeFavorite.
  ///
  /// In en, this message translates to:
  /// **'Remove from favorites'**
  String get removeFavorite;

  /// No description provided for @themePreview.
  ///
  /// In en, this message translates to:
  /// **'Preview of {name}'**
  String themePreview(String name);

  /// No description provided for @downloadCount.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =0{Not downloaded yet} =1{1 download} other{{count} downloads}}'**
  String downloadCount(int count);

  /// No description provided for @themeVersion.
  ///
  /// In en, this message translates to:
  /// **'Version {version}'**
  String themeVersion(int version);

  /// No description provided for @premiumIncluded.
  ///
  /// In en, this message translates to:
  /// **'Included in Keyzavia Plus'**
  String get premiumIncluded;

  /// No description provided for @notEnoughSpace.
  ///
  /// In en, this message translates to:
  /// **'Not enough space: free up {size} on your phone.'**
  String notEnoughSpace(String size);

  /// No description provided for @corruptedFile.
  ///
  /// In en, this message translates to:
  /// **'A downloaded file was damaged. Please try again.'**
  String get corruptedFile;

  /// No description provided for @offlineDownload.
  ///
  /// In en, this message translates to:
  /// **'No connection. Try again once you are online.'**
  String get offlineDownload;

  /// No description provided for @downloading.
  ///
  /// In en, this message translates to:
  /// **'Downloading… {percent}%'**
  String downloading(int percent);

  /// No description provided for @downloadAndApply.
  ///
  /// In en, this message translates to:
  /// **'Download and apply'**
  String get downloadAndApply;

  /// No description provided for @updateTheme.
  ///
  /// In en, this message translates to:
  /// **'Update'**
  String get updateTheme;

  /// No description provided for @themeInUse.
  ///
  /// In en, this message translates to:
  /// **'In use by the keyboard'**
  String get themeInUse;

  /// No description provided for @onMyPhone.
  ///
  /// In en, this message translates to:
  /// **'On my phone'**
  String get onMyPhone;

  /// No description provided for @favorites.
  ///
  /// In en, this message translates to:
  /// **'Favorites'**
  String get favorites;

  /// No description provided for @deleteThemeConfirm.
  ///
  /// In en, this message translates to:
  /// **'Delete “{name}” from your phone? You can download it again later.'**
  String deleteThemeConfirm(String name);

  /// No description provided for @delete.
  ///
  /// In en, this message translates to:
  /// **'Delete'**
  String get delete;

  /// No description provided for @themeDeleted.
  ///
  /// In en, this message translates to:
  /// **'Theme deleted'**
  String get themeDeleted;

  /// No description provided for @downloadedThemes.
  ///
  /// In en, this message translates to:
  /// **'Downloaded'**
  String get downloadedThemes;

  /// No description provided for @downloadedEmpty.
  ///
  /// In en, this message translates to:
  /// **'Themes you download from Explore appear here and work offline.'**
  String get downloadedEmpty;

  /// No description provided for @storageUsed.
  ///
  /// In en, this message translates to:
  /// **'Space used: {size}'**
  String storageUsed(String size);

  /// No description provided for @favoritesEmpty.
  ///
  /// In en, this message translates to:
  /// **'No favorites yet'**
  String get favoritesEmpty;

  /// No description provided for @favoritesEmptyHint.
  ///
  /// In en, this message translates to:
  /// **'Tap the heart on a theme to find it here.'**
  String get favoritesEmptyHint;

  /// No description provided for @contentUnavailable.
  ///
  /// In en, this message translates to:
  /// **'This content is no longer available'**
  String get contentUnavailable;

  /// No description provided for @contentSection.
  ///
  /// In en, this message translates to:
  /// **'Emojis, stickers, fonts and sounds'**
  String get contentSection;

  /// No description provided for @download.
  ///
  /// In en, this message translates to:
  /// **'Download'**
  String get download;

  /// No description provided for @emojisTitle.
  ///
  /// In en, this message translates to:
  /// **'Emojis'**
  String get emojisTitle;

  /// No description provided for @emojisSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Favorites shown first in the keyboard'**
  String get emojisSubtitle;

  /// No description provided for @emojisHint.
  ///
  /// In en, this message translates to:
  /// **'Tap an emoji to add it to the keyboard’s favorites; touch and hold for skin tones.'**
  String get emojisHint;

  /// No description provided for @emojiSearchHint.
  ///
  /// In en, this message translates to:
  /// **'Search an emoji'**
  String get emojiSearchHint;

  /// No description provided for @emojiNoResults.
  ///
  /// In en, this message translates to:
  /// **'No emoji found'**
  String get emojiNoResults;

  /// No description provided for @emojiFavoritesEmpty.
  ///
  /// In en, this message translates to:
  /// **'Your favorite emojis will appear here and in the keyboard.'**
  String get emojiFavoritesEmpty;

  /// No description provided for @emojiGroupSmileys.
  ///
  /// In en, this message translates to:
  /// **'Smileys & emotions'**
  String get emojiGroupSmileys;

  /// No description provided for @emojiGroupPeople.
  ///
  /// In en, this message translates to:
  /// **'People'**
  String get emojiGroupPeople;

  /// No description provided for @emojiGroupAnimals.
  ///
  /// In en, this message translates to:
  /// **'Animals & nature'**
  String get emojiGroupAnimals;

  /// No description provided for @emojiGroupFood.
  ///
  /// In en, this message translates to:
  /// **'Food & drink'**
  String get emojiGroupFood;

  /// No description provided for @emojiGroupTravel.
  ///
  /// In en, this message translates to:
  /// **'Travel & places'**
  String get emojiGroupTravel;

  /// No description provided for @emojiGroupActivities.
  ///
  /// In en, this message translates to:
  /// **'Activities'**
  String get emojiGroupActivities;

  /// No description provided for @emojiGroupObjects.
  ///
  /// In en, this message translates to:
  /// **'Objects'**
  String get emojiGroupObjects;

  /// No description provided for @emojiGroupSymbols.
  ///
  /// In en, this message translates to:
  /// **'Symbols'**
  String get emojiGroupSymbols;

  /// No description provided for @emojiGroupFlags.
  ///
  /// In en, this message translates to:
  /// **'Flags'**
  String get emojiGroupFlags;

  /// No description provided for @emojiSkinTones.
  ///
  /// In en, this message translates to:
  /// **'Skin tones'**
  String get emojiSkinTones;

  /// No description provided for @stickersTitle.
  ///
  /// In en, this message translates to:
  /// **'Stickers'**
  String get stickersTitle;

  /// No description provided for @stickersSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Packs to send in your conversations'**
  String get stickersSubtitle;

  /// No description provided for @stickersHint.
  ///
  /// In en, this message translates to:
  /// **'Downloaded packs are in the keyboard and work without Internet.'**
  String get stickersHint;

  /// No description provided for @stickersEmpty.
  ///
  /// In en, this message translates to:
  /// **'No sticker pack yet'**
  String get stickersEmpty;

  /// No description provided for @stickerCount.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 sticker} other{{count} stickers}}'**
  String stickerCount(int count);

  /// No description provided for @stickerPackHint.
  ///
  /// In en, this message translates to:
  /// **'Tap a sticker to add it to the keyboard\'s favorites.'**
  String get stickerPackHint;

  /// No description provided for @stickerPackDownloadHint.
  ///
  /// In en, this message translates to:
  /// **'Download the pack to see all its stickers and send them from the keyboard.'**
  String get stickerPackDownloadHint;

  /// No description provided for @stickerPackDownloaded.
  ///
  /// In en, this message translates to:
  /// **'Pack downloaded: find it in the keyboard'**
  String get stickerPackDownloaded;

  /// No description provided for @deletePackConfirm.
  ///
  /// In en, this message translates to:
  /// **'Delete “{name}” from your phone? Its stickers leave the keyboard; you can download it again.'**
  String deletePackConfirm(String name);

  /// No description provided for @packDeleted.
  ///
  /// In en, this message translates to:
  /// **'Pack deleted'**
  String get packDeleted;

  /// No description provided for @fontsTitle.
  ///
  /// In en, this message translates to:
  /// **'Fonts'**
  String get fontsTitle;

  /// No description provided for @fontsSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Font of the keys and styled text'**
  String get fontsSubtitle;

  /// No description provided for @keyFontSection.
  ///
  /// In en, this message translates to:
  /// **'Font of the keys'**
  String get keyFontSection;

  /// No description provided for @keyFontHint.
  ///
  /// In en, this message translates to:
  /// **'Changes how Keyzavia\'s keys look. Other apps keep their own font.'**
  String get keyFontHint;

  /// No description provided for @themeFont.
  ///
  /// In en, this message translates to:
  /// **'Font of the theme'**
  String get themeFont;

  /// No description provided for @styledTextSection.
  ///
  /// In en, this message translates to:
  /// **'Styled text'**
  String get styledTextSection;

  /// No description provided for @styledTextHint.
  ///
  /// In en, this message translates to:
  /// **'With the Aa button of the keyboard, write with Unicode characters that look bold, italic… They are characters, not a font: some apps show them as boxes, screen readers may read them badly, and they are never offered in password fields.'**
  String get styledTextHint;

  /// No description provided for @styleBold.
  ///
  /// In en, this message translates to:
  /// **'Bold'**
  String get styleBold;

  /// No description provided for @styleItalic.
  ///
  /// In en, this message translates to:
  /// **'Italic'**
  String get styleItalic;

  /// No description provided for @styleScript.
  ///
  /// In en, this message translates to:
  /// **'Script'**
  String get styleScript;

  /// No description provided for @styleCircled.
  ///
  /// In en, this message translates to:
  /// **'Bubbles'**
  String get styleCircled;

  /// No description provided for @styleMono.
  ///
  /// In en, this message translates to:
  /// **'Typewriter'**
  String get styleMono;

  /// No description provided for @styleDouble.
  ///
  /// In en, this message translates to:
  /// **'Outline'**
  String get styleDouble;

  /// No description provided for @soundsTitle.
  ///
  /// In en, this message translates to:
  /// **'Sounds'**
  String get soundsTitle;

  /// No description provided for @soundsSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Sound effects of the keys'**
  String get soundsSubtitle;

  /// No description provided for @themeSound.
  ///
  /// In en, this message translates to:
  /// **'Sound of the theme'**
  String get themeSound;

  /// No description provided for @playSound.
  ///
  /// In en, this message translates to:
  /// **'Listen to {name}'**
  String playSound(String name);

  /// No description provided for @studioIntroTitle.
  ///
  /// In en, this message translates to:
  /// **'Create your own keyboard'**
  String get studioIntroTitle;

  /// No description provided for @studioIntro.
  ///
  /// In en, this message translates to:
  /// **'From a photo, a color or a gradient. Your photos stay on your phone.'**
  String get studioIntro;

  /// No description provided for @studioCreate.
  ///
  /// In en, this message translates to:
  /// **'Create a theme'**
  String get studioCreate;

  /// No description provided for @studioCount.
  ///
  /// In en, this message translates to:
  /// **'{count} of {limit} themes created with the free version'**
  String studioCount(int count, int limit);

  /// No description provided for @studioLimitTitle.
  ///
  /// In en, this message translates to:
  /// **'Limit reached'**
  String get studioLimitTitle;

  /// No description provided for @studioLimitMessage.
  ///
  /// In en, this message translates to:
  /// **'The free version lets you create {limit} themes. Delete one to create another. Keyzavia Plus lets you create as many as you like.'**
  String studioLimitMessage(int limit);

  /// No description provided for @studioNewTheme.
  ///
  /// In en, this message translates to:
  /// **'New theme'**
  String get studioNewTheme;

  /// No description provided for @studioDefaultName.
  ///
  /// In en, this message translates to:
  /// **'My theme {number}'**
  String studioDefaultName(int number);

  /// No description provided for @studioMyCreations.
  ///
  /// In en, this message translates to:
  /// **'My creations'**
  String get studioMyCreations;

  /// No description provided for @studioBackground.
  ///
  /// In en, this message translates to:
  /// **'Background'**
  String get studioBackground;

  /// No description provided for @studioColors.
  ///
  /// In en, this message translates to:
  /// **'Colors'**
  String get studioColors;

  /// No description provided for @studioKeys.
  ///
  /// In en, this message translates to:
  /// **'Keys'**
  String get studioKeys;

  /// No description provided for @studioFont.
  ///
  /// In en, this message translates to:
  /// **'Font'**
  String get studioFont;

  /// No description provided for @studioSound.
  ///
  /// In en, this message translates to:
  /// **'Sounds and vibration'**
  String get studioSound;

  /// No description provided for @studioPhoto.
  ///
  /// In en, this message translates to:
  /// **'Photo'**
  String get studioPhoto;

  /// No description provided for @studioColor.
  ///
  /// In en, this message translates to:
  /// **'Color'**
  String get studioColor;

  /// No description provided for @studioGradient.
  ///
  /// In en, this message translates to:
  /// **'Gradient'**
  String get studioGradient;

  /// No description provided for @studioChoosePhoto.
  ///
  /// In en, this message translates to:
  /// **'Choose a photo'**
  String get studioChoosePhoto;

  /// No description provided for @studioChangePhoto.
  ///
  /// In en, this message translates to:
  /// **'Change photo'**
  String get studioChangePhoto;

  /// No description provided for @studioReframe.
  ///
  /// In en, this message translates to:
  /// **'Reframe'**
  String get studioReframe;

  /// No description provided for @studioReframeHint.
  ///
  /// In en, this message translates to:
  /// **'Move the photo and zoom with two fingers: the frame shows what the keyboard will display.'**
  String get studioReframeHint;

  /// No description provided for @studioPhotoPrivate.
  ///
  /// In en, this message translates to:
  /// **'Your photo stays on your phone: it is never sent anywhere.'**
  String get studioPhotoPrivate;

  /// No description provided for @studioPhotoUnreadable.
  ///
  /// In en, this message translates to:
  /// **'This photo cannot be read. Choose another one.'**
  String get studioPhotoUnreadable;

  /// No description provided for @studioBrightness.
  ///
  /// In en, this message translates to:
  /// **'Brightness'**
  String get studioBrightness;

  /// No description provided for @studioGradientColor.
  ///
  /// In en, this message translates to:
  /// **'Color {number}'**
  String studioGradientColor(int number);

  /// No description provided for @studioAddColor.
  ///
  /// In en, this message translates to:
  /// **'Add a color'**
  String get studioAddColor;

  /// No description provided for @studioLinear.
  ///
  /// In en, this message translates to:
  /// **'Linear'**
  String get studioLinear;

  /// No description provided for @studioRadial.
  ///
  /// In en, this message translates to:
  /// **'Radial'**
  String get studioRadial;

  /// No description provided for @studioAngle.
  ///
  /// In en, this message translates to:
  /// **'Direction'**
  String get studioAngle;

  /// No description provided for @studioKeyColor.
  ///
  /// In en, this message translates to:
  /// **'Keys'**
  String get studioKeyColor;

  /// No description provided for @studioTextColor.
  ///
  /// In en, this message translates to:
  /// **'Letters'**
  String get studioTextColor;

  /// No description provided for @studioSpecialKeyColor.
  ///
  /// In en, this message translates to:
  /// **'Special keys'**
  String get studioSpecialKeyColor;

  /// No description provided for @studioAccentColor.
  ///
  /// In en, this message translates to:
  /// **'Accent'**
  String get studioAccentColor;

  /// No description provided for @studioShape.
  ///
  /// In en, this message translates to:
  /// **'Key shape'**
  String get studioShape;

  /// No description provided for @shapeRounded.
  ///
  /// In en, this message translates to:
  /// **'Rounded'**
  String get shapeRounded;

  /// No description provided for @shapeSquare.
  ///
  /// In en, this message translates to:
  /// **'Square'**
  String get shapeSquare;

  /// No description provided for @shapePill.
  ///
  /// In en, this message translates to:
  /// **'Pill'**
  String get shapePill;

  /// No description provided for @shapeSoft.
  ///
  /// In en, this message translates to:
  /// **'Soft'**
  String get shapeSoft;

  /// No description provided for @shapeCircle.
  ///
  /// In en, this message translates to:
  /// **'Circle'**
  String get shapeCircle;

  /// No description provided for @shapeOutline.
  ///
  /// In en, this message translates to:
  /// **'Outline'**
  String get shapeOutline;

  /// No description provided for @shapeUnderline.
  ///
  /// In en, this message translates to:
  /// **'Underline'**
  String get shapeUnderline;

  /// No description provided for @shapeBubble.
  ///
  /// In en, this message translates to:
  /// **'Bubble'**
  String get shapeBubble;

  /// No description provided for @studioTransparency.
  ///
  /// In en, this message translates to:
  /// **'Key transparency'**
  String get studioTransparency;

  /// No description provided for @studioBorder.
  ///
  /// In en, this message translates to:
  /// **'Border'**
  String get studioBorder;

  /// No description provided for @studioBorderColor.
  ///
  /// In en, this message translates to:
  /// **'Border color'**
  String get studioBorderColor;

  /// No description provided for @studioNone.
  ///
  /// In en, this message translates to:
  /// **'None'**
  String get studioNone;

  /// No description provided for @studioShadow.
  ///
  /// In en, this message translates to:
  /// **'Shadow'**
  String get studioShadow;

  /// No description provided for @studioEffect.
  ///
  /// In en, this message translates to:
  /// **'Press effect'**
  String get studioEffect;

  /// No description provided for @effectPop.
  ///
  /// In en, this message translates to:
  /// **'Pop'**
  String get effectPop;

  /// No description provided for @effectGlow.
  ///
  /// In en, this message translates to:
  /// **'Glow'**
  String get effectGlow;

  /// No description provided for @effectRipple.
  ///
  /// In en, this message translates to:
  /// **'Ripple'**
  String get effectRipple;

  /// No description provided for @studioNoSound.
  ///
  /// In en, this message translates to:
  /// **'No sound'**
  String get studioNoSound;

  /// No description provided for @studioVolume.
  ///
  /// In en, this message translates to:
  /// **'Volume'**
  String get studioVolume;

  /// No description provided for @studioVibration.
  ///
  /// In en, this message translates to:
  /// **'Vibration'**
  String get studioVibration;

  /// No description provided for @studioVibrationStrength.
  ///
  /// In en, this message translates to:
  /// **'Vibration strength'**
  String get studioVibrationStrength;

  /// No description provided for @studioTryKeys.
  ///
  /// In en, this message translates to:
  /// **'Tap the letters to try your keyboard'**
  String get studioTryKeys;

  /// No description provided for @studioSave.
  ///
  /// In en, this message translates to:
  /// **'Save'**
  String get studioSave;

  /// No description provided for @studioApply.
  ///
  /// In en, this message translates to:
  /// **'Apply'**
  String get studioApply;

  /// No description provided for @studioApplied.
  ///
  /// In en, this message translates to:
  /// **'Applied'**
  String get studioApplied;

  /// No description provided for @studioName.
  ///
  /// In en, this message translates to:
  /// **'Theme name'**
  String get studioName;

  /// No description provided for @studioSaved.
  ///
  /// In en, this message translates to:
  /// **'Theme saved'**
  String get studioSaved;

  /// No description provided for @studioApplyNow.
  ///
  /// In en, this message translates to:
  /// **'Do you want to use this theme in the keyboard now?'**
  String get studioApplyNow;

  /// No description provided for @studioDiscardTitle.
  ///
  /// In en, this message translates to:
  /// **'Leave without saving?'**
  String get studioDiscardTitle;

  /// No description provided for @studioDiscardMessage.
  ///
  /// In en, this message translates to:
  /// **'Your changes will be lost.'**
  String get studioDiscardMessage;

  /// No description provided for @studioKeepEditing.
  ///
  /// In en, this message translates to:
  /// **'Keep editing'**
  String get studioKeepEditing;

  /// No description provided for @studioDiscard.
  ///
  /// In en, this message translates to:
  /// **'Leave'**
  String get studioDiscard;

  /// No description provided for @studioDeleteConfirm.
  ///
  /// In en, this message translates to:
  /// **'Delete “{name}”? The theme and its photo will be erased from your phone.'**
  String studioDeleteConfirm(String name);

  /// No description provided for @colorNumber.
  ///
  /// In en, this message translates to:
  /// **'Color {number} of {total}'**
  String colorNumber(int number, int total);

  /// No description provided for @studioFontOverridden.
  ///
  /// In en, this message translates to:
  /// **'The font chosen in Fonts replaces the theme\'s font in the keyboard.'**
  String get studioFontOverridden;

  /// No description provided for @studioUseThemeFont.
  ///
  /// In en, this message translates to:
  /// **'Use the theme\'s font'**
  String get studioUseThemeFont;

  /// No description provided for @studioSoundOverridden.
  ///
  /// In en, this message translates to:
  /// **'The sound chosen in Sounds replaces the theme\'s sound in the keyboard.'**
  String get studioSoundOverridden;

  /// No description provided for @studioUseThemeSound.
  ///
  /// In en, this message translates to:
  /// **'Use the theme\'s sound'**
  String get studioUseThemeSound;

  /// No description provided for @buyFor.
  ///
  /// In en, this message translates to:
  /// **'Buy · {price}'**
  String buyFor(String price);

  /// No description provided for @productPrice.
  ///
  /// In en, this message translates to:
  /// **'{name} · {price}'**
  String productPrice(String name, String price);

  /// No description provided for @notForSale.
  ///
  /// In en, this message translates to:
  /// **'Not for sale right now.'**
  String get notForSale;

  /// No description provided for @simulatedPurchase.
  ///
  /// In en, this message translates to:
  /// **'Simulated purchase: no real payment.'**
  String get simulatedPurchase;

  /// No description provided for @simulatePurchaseTitle.
  ///
  /// In en, this message translates to:
  /// **'Simulate this purchase?'**
  String get simulatePurchaseTitle;

  /// No description provided for @simulateAction.
  ///
  /// In en, this message translates to:
  /// **'Simulate'**
  String get simulateAction;

  /// No description provided for @purchaseDone.
  ///
  /// In en, this message translates to:
  /// **'Purchase confirmed. Enjoy!'**
  String get purchaseDone;

  /// No description provided for @purchasePending.
  ///
  /// In en, this message translates to:
  /// **'Payment pending: it unlocks as soon as Google Play confirms it.'**
  String get purchasePending;

  /// No description provided for @purchaseFailed.
  ///
  /// In en, this message translates to:
  /// **'The purchase could not be confirmed. Try again, or restore your purchases in My purchases.'**
  String get purchaseFailed;

  /// No description provided for @bought.
  ///
  /// In en, this message translates to:
  /// **'Bought'**
  String get bought;

  /// No description provided for @watchVideo.
  ///
  /// In en, this message translates to:
  /// **'Watch a video · free for 24 h'**
  String get watchVideo;

  /// No description provided for @videosLeft.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =0{No video left today} =1{1 video left today} other{{count} videos left today}}'**
  String videosLeft(int count);

  /// No description provided for @unlockedUntil.
  ///
  /// In en, this message translates to:
  /// **'Unlocked until {time}'**
  String unlockedUntil(String time);

  /// No description provided for @rewardWaiting.
  ///
  /// In en, this message translates to:
  /// **'Video watched. The theme unlocks in a moment.'**
  String get rewardWaiting;

  /// No description provided for @rewardNotWatched.
  ///
  /// In en, this message translates to:
  /// **'Watch the video to the end to unlock the theme.'**
  String get rewardNotWatched;

  /// No description provided for @rewardUnavailable.
  ///
  /// In en, this message translates to:
  /// **'No video available right now. Try again later.'**
  String get rewardUnavailable;

  /// No description provided for @themeEnded.
  ///
  /// In en, this message translates to:
  /// **'“{theme}” is no longer included: the keyboard is back to your last free theme.'**
  String themeEnded(String theme);

  /// No description provided for @purchasesTitle.
  ///
  /// In en, this message translates to:
  /// **'My purchases'**
  String get purchasesTitle;

  /// No description provided for @purchasesSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Restore purchases, remove ads'**
  String get purchasesSubtitle;

  /// No description provided for @purchasesEmpty.
  ///
  /// In en, this message translates to:
  /// **'No purchase yet.'**
  String get purchasesEmpty;

  /// No description provided for @restorePurchases.
  ///
  /// In en, this message translates to:
  /// **'Restore my purchases'**
  String get restorePurchases;

  /// No description provided for @restoreHint.
  ///
  /// In en, this message translates to:
  /// **'New phone or reinstall: your Google Play purchases come back.'**
  String get restoreHint;

  /// No description provided for @restoredCount.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =0{No purchase to restore} =1{1 purchase restored} other{{count} purchases restored}}'**
  String restoredCount(int count);

  /// No description provided for @removeAdsTitle.
  ///
  /// In en, this message translates to:
  /// **'Remove ads for good'**
  String get removeAdsTitle;

  /// No description provided for @removeAdsHint.
  ///
  /// In en, this message translates to:
  /// **'One purchase, no more ads in the app. Premium themes stay apart.'**
  String get removeAdsHint;

  /// No description provided for @adsRemoved.
  ///
  /// In en, this message translates to:
  /// **'No ads: thank you for your support!'**
  String get adsRemoved;

  /// No description provided for @rewardsActive.
  ///
  /// In en, this message translates to:
  /// **'Unlocked by a video'**
  String get rewardsActive;

  /// No description provided for @purchaseRefunded.
  ///
  /// In en, this message translates to:
  /// **'Refunded'**
  String get purchaseRefunded;

  /// No description provided for @purchaseCancelled.
  ///
  /// In en, this message translates to:
  /// **'Cancelled'**
  String get purchaseCancelled;

  /// No description provided for @simulated.
  ///
  /// In en, this message translates to:
  /// **'Simulated'**
  String get simulated;

  /// No description provided for @adLabel.
  ///
  /// In en, this message translates to:
  /// **'Ad'**
  String get adLabel;

  /// No description provided for @adChoices.
  ///
  /// In en, this message translates to:
  /// **'Advertising choices'**
  String get adChoices;

  /// No description provided for @adChoicesSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Change your consent to ads'**
  String get adChoicesSubtitle;

  /// No description provided for @plusTitle.
  ///
  /// In en, this message translates to:
  /// **'Keyzavia Plus'**
  String get plusTitle;

  /// No description provided for @plusTagline.
  ///
  /// In en, this message translates to:
  /// **'All of Keyzavia, no ads.'**
  String get plusTagline;

  /// No description provided for @plusSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Your benefits and subscription'**
  String get plusSubtitle;

  /// No description provided for @plusActive.
  ///
  /// In en, this message translates to:
  /// **'Keyzavia Plus is active'**
  String get plusActive;

  /// No description provided for @plusDiscover.
  ///
  /// In en, this message translates to:
  /// **'Discover Keyzavia Plus'**
  String get plusDiscover;

  /// No description provided for @plusBenefitThemes.
  ///
  /// In en, this message translates to:
  /// **'Every premium theme included'**
  String get plusBenefitThemes;

  /// No description provided for @plusBenefitFonts.
  ///
  /// In en, this message translates to:
  /// **'Every font included'**
  String get plusBenefitFonts;

  /// No description provided for @plusBenefitStickers.
  ///
  /// In en, this message translates to:
  /// **'Premium sticker packs'**
  String get plusBenefitStickers;

  /// No description provided for @plusBenefitSounds.
  ///
  /// In en, this message translates to:
  /// **'Advanced key sounds'**
  String get plusBenefitSounds;

  /// No description provided for @plusBenefitNoAds.
  ///
  /// In en, this message translates to:
  /// **'No ads'**
  String get plusBenefitNoAds;

  /// No description provided for @plusBenefitStudio.
  ///
  /// In en, this message translates to:
  /// **'The Studio without limits: themes, gradients, shapes and effects'**
  String get plusBenefitStudio;

  /// No description provided for @plusBenefitNew.
  ///
  /// In en, this message translates to:
  /// **'New content included as soon as it is out'**
  String get plusBenefitNew;

  /// No description provided for @plusPerMonth.
  ///
  /// In en, this message translates to:
  /// **'{price} / month'**
  String plusPerMonth(String price);

  /// No description provided for @plusSubscribe.
  ///
  /// In en, this message translates to:
  /// **'Subscribe'**
  String get plusSubscribe;

  /// No description provided for @plusTerms.
  ///
  /// In en, this message translates to:
  /// **'Monthly subscription, renewed automatically at the price shown and paid with your Google Play account. Cancel it anytime in Google Play: Keyzavia Plus stays active until the end of the paid month. Your one-time purchases stay yours, with or without a subscription.'**
  String get plusTerms;

  /// No description provided for @plusRenews.
  ///
  /// In en, this message translates to:
  /// **'Renews on {date}.'**
  String plusRenews(String date);

  /// No description provided for @plusEnds.
  ///
  /// In en, this message translates to:
  /// **'Cancelled: active until {date}.'**
  String plusEnds(String date);

  /// No description provided for @plusGrace.
  ///
  /// In en, this message translates to:
  /// **'The last payment failed. Update your payment method in Google Play before {date} to keep Keyzavia Plus.'**
  String plusGrace(String date);

  /// No description provided for @plusOnHold.
  ///
  /// In en, this message translates to:
  /// **'On hold: the payment did not go through. Update your payment method in Google Play to restore it.'**
  String get plusOnHold;

  /// No description provided for @plusPending.
  ///
  /// In en, this message translates to:
  /// **'Payment pending: Keyzavia Plus will start as soon as it is confirmed.'**
  String get plusPending;

  /// No description provided for @plusUnavailable.
  ///
  /// In en, this message translates to:
  /// **'The subscription is not available right now.'**
  String get plusUnavailable;

  /// No description provided for @plusManage.
  ///
  /// In en, this message translates to:
  /// **'Manage my subscription'**
  String get plusManage;

  /// No description provided for @plusManageFailed.
  ///
  /// In en, this message translates to:
  /// **'Google Play could not be opened.'**
  String get plusManageFailed;

  /// No description provided for @premiumContentEnded.
  ///
  /// In en, this message translates to:
  /// **'Your premium font or sound is no longer included: the keyboard is back to the default one.'**
  String get premiumContentEnded;

  /// No description provided for @simTitle.
  ///
  /// In en, this message translates to:
  /// **'Google Play simulation (development)'**
  String get simTitle;

  /// No description provided for @simNextPayment.
  ///
  /// In en, this message translates to:
  /// **'Next payment'**
  String get simNextPayment;

  /// No description provided for @simPayment.
  ///
  /// In en, this message translates to:
  /// **'{payment, select, pending{Pending} declined{Declined} other{Accepted}}'**
  String simPayment(String payment);

  /// No description provided for @simEvent.
  ///
  /// In en, this message translates to:
  /// **'{event, select, renew{Renew} payment_declined{Payment declined} hold{Put on hold} recover{Recover} cancel{Cancel} restart{Restart} expire{Expire} pay{Pay} abandon{Abandon} refund{Refund} revoke{Revoke} other{{event}}}'**
  String simEvent(String event);

  /// No description provided for @simInvalid.
  ///
  /// In en, this message translates to:
  /// **'Not possible in the subscription\'s current state.'**
  String get simInvalid;

  /// No description provided for @accountTitle.
  ///
  /// In en, this message translates to:
  /// **'Account'**
  String get accountTitle;

  /// No description provided for @accountSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Optional: keep your favorites and settings'**
  String get accountSubtitle;

  /// No description provided for @accountIntro.
  ///
  /// In en, this message translates to:
  /// **'You do not need an account to use Keyzavia. With one, your favorite themes and keyboard settings are saved, and you find them again on a new phone.'**
  String get accountIntro;

  /// No description provided for @accountEmail.
  ///
  /// In en, this message translates to:
  /// **'E-mail address'**
  String get accountEmail;

  /// No description provided for @accountSendCode.
  ///
  /// In en, this message translates to:
  /// **'Get a code'**
  String get accountSendCode;

  /// No description provided for @accountCodeSent.
  ///
  /// In en, this message translates to:
  /// **'We sent a 6-digit code to {email}. It is valid for 10 minutes.'**
  String accountCodeSent(String email);

  /// No description provided for @accountExisting.
  ///
  /// In en, this message translates to:
  /// **'This address already has a Keyzavia account: the code signs you in to it, and your favorites are added to it.'**
  String get accountExisting;

  /// No description provided for @accountCode.
  ///
  /// In en, this message translates to:
  /// **'Code'**
  String get accountCode;

  /// No description provided for @accountConfirm.
  ///
  /// In en, this message translates to:
  /// **'Confirm'**
  String get accountConfirm;

  /// No description provided for @accountResend.
  ///
  /// In en, this message translates to:
  /// **'Send a new code'**
  String get accountResend;

  /// No description provided for @accountOtherEmail.
  ///
  /// In en, this message translates to:
  /// **'Use another address'**
  String get accountOtherEmail;

  /// No description provided for @accountInvalidEmail.
  ///
  /// In en, this message translates to:
  /// **'This e-mail address is not valid.'**
  String get accountInvalidEmail;

  /// No description provided for @accountTooSoon.
  ///
  /// In en, this message translates to:
  /// **'Wait a minute before asking for a new code.'**
  String get accountTooSoon;

  /// No description provided for @accountWrongCode.
  ///
  /// In en, this message translates to:
  /// **'This code is wrong or has expired.'**
  String get accountWrongCode;

  /// No description provided for @accountReady.
  ///
  /// In en, this message translates to:
  /// **'Done: your account is ready.'**
  String get accountReady;

  /// No description provided for @accountSignedIn.
  ///
  /// In en, this message translates to:
  /// **'Signed in as {email}'**
  String accountSignedIn(String email);

  /// No description provided for @accountSignedInBody.
  ///
  /// In en, this message translates to:
  /// **'Your favorite themes and keyboard settings are saved with your account.'**
  String get accountSignedInBody;

  /// No description provided for @accountSignOut.
  ///
  /// In en, this message translates to:
  /// **'Sign out'**
  String get accountSignOut;

  /// No description provided for @accountSignOutBody.
  ///
  /// In en, this message translates to:
  /// **'Your favorite themes stay with your account and leave this phone. Your keyboard settings stay on this phone.'**
  String get accountSignOutBody;

  /// No description provided for @accountSignedOut.
  ///
  /// In en, this message translates to:
  /// **'You are signed out.'**
  String get accountSignedOut;

  /// No description provided for @accountDelete.
  ///
  /// In en, this message translates to:
  /// **'Delete my account'**
  String get accountDelete;

  /// No description provided for @accountDeleteData.
  ///
  /// In en, this message translates to:
  /// **'Delete my data'**
  String get accountDeleteData;

  /// No description provided for @accountDeleteSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Favorites, settings, consents and statistics kept by Keyzavia'**
  String get accountDeleteSubtitle;

  /// No description provided for @accountDeleteTitle.
  ///
  /// In en, this message translates to:
  /// **'Delete everything?'**
  String get accountDeleteTitle;

  /// No description provided for @accountDeleteBody.
  ///
  /// In en, this message translates to:
  /// **'Your favorites, settings, consents and statistics are erased from Keyzavia\'s server. This cannot be undone. Your purchases stay with your Google Play account. A Keyzavia Plus subscription is not cancelled: cancel it in Google Play.'**
  String get accountDeleteBody;

  /// No description provided for @accountDeleteAction.
  ///
  /// In en, this message translates to:
  /// **'Delete'**
  String get accountDeleteAction;

  /// No description provided for @accountDeleted.
  ///
  /// In en, this message translates to:
  /// **'Your data has been deleted.'**
  String get accountDeleted;

  /// No description provided for @privacyPolicy.
  ///
  /// In en, this message translates to:
  /// **'Privacy policy'**
  String get privacyPolicy;

  /// No description provided for @privacyPolicySubtitle.
  ///
  /// In en, this message translates to:
  /// **'What Keyzavia collects, why, and your rights'**
  String get privacyPolicySubtitle;

  /// No description provided for @privacyPolicyFailed.
  ///
  /// In en, this message translates to:
  /// **'No browser could open the page.'**
  String get privacyPolicyFailed;

  /// No description provided for @inboxTitle.
  ///
  /// In en, this message translates to:
  /// **'News'**
  String get inboxTitle;

  /// No description provided for @inboxEmpty.
  ///
  /// In en, this message translates to:
  /// **'Nothing new for now.'**
  String get inboxEmpty;

  /// No description provided for @inboxAlerts.
  ///
  /// In en, this message translates to:
  /// **'Tell me about news'**
  String get inboxAlerts;

  /// No description provided for @inboxAlertsBody.
  ///
  /// In en, this message translates to:
  /// **'A notification when Keyzavia publishes something new, checked about every {hours} hours.'**
  String inboxAlertsBody(int hours);

  /// No description provided for @inboxAlertsDenied.
  ///
  /// In en, this message translates to:
  /// **'Notifications are turned off for Keyzavia in Android\'s settings.'**
  String get inboxAlertsDenied;

  /// No description provided for @inboxOpenSettings.
  ///
  /// In en, this message translates to:
  /// **'Settings'**
  String get inboxOpenSettings;
}

class _AppLocalizationsDelegate extends LocalizationsDelegate<AppLocalizations> {
  const _AppLocalizationsDelegate();

  @override
  Future<AppLocalizations> load(Locale locale) {
    return SynchronousFuture<AppLocalizations>(lookupAppLocalizations(locale));
  }

  @override
  bool isSupported(Locale locale) => <String>['en', 'fr', 'it'].contains(locale.languageCode);

  @override
  bool shouldReload(_AppLocalizationsDelegate old) => false;
}

AppLocalizations lookupAppLocalizations(Locale locale) {
  // Lookup logic when only language code is specified.
  switch (locale.languageCode) {
    case 'en':
      return AppLocalizationsEn();
    case 'fr':
      return AppLocalizationsFr();
    case 'it':
      return AppLocalizationsIt();
  }

  throw FlutterError(
    'AppLocalizations.delegate failed to load unsupported locale "$locale". This is likely '
    'an issue with the localizations generation tool. Please file an issue '
    'on GitHub with a reproducible sample app and the gen-l10n configuration '
    'that was used.',
  );
}
