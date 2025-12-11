// lib/utils/ar_calculator.dart

import 'package:geolocator/geolocator.dart';
import 'dart:math';

class ARCalculator {
  // 画面の水平視野角 (度) 
  // 一般的なスマートフォンのカメラのFOV（広角レンズでない場合）に基づいて設定。
  static const double _fieldOfView = 65.0; 
  
  /// 角度を 0.0 から 360.0 の範囲に正規化するヘルパー関数
  double _normalizeAngle(double angle) {
    double normalized = angle % 360.0;
    if (normalized < 0) {
      normalized += 360.0;
    }
    return normalized;
  }

  /// 現在地から目的地への距離(Km)と方位角(Bearing)を計算する。
  /// 
  /// @param currentLat 現在地の緯度
  /// @param currentLon 現在地の経度
  /// @param targetLat 目的地の緯度
  /// @param targetLon 目的地の経度
  /// @return (距離Km, 方位角Degree) のタプル
  (double, double) calculateTargetInfo(
    double currentLat, 
    double currentLon, 
    double targetLat, 
    double targetLon
  ) {
    // 距離（Km）: Geolocator.distanceBetween はメートルを返すため、1000で割る
    final distanceKm = Geolocator.distanceBetween(
      currentLat,
      currentLon,
      targetLat,
      targetLon,
    ) / 1000.0; 

    // 方位角（Bearing Degree: 0から360度の北を基準とした角度）
    final targetBearing = Geolocator.bearingBetween(
      currentLat,
      currentLon,
      targetLat,
      targetLon,
    ); 

    // 方位角を正規化して返します
    return (distanceKm, _normalizeAngle(targetBearing));
  }


  /// 画面上のARオブジェクトの相対的な水平位置（角度差）を計算する。
  /// 
  /// @param targetBearing 目的地への方位角 (0-360)
  /// @param currentHeading デバイスが向いている方向 (コンパス, 0-360)
  /// @return 画面上の相対位置 (float, -1.0から1.0)
  double calculateARAngleDifference(
      double targetBearing, 
      double currentHeading
  ) {
    // 1. 角度差（Angular Difference）の計算: -180度から+180度の範囲に収める
    double angleDifference = targetBearing - currentHeading;
    
    // 角度差を -180度〜+180度の範囲に調整
    if (angleDifference > 180.0) {
      angleDifference -= 360.0;
    } else if (angleDifference < -180.0) {
      angleDifference += 360.0;
    }
    
    // 2. 画面上の相対位置への変換
    // 角度差を視野角の半分で割ることで、相対位置 [-1.0, 1.0] に変換します。
    // 例: +32.5度差は +1.0 (画面右端)、-32.5度差は -1.0 (画面左端)
    return angleDifference / (_fieldOfView / 2.0);
  }
}
