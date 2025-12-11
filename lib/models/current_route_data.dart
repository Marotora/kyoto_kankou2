// lib/models/current_route_data.dart

import 'package:latlong2/latlong.dart';
import 'package:kyoto_tourism_app/models/tourist_spot.dart';

// 現在のナビゲーションルートの情報を保持するクラス
class CurrentRouteData {
  final LatLng origin; // 始点
  final LatLng destination; // 終点
  final List<LatLng> polylinePoints; // ルートの線を描画するための座標リスト
  final TouristSpot? selectedSpot; // 目的地が観光スポットの場合のスポットデータ

  CurrentRouteData({
    required this.origin,
    required this.destination,
    required this.polylinePoints,
    this.selectedSpot,
  });
}