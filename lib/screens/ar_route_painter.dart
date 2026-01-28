// lib/screens/ar_route_painter.dart

import 'package:flutter/material.dart';
import 'package:geolocator/geolocator.dart';
import 'package:latlong2/latlong.dart' as ll;
import '../utils/ar_calculator.dart';
import 'dart:ui' as ui;

class ARRoutePainter extends CustomPainter {
  final Position? currentPosition;
  final double heading;
  final List<ll.LatLng> routePoints;
  final ARCalculator calculator;

  ARRoutePainter({
    required this.currentPosition,
    required this.heading,
    required this.routePoints,
    required this.calculator,
  });

  @override
  void paint(Canvas canvas, Size size) {
    if (currentPosition == null || routePoints.isEmpty) return;

    // 🌟 ルートの密度と描画範囲の設定
    const double maxVisibleDistance = 50.0; // 50m先まで表示
    const int step = 1; // 全ての点を描画（カクつきを抑える）

    for (int i = 0; i < routePoints.length; i += step) {
      final point = routePoints[i];

      final (distKm, bearing) = calculator.calculateTargetInfo(
        currentPosition!.latitude,
        currentPosition!.longitude,
        point.latitude,
        point.longitude,
      );

      final distance = distKm * 1000;

      // 🌟 近すぎず、遠すぎない範囲を表示
      if (distance > maxVisibleDistance || distance < 1.5) continue;

      final relativeAngle = calculator.calculateARAngleDifference(bearing, heading);

      // 🌟 視野角（FOV）を少し広めに判定
      if (relativeAngle.abs() < 0.8) {
        final x = (relativeAngle * 0.6 + 0.5) * size.width;
        
        // 🌟 遠近感を強調した高さ計算
        // 遠くの点は画面中央寄り、近くの点は画面下に配置
        final normalizeDist = distance / maxVisibleDistance; 
        final y = size.height * (0.6 + (normalizeDist * 0.2));

        // 🌟 距離に応じた透明度（遠くを薄くする）
        final opacity = (1.0 - normalizeDist).clamp(0.0, 1.0);
        
        final paint = Paint()
          ..color = Colors.orangeAccent.withOpacity(opacity)
          ..style = PaintingStyle.fill;

        _drawPerspectiveArrow(canvas, x, y, paint, distance);
      }
    }
  }

  void _drawPerspectiveArrow(Canvas canvas, double x, double y, Paint paint, double distance) {
    // 遠くほど小さく
    double scale = (1.2 - (distance / 60)).clamp(0.2, 1.2);
    double width = 40 * scale;
    double height = 30 * scale;

    ui.Path path = ui.Path();
    // 進行方向を指す鋭い矢印
    path.moveTo(x, y); 
    path.lineTo(x - width / 2, y + height);
    path.lineTo(x, y + height * 0.7); // 少し凹ませて矢印らしく
    path.lineTo(x + width / 2, y + height);
    path.close();

    canvas.drawPath(path, paint);
  }

  @override
  bool shouldRepaint(covariant ARRoutePainter oldDelegate) => true;
}
