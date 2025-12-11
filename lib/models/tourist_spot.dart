class TouristSpot {
  final String id; // ドキュメントID
  final String name;
  final String description;
  final double latitude;
  final double longitude;
  final String imageUrl; // 画像URL

  TouristSpot({
    required this.id,
    required this.name,
    required this.description,
    required this.latitude,
    required this.longitude,
    required this.imageUrl,
  });

  // Firebase Firestore の DocumentSnapshot から TouristSpot オブジェクトを作成するファクトリコンストラクタ
  factory TouristSpot.fromFirestore(Map<String, dynamic> data, String id) {
    return TouristSpot(
      id: id,
      name: data['name'] as String,
      description: data['description'] as String,
      latitude: (data['latitude'] as num).toDouble(),
      longitude: (data['longitude'] as num).toDouble(),
      imageUrl: data['imageUrl'] as String,
    );
  }

  // TouristSpot オブジェクトを Firestore に保存できる形式に変換するメソッド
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
