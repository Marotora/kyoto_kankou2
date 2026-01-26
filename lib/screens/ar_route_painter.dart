import 'package:flutter/material.dart';
import 'package:latlong2/latlong.dart';
import 'package:geolocator/geolocator.dart';
import '../utils/ar_calculator.dart'; // パスは適宜調整してください

class ARRoutePainter extends CustomPainter {
  final Position? currentPosition;
  final double heading;
  final List<LatLng> routePoints;
  final ARCalculator calculator;

  ARRoutePainter({
    required this.currentPosition,
    required this.heading,
    required this.routePoints,
    required this.calculator,
  });

  @override
  void paint(Canvas canvas, Size size) {
    // 前述の描画ロジック
  }

  @override
  bool shouldRepaint(covariant ARRoutePainter oldDelegate) {
    // 位置や向きが変わるたびに再描画が必要なので true
    return oldDelegate.currentPosition != currentPosition || 
           oldDelegate.heading != heading;
  }
}
