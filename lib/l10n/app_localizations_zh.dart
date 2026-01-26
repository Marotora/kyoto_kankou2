// ignore: unused_import
import 'package:intl/intl.dart' as intl;
import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for Chinese (`zh`).
class AppLocalizationsZh extends AppLocalizations {
  AppLocalizationsZh([String locale = 'zh']) : super(locale);

  @override
  String get appName => '京都市观光指南';

  @override
  String get mapTitle => '地图';

  @override
  String get searchDestination => '搜索目的地';

  @override
  String get arGuideTitle => 'AR观光导航';

  @override
  String get loading => '加载中...';

  @override
  String get homeTitle => '主页';

  @override
  String get settingsTitle => '设置';

  @override
  String get languageSetting => '语言设置';

  @override
  String get recenterMessage => '正在追踪当前位置。';

  @override
  String get locationNotReady => '尚未获取到当前位置。';

  @override
  String get destinationSetTap => '已将点击位置设为目的地。';

  @override
  String get destinationSetSearch => '目的地已设置。请点击显示路线按钮。';

  @override
  String get locationServiceDisabled => '定位服务已禁用。请开启定位。';

  @override
  String get locationDenied => '定位权限已被拒绝。';

  @override
  String get locationDeniedForever => '定位权限已被永久拒绝。请在设置中更改。';

  @override
  String get loadDataFailed => '观光数据加载失败';

  @override
  String get routeDisplayed => '路线已显示。';

  @override
  String get routeCoordsNotFound => '未找到路线坐标。';

  @override
  String get routeInfoNotFound => 'API响应中未找到路线信息。';

  @override
  String get routeFailed => '获取路线失败';

  @override
  String get routeError => '获取路线错误';

  @override
  String get travelModeCar => '驾车';

  @override
  String get travelModePublic => '公交';

  @override
  String get travelModeWalk => '步行';

  @override
  String get searching => '搜索中';

  @override
  String get showRoute => '显示路线';

  @override
  String get locationGetting => '正在获取当前位置...';

  @override
  String get currentLocation => '当前位置';

  @override
  String get tapToListen => '点击收听AI讲解';

  @override
  String get routeToHere => '路线指引';
}
