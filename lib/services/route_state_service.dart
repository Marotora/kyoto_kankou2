// lib/services/route_state_service.dart

import '../models/current_route_data.dart';

// ルート情報を保持するシングルトンサービス
class RouteStateService {
  // シングルトンインスタンス
  static final RouteStateService _instance = RouteStateService._internal();

  factory RouteStateService() {
    return _instance;
  }

  RouteStateService._internal();

  // 現在のルートデータ
  CurrentRouteData? _currentRoute;

  CurrentRouteData? get currentRoute => _currentRoute;

  // ルート情報を設定する（マップ画面から呼ばれる）
  void setRoute(CurrentRouteData route) {
    _currentRoute = route;
  }

  // ルート情報をクリアする
  void clearRoute() {
    _currentRoute = null;
  }
}
