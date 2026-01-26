// ignore: unused_import
import 'package:intl/intl.dart' as intl;
import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for Korean (`ko`).
class AppLocalizationsKo extends AppLocalizations {
  AppLocalizationsKo([String locale = 'ko']) : super(locale);

  @override
  String get appName => '교토시 관광 안내 앱';

  @override
  String get mapTitle => '지도';

  @override
  String get searchDestination => '목적지 검색';

  @override
  String get arGuideTitle => 'AR 관광 내비';

  @override
  String get loading => '로드 중...';

  @override
  String get homeTitle => '홈';

  @override
  String get settingsTitle => '설정';

  @override
  String get languageSetting => '언어 설정';

  @override
  String get recenterMessage => '현재 위치를 추적합니다.';

  @override
  String get locationNotReady => '현재 위치를 아직 가져오지 못했습니다.';

  @override
  String get destinationSetTap => '탭한 위치를 목적지로 설정했습니다.';

  @override
  String get destinationSetSearch => '목적지가 설정되었습니다. 경로 표시 버튼을 눌러주세요.';

  @override
  String get locationServiceDisabled => '위치 정보 서비스가 비활성화되어 있습니다. 활성화해주세요.';

  @override
  String get locationDenied => '위치 정보 접근이 거부되었습니다.';

  @override
  String get locationDeniedForever => '위치 정보 접근이 영구적으로 거부되었습니다. 설정에서 변경해주세요.';

  @override
  String get loadDataFailed => '관광지 데이터 로드에 실패했습니다.';

  @override
  String get routeDisplayed => '경로가 표시되었습니다.';

  @override
  String get routeCoordsNotFound => '경로 좌표를 찾을 수 없습니다.';

  @override
  String get routeInfoNotFound => 'API 응답에서 경로 정보를 찾을 수 없습니다.';

  @override
  String get routeFailed => '경로 가져오기 실패';

  @override
  String get routeError => '경로 가져오기 오류';

  @override
  String get travelModeCar => '자동차';

  @override
  String get travelModePublic => '대중교통';

  @override
  String get travelModeWalk => '도보';

  @override
  String get searching => '검색 중';

  @override
  String get showRoute => '경로 표시';

  @override
  String get locationGetting => '현재 위치 확인 중...';

  @override
  String get currentLocation => '현재 위치';

  @override
  String get tapToListen => '탭하여 AI 설명을 듣기';

  @override
  String get routeToHere => '이곳으로 경로 안내';
}
