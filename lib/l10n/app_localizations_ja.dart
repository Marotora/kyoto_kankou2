// ignore: unused_import
import 'package:intl/intl.dart' as intl;
import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for Japanese (`ja`).
class AppLocalizationsJa extends AppLocalizations {
  AppLocalizationsJa([String locale = 'ja']) : super(locale);

  @override
  String get appName => '京都市観光案内アプリ';

  @override
  String get mapTitle => 'マップ';

  @override
  String get searchDestination => '目的地を検索';

  @override
  String get arGuideTitle => 'AR観光ナビ';

  @override
  String get loading => 'ロード中...';

  @override
  String get homeTitle => 'ホーム';

  @override
  String get settingsTitle => '設定';

  @override
  String get languageSetting => '言語設定';

  @override
  String get recenterMessage => '現在地を追跡します。';

  @override
  String get locationNotReady => '現在地がまだ取得できていません。';

  @override
  String get destinationSetTap => 'タップした場所を目的地に設定しました。';

  @override
  String get destinationSetSearch => '目的地が設定されました。ルートを表示ボタンを押してください。';

  @override
  String get locationServiceDisabled => '位置情報サービスが無効です。有効にしてください。';

  @override
  String get locationDenied => '位置情報へのアクセスが拒否されました。';

  @override
  String get locationDeniedForever => '位置情報へのアクセスが永久に拒否されています。設定から変更してください。';

  @override
  String get loadDataFailed => '観光地データの読み込みに失敗しました';

  @override
  String get routeDisplayed => 'ルートが表示されました。';

  @override
  String get routeCoordsNotFound => 'ルート座標が見つかりませんでした。';

  @override
  String get routeInfoNotFound => 'APIレスポンスにルート情報が見つかりません。';

  @override
  String get routeFailed => 'ルート取得失敗';

  @override
  String get routeError => 'ルート取得エラー';

  @override
  String get travelModeCar => '車';

  @override
  String get travelModePublic => '公共';

  @override
  String get travelModeWalk => '徒歩';

  @override
  String get searching => '検索中';

  @override
  String get showRoute => 'ルート表示';

  @override
  String get locationGetting => '現在地 取得中...';

  @override
  String get currentLocation => '現在地';

  @override
  String get tapToListen => 'タップしてAI解説を聞く';

  @override
  String get routeToHere => 'ここへルート案内';
}
