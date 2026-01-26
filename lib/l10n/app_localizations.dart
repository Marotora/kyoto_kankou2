import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:intl/intl.dart' as intl;

import 'app_localizations_en.dart';
import 'app_localizations_ja.dart';
import 'app_localizations_ko.dart';
import 'app_localizations_zh.dart';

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
  AppLocalizations(String locale)
    : localeName = intl.Intl.canonicalizedLocale(locale.toString());

  final String localeName;

  static AppLocalizations? of(BuildContext context) {
    return Localizations.of<AppLocalizations>(context, AppLocalizations);
  }

  static const LocalizationsDelegate<AppLocalizations> delegate =
      _AppLocalizationsDelegate();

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
  static const List<Locale> supportedLocales = <Locale>[
    Locale('en'),
    Locale('ja'),
    Locale('ko'),
    Locale('zh'),
  ];

  /// No description provided for @appName.
  ///
  /// In ja, this message translates to:
  /// **'京都市観光案内アプリ'**
  String get appName;

  /// No description provided for @mapTitle.
  ///
  /// In ja, this message translates to:
  /// **'マップ'**
  String get mapTitle;

  /// No description provided for @searchDestination.
  ///
  /// In ja, this message translates to:
  /// **'目的地を検索'**
  String get searchDestination;

  /// No description provided for @arGuideTitle.
  ///
  /// In ja, this message translates to:
  /// **'AR観光ナビ'**
  String get arGuideTitle;

  /// No description provided for @loading.
  ///
  /// In ja, this message translates to:
  /// **'ロード中...'**
  String get loading;

  /// No description provided for @homeTitle.
  ///
  /// In ja, this message translates to:
  /// **'ホーム'**
  String get homeTitle;

  /// No description provided for @settingsTitle.
  ///
  /// In ja, this message translates to:
  /// **'設定'**
  String get settingsTitle;

  /// No description provided for @languageSetting.
  ///
  /// In ja, this message translates to:
  /// **'言語設定'**
  String get languageSetting;

  /// No description provided for @recenterMessage.
  ///
  /// In ja, this message translates to:
  /// **'現在地を追跡します。'**
  String get recenterMessage;

  /// No description provided for @locationNotReady.
  ///
  /// In ja, this message translates to:
  /// **'現在地がまだ取得できていません。'**
  String get locationNotReady;

  /// No description provided for @destinationSetTap.
  ///
  /// In ja, this message translates to:
  /// **'タップした場所を目的地に設定しました。'**
  String get destinationSetTap;

  /// No description provided for @destinationSetSearch.
  ///
  /// In ja, this message translates to:
  /// **'目的地が設定されました。ルートを表示ボタンを押してください。'**
  String get destinationSetSearch;

  /// No description provided for @locationServiceDisabled.
  ///
  /// In ja, this message translates to:
  /// **'位置情報サービスが無効です。有効にしてください。'**
  String get locationServiceDisabled;

  /// No description provided for @locationDenied.
  ///
  /// In ja, this message translates to:
  /// **'位置情報へのアクセスが拒否されました。'**
  String get locationDenied;

  /// No description provided for @locationDeniedForever.
  ///
  /// In ja, this message translates to:
  /// **'位置情報へのアクセスが永久に拒否されています。設定から変更してください。'**
  String get locationDeniedForever;

  /// No description provided for @loadDataFailed.
  ///
  /// In ja, this message translates to:
  /// **'観光地データの読み込みに失敗しました'**
  String get loadDataFailed;

  /// No description provided for @routeDisplayed.
  ///
  /// In ja, this message translates to:
  /// **'ルートが表示されました。'**
  String get routeDisplayed;

  /// No description provided for @routeCoordsNotFound.
  ///
  /// In ja, this message translates to:
  /// **'ルート座標が見つかりませんでした。'**
  String get routeCoordsNotFound;

  /// No description provided for @routeInfoNotFound.
  ///
  /// In ja, this message translates to:
  /// **'APIレスポンスにルート情報が見つかりません。'**
  String get routeInfoNotFound;

  /// No description provided for @routeFailed.
  ///
  /// In ja, this message translates to:
  /// **'ルート取得失敗'**
  String get routeFailed;

  /// No description provided for @routeError.
  ///
  /// In ja, this message translates to:
  /// **'ルート取得エラー'**
  String get routeError;

  /// No description provided for @travelModeCar.
  ///
  /// In ja, this message translates to:
  /// **'車'**
  String get travelModeCar;

  /// No description provided for @travelModePublic.
  ///
  /// In ja, this message translates to:
  /// **'公共'**
  String get travelModePublic;

  /// No description provided for @travelModeWalk.
  ///
  /// In ja, this message translates to:
  /// **'徒歩'**
  String get travelModeWalk;

  /// No description provided for @searching.
  ///
  /// In ja, this message translates to:
  /// **'検索中'**
  String get searching;

  /// No description provided for @showRoute.
  ///
  /// In ja, this message translates to:
  /// **'ルート表示'**
  String get showRoute;

  /// No description provided for @locationGetting.
  ///
  /// In ja, this message translates to:
  /// **'現在地 取得中...'**
  String get locationGetting;

  /// No description provided for @currentLocation.
  ///
  /// In ja, this message translates to:
  /// **'現在地'**
  String get currentLocation;

  /// No description provided for @tapToListen.
  ///
  /// In ja, this message translates to:
  /// **'タップしてAI解説を聞く'**
  String get tapToListen;

  /// No description provided for @routeToHere.
  ///
  /// In ja, this message translates to:
  /// **'ここへルート案内'**
  String get routeToHere;
}

class _AppLocalizationsDelegate
    extends LocalizationsDelegate<AppLocalizations> {
  const _AppLocalizationsDelegate();

  @override
  Future<AppLocalizations> load(Locale locale) {
    return SynchronousFuture<AppLocalizations>(lookupAppLocalizations(locale));
  }

  @override
  bool isSupported(Locale locale) =>
      <String>['en', 'ja', 'ko', 'zh'].contains(locale.languageCode);

  @override
  bool shouldReload(_AppLocalizationsDelegate old) => false;
}

AppLocalizations lookupAppLocalizations(Locale locale) {
  // Lookup logic when only language code is specified.
  switch (locale.languageCode) {
    case 'en':
      return AppLocalizationsEn();
    case 'ja':
      return AppLocalizationsJa();
    case 'ko':
      return AppLocalizationsKo();
    case 'zh':
      return AppLocalizationsZh();
  }

  throw FlutterError(
    'AppLocalizations.delegate failed to load unsupported locale "$locale". This is likely '
    'an issue with the localizations generation tool. Please file an issue '
    'on GitHub with a reproducible sample app and the gen-l10n configuration '
    'that was used.',
  );
}
