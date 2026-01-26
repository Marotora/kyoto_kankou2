import 'package:cloud_firestore/cloud_firestore.dart';

class TouristSpot {
  final String id;
  final String name;
  final String description;
  final double latitude;
  final double longitude;
  final String imageUrl;

  TouristSpot({
    required this.id,
    required this.name,
    required this.description,
    required this.latitude,
    required this.longitude,
    required this.imageUrl,
  });

  factory TouristSpot.fromFirestore(Map<String, dynamic> data, String id) {
    return TouristSpot(
      id: id,
      // 🌟 超安全な取り出し方: as String を使わず .toString() を使う
      name: (data['name'] ?? '名前なし').toString(),
      description: (data['description'] ?? '').toString(),
      latitude: (data['latitude'] is num) ? (data['latitude'] as num).toDouble() : 0.0,
      longitude: (data['longitude'] is num) ? (data['longitude'] as num).toDouble() : 0.0,
      imageUrl: (data['imageUrl'] ?? '').toString(),
    );
  }

  Map<String, dynamic> toFirestore() {
    return {
      'name': name,
      'description': description,
      'latitude': latitude,
      'longitude': longitude,
      'imageUrl': imageUrl,
    };
  }
}
