import 'package:flutter/material.dart';
import 'package:kyoto_tourism_app/models/tourist_spot.dart'; // ★追加: 作成したデータモデルをインポート
import 'package:latlong2/latlong.dart';

class SpotDetailScreen extends StatelessWidget {
  final TouristSpot spot; // 表示する観光地情報を受け取る

  const SpotDetailScreen({super.key, required this.spot});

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

            // ★ここからルート案内ボタンの追加
            Center( // ボタンを中央に配置
              child: ElevatedButton.icon(
                onPressed: () {
                  // Navigator.pop で元の画面に戻りつつ、データを渡す
                  Navigator.pop(
                    context,
                    LatLng(spot.latitude, spot.longitude), // 目的地の緯度経度を渡す
                  );
                },
                icon: const Icon(Icons.alt_route), // ルートアイコン
                label: const Text(
                  'ここへルート案内',
                  style: TextStyle(fontSize: 18),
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
