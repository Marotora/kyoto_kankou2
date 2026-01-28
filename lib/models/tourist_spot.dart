class TouristSpot {
  final String id;
  final String name;      // 日本語
  final String nameEn;    // 英語
  final String nameKo;    // 韓国語
  final String nameZh;    // 中国語
  final double latitude;
  final double longitude;

  TouristSpot({
    required this.id,
    required this.name,
    required this.nameEn,
    required this.nameKo,
    required this.nameZh,
    required this.latitude,
    required this.longitude,
  });

  factory TouristSpot.fromFirestore(Map<String, dynamic> data, String id) {
    // 🌟 文字列でも数値でも安全に double に変換するヘルパー関数
    double toDouble(dynamic value) {
      if (value is num) return value.toDouble();
      if (value is String) return double.tryParse(value) ?? 0.0;
      return 0.0;
    }

    return TouristSpot(
      id: id,
      // 🌟 フィールド名が 'name_en' でも 'nameEn' でも取れるように工夫
      name: data['name'] ?? '',
      nameEn: data['name_en'] ?? data['nameEn'] ?? data['name'] ?? '',
      nameKo: data['name_ko'] ?? data['nameKo'] ?? data['name'] ?? '',
      nameZh: data['name_zh'] ?? data['nameZh'] ?? data['name'] ?? '',
      latitude: toDouble(data['latitude']),
      longitude: toDouble(data['longitude']),
    );
  }
}
