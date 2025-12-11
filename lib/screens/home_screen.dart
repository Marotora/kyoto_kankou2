// lib/screens/home_screen.dart
import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:kyoto_tourism_app/models/tourist_spot.dart';
import 'package:kyoto_tourism_app/screens/spot_detail_screen.dart'; // 詳細画面をインポート
import 'package:shared_preferences/shared_preferences.dart';
import 'dart:convert';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  List<TouristSpot> _recommendedSpots = [];
  List<TouristSpot> _recentSpots = [];
  List<String> _favoriteSpotIds = [];
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _loadData();
  }

  // --- データ読み込みロジック (省略) ---
  Future<void> _loadData() async {
    setState(() => _isLoading = true);
    await Future.wait([
      _loadRecommendedSpots(),
      _loadRecentVisits(),
      _loadFavorites(),
    ]);
    setState(() => _isLoading = false);
  }

  Future<void> _loadRecommendedSpots() async {
     try {
       final querySnapshot = await FirebaseFirestore.instance
           .collection('tourist_spots')
           .limit(5)
           .get();
       setState(() {
         _recommendedSpots = querySnapshot.docs
             .map((doc) => TouristSpot.fromFirestore(doc.data(), doc.id))
             .toList();
       });
     } catch (e) {
       print('おすすめスポットの読み込みに失敗: $e');
     }
  }

  Future<void> _loadRecentVisits() async {
     try {
       final prefs = await SharedPreferences.getInstance();
       final recentVisitsJson = prefs.getStringList('recent_visits') ?? [];
       
       if (recentVisitsJson.isEmpty) return;

       final List<TouristSpot> spots = [];
       for (var json in recentVisitsJson.take(3)) {
         final data = jsonDecode(json);
         spots.add(TouristSpot.fromFirestore(data, data['id']));
       }
       
       setState(() => _recentSpots = spots);
     } catch (e) {
       print('訪問履歴の読み込みに失敗: $e');
     }
  }

  Future<void> _loadFavorites() async {
     try {
       final prefs = await SharedPreferences.getInstance();
       setState(() {
         _favoriteSpotIds = prefs.getStringList('favorites') ?? [];
       });
     } catch (e) {
       print('お気に入りの読み込みに失敗: $e');
     }
  }

  Future<void> _toggleFavorite(String spotId) async {
     try {
       final prefs = await SharedPreferences.getInstance();
       final favorites = prefs.getStringList('favorites') ?? [];
       
       if (favorites.contains(spotId)) {
         favorites.remove(spotId);
         ScaffoldMessenger.of(context).showSnackBar(
           const SnackBar(content: Text('お気に入りから削除しました')), // 国際化が必要
         );
       } else {
         favorites.add(spotId);
         ScaffoldMessenger.of(context).showSnackBar(
           const SnackBar(content: Text('お気に入りに追加しました')), // 国際化が必要
         );
       }
       
       await prefs.setStringList('favorites', favorites);
       setState(() => _favoriteSpotIds = favorites);
     } catch (e) {
       print('お気に入りの更新に失敗: $e');
     }
  }
  // --- データ読み込みロジックここまで ---


  @override
  Widget build(BuildContext context) {
    // 国際化されたタイトルを使用すべきですが、ここではまだハードコード
    return Scaffold(
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : RefreshIndicator(
              onRefresh: _loadData,
              child: CustomScrollView(
                slivers: [
                  SliverAppBar(
                    expandedHeight: 200.0,
                    floating: false,
                    pinned: true,
                    flexibleSpace: FlexibleSpaceBar(
                      title: const Text(
                        '京都市観光案内', // 国際化が必要
                        style: TextStyle(
                          fontWeight: FontWeight.bold,
                          shadows: [
                            Shadow(
                              offset: Offset(0, 1),
                              blurRadius: 3.0,
                              color: Colors.black45,
                            ),
                          ],
                        ),
                      ),
                      background: Stack(
                        fit: StackFit.expand,
                        children: [
                          Image.network(
                            'https://images.unsplash.com/photo-1493976040374-85c8e12f0c0e',
                            fit: BoxFit.cover,
                            errorBuilder: (context, error, stackTrace) =>
                                Container(
                              decoration: BoxDecoration(
                                gradient: LinearGradient(
                                  begin: Alignment.topLeft,
                                  end: Alignment.bottomRight,
                                  colors: [
                                    Colors.teal.shade400,
                                    Colors.teal.shade700,
                                  ],
                                ),
                              ),
                            ),
                          ),
                          Container(
                            decoration: BoxDecoration(
                              gradient: LinearGradient(
                                begin: Alignment.topCenter,
                                end: Alignment.bottomCenter,
                                colors: [
                                  Colors.transparent,
                                  Colors.black.withOpacity(0.7),
                                ],
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                  SliverToBoxAdapter(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        if (_recentSpots.isNotEmpty)
                          _buildSection(
                            '最近訪れた場所', // 国際化が必要
                            Icons.history,
                            _recentSpots,
                          ),
                        _buildSection(
                          'おすすめスポット', // 国際化が必要
                          Icons.star,
                          _recommendedSpots,
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
    );
  }

  Widget _buildSection(
    String title,
    IconData icon,
    List<TouristSpot> spots,
  ) {
    if (spots.isEmpty) return const SizedBox.shrink();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 24, 16, 12),
          child: Row(
            children: [
              Icon(icon, color: Colors.teal),
              const SizedBox(width: 8),
              Text(
                title,
                style: const TextStyle(
                  fontSize: 20,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ],
          ),
        ),
        SizedBox(
          height: 220,
          child: ListView.builder(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.symmetric(horizontal: 12),
            itemCount: spots.length,
            itemBuilder: (context, index) {
              final spot = spots[index];
              return _buildSpotCard(spot);
            },
          ),
        ),
      ],
    );
  }

  Widget _buildSpotCard(TouristSpot spot) {
    final isFavorite = _favoriteSpotIds.contains(spot.id);

    return Card(
      margin: const EdgeInsets.symmetric(horizontal: 4, vertical: 4),
      elevation: 3,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
      ),
      child: InkWell(
        onTap: () async {
          Navigator.push(
            context,
            MaterialPageRoute(
              // ✅ 修正済み: 正しいクラス名と引数を使用
              builder: (context) => SpotDetailScreen(spot: spot), 
            ),
          );
        },
        borderRadius: BorderRadius.circular(12),
        child: SizedBox(
          width: 160,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Stack(
                children: [
                  ClipRRect(
                    borderRadius: const BorderRadius.vertical(
                      top: Radius.circular(12),
                    ),
                    child: Image.network(
                      spot.imageUrl,
                      height: 120,
                      width: double.infinity,
                      fit: BoxFit.cover,
                      errorBuilder: (context, error, stackTrace) =>
                          Container(
                        height: 120,
                        color: Colors.grey[300],
                        child: const Icon(
                          Icons.image_not_supported,
                          color: Colors.grey,
                          size: 40,
                        ),
                      ),
                    ),
                  ),
                  Positioned(
                    top: 4,
                    right: 4,
                    child: Material(
                      color: Colors.white,
                      shape: const CircleBorder(),
                      elevation: 2,
                      child: InkWell(
                        onTap: () => _toggleFavorite(spot.id),
                        customBorder: const CircleBorder(),
                        child: Padding(
                          padding: const EdgeInsets.all(6),
                          child: Icon(
                            isFavorite ? Icons.favorite : Icons.favorite_border,
                            color: isFavorite ? Colors.red : Colors.grey,
                            size: 20,
                          ),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
              Padding(
                padding: const EdgeInsets.all(8),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      spot.name,
                      style: const TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.bold,
                      ),
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                    ),
                    const SizedBox(height: 4),
                    Text(
                      spot.description,
                      style: TextStyle(
                        fontSize: 11,
                        color: Colors.grey[600],
                      ),
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
