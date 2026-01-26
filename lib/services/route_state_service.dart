// lib/services/route_state_service.dart

import 'package:flutter/foundation.dart';
import '../models/current_route_data.dart';
import 'package:kyoto_tourism_app/models/tourist_spot.dart';
import 'package:latlong2/latlong.dart';

class RouteStateService extends ChangeNotifier {
  static final RouteStateService _instance = RouteStateService._internal();

  factory RouteStateService() => _instance;

  RouteStateService._internal();

  CurrentRouteData? _currentRoute;
  CurrentRouteData? get currentRoute => _currentRoute;

  void setRoute(CurrentRouteData route) {
    _currentRoute = route;
    notifyListeners();
  }

  void clearRoute() {
    _currentRoute = null;
    notifyListeners();
  }

  // 🌟 修正ポイント: points を空のリスト [] に変更
  void setDestination(TouristSpot spot, LatLng currentPosition) {
    _currentRoute = CurrentRouteData(
      origin: currentPosition, // 出発地を現在地に設定
      destination: LatLng(spot.latitude, spot.longitude),
      selectedSpot: spot,
      polylinePoints: const [], // まだルートを描画する前なので空のリストを渡す
    );
    notifyListeners(); 
  }
}
