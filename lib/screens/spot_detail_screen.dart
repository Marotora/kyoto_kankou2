import 'package:flutter/material.dart';
import 'package:kyoto_tourism_app/models/tourist_spot.dart'; // ★追加: 作成したデータモデルをインポート
import 'package:latlong2/latlong.dart';
import 'package:kyoto_tourism_app/services/route_state_service.dart'; // ★必須
import 'package:kyoto_tourism_app/l10n/app_localizations.dart'; // ★多言語化用

class SpotDetailScreen extends StatelessWidget {
  final TouristSpot spot; // 表示する観光地情報を受け取る
  final LatLng? currentLocation;

  const SpotDetailScreen({
    super.key, 
    required this.spot, 
    this.currentLocation, 
  });

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(spot.name), // 観光地の名前をApp Barに表示
      ),
      body: SingleChildScrollView( // 内容が長い場合にスクロール可能にする
        padding: const EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start, // 左揃え
          children: [
            if (spot.imageUrl.isNotEmpty) // 画像URLがあれば表示
              Image.network(
                spot.imageUrl,
                height: 200,
                width: double.infinity,
                fit: BoxFit.cover,
                errorBuilder: (context, error, stackTrace) =>
                    Container( // 画像読み込み失敗時の表示
                  height: 200,
                  width: double.infinity,
                  color: Colors.grey[200],
                  child: Icon(Icons.image_not_supported, color: Colors.grey),
                ),
              ),
            const SizedBox(height: 16),
            Text(
              spot.name,
              style: const TextStyle(
                fontSize: 24,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              spot.description,
              style: const TextStyle(fontSize: 16),
            ),
            const SizedBox(height: 16),
            // マップへのリンクなど、追加情報をここに追加可能
            Text(
              '緯度: ${spot.latitude.toStringAsFixed(4)}',
              style: const TextStyle(fontSize: 14, color: Colors.grey),
            ),
            Text(
              '経度: ${spot.longitude.toStringAsFixed(4)}',
              style: const TextStyle(fontSize: 14, color: Colors.grey),
            ),
            const SizedBox(height: 24),

            // ★ルート案内ボタンセクション
            Center(
              child: ElevatedButton.icon(
                onPressed: () {
                  // 1. RouteStateService に目的地をセット（これでAR画面がフィルタリングされる）
                 RouteStateService().setDestination(
            spot, 
            currentLocation ?? LatLng(spot.latitude, spot.longitude)
          ); 

          Navigator.pop(context, LatLng(spot.latitude, spot.longitude));
                },
                icon: const Icon(Icons.alt_route),
                label: Text(
                  AppLocalizations.of(context)!.routeToHere, // 🌟 翻訳適用
                  style: const TextStyle(fontSize: 18),
                ),
                style: ElevatedButton.styleFrom(
                  padding: const EdgeInsets.symmetric(horizontal: 30, vertical: 15),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(10),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
