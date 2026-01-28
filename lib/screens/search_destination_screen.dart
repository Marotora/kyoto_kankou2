// lib/screens/search_destination_screen.dart

import 'package:flutter/material.dart';
import 'dart:convert';
import 'package:http/http.dart' as http;
import 'package:latlong2/latlong.dart';
// import 'package:cloud_firestore/cloud_firestore.dart'; // ★ 削除
import '../models/tourist_spot.dart';
import '../secrets.dart';

// LatLng 型を ORSLatLng として使用
typedef ORSLatLng = LatLng; 

// 検索結果のデータモデル
class SearchResultPlace {
  final String name;
  final String subtitle;
  final ORSLatLng location; // latlong2のLatLng型
  // final TouristSpot? spotData; // ★ 削除: Firestoreデータがなくなったため

  SearchResultPlace({
    required this.name,
    required this.subtitle,
    required this.location,
    // this.spotData, // ★ 削除
  });
}

class SearchDestinationScreen extends StatefulWidget {
  const SearchDestinationScreen({super.key});

  @override
  State<SearchDestinationScreen> createState() => _SearchDestinationScreenState();
}

class _SearchDestinationScreenState extends State<SearchDestinationScreen> {
  final TextEditingController _searchController = TextEditingController();
  List<SearchResultPlace> _searchResults = [];
  bool _isLoading = false;
  
  // List<TouristSpot> _allSpots = []; // ★ 削除: Firestoreデータがなくなったため

  @override
  void initState() {
    super.initState();
    // _loadAllSpots(); // ★ 削除
    _searchController.addListener(_onSearchChanged);
  }

  @override
  void dispose() {
    _searchController.removeListener(_onSearchChanged);
    _searchController.dispose();
    super.dispose();
  }
  
  // ★ 削除: Firestoreからのデータロードは不要
  /*
  Future<void> _loadAllSpots() async {
    // ...
  }
  */

  void _onSearchChanged() {
    // 2文字以上入力されたら検索を実行
    if (_searchController.text.length >= 2) {
      _filterPlaces(_searchController.text);
    } else {
      setState(() {
        _searchResults = [];
      });
    }
  }

  // ★ 検索ロジックをORS Autocompleteのみに修正
  Future<void> _filterPlaces(String query) async {
    if (query.length < 2) {
      setState(() => _searchResults = []);
      return;
    }
    
    setState(() {
      _isLoading = true;
    });

    // OpenRouteService (ORS) で検索 (オートコンプリート)
    final List<SearchResultPlace> orsResults = await _searchOpenRouteService(query);

    setState(() {
      // ORSの結果を直接表示
      _searchResults = orsResults;
      _isLoading = false;
    });
  }

  // ★ 削除: Firestore検索は不要
  /*
  Future<List<SearchResultPlace>> _searchFirestore(String query) async {
    return [];
  }
  */

  // OpenRouteServiceで場所を検索 (autocompleteエンドポイントを使用)
  Future<List<SearchResultPlace>> _searchOpenRouteService(String query) async {
    final uri = Uri.https(
      'api.openrouteservice.org',
      // geocode/autocomplete に変更することで候補を多く出す
      '/geocode/autocomplete', 
      {
        'api_key': openRouteServiceApiKey,
        'text': query,
        'boundary.country': 'JP',
        // 境界線パラメーターを削除し、より広範囲の候補を許容
        // 💡 補足: 特定の都市（京都）の候補を優先したい場合は、
        // 'focus.point.lat': '35.0116', 'focus.point.lon': '135.7681' を追加すると良い
      },
    );

    try {
      final response = await http.get(uri);
      if (response.statusCode == 200) {
        final data = json.decode(response.body);
        final features = data['features'] as List;

        return features.map<SearchResultPlace>((feature) {
          final properties = feature['properties'];
          final coordinates = feature['geometry']['coordinates'] as List; // [lon, lat]

          // 緯度経度を ORSLatLng (latlong2のLatLng) に変換 (coordinates[1]=lat, coordinates[0]=lon)
          final location = ORSLatLng(coordinates[1], coordinates[0]); 

          return SearchResultPlace(
            name: properties['name'] ?? '名前なし',
            subtitle: properties['locality'] ?? properties['label'] ?? '詳細なし', 
            location: location,
            // spotData: null, // ★ 削除
          );
        }).toList();
      } else {
        print('OpenRouteService検索失敗 - ステータスコード: ${response.statusCode}');
      }
    } catch (e) {
      print('OpenRouteService検索エラー: $e');
    }
    return [];
  }
  

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('目的地を検索'),
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.all(8.0),
            child: TextField(
              controller: _searchController,
              decoration: const InputDecoration(
                labelText: '地名を入力',
                border: OutlineInputBorder(),
                suffixIcon: Icon(Icons.search),
              ),
            ),
          ),
          if (_isLoading)
            const Padding(
              padding: EdgeInsets.all(8.0),
              child: LinearProgressIndicator(),
            ),
          Expanded(
            child: ListView.builder(
              itemCount: _searchResults.length,
              itemBuilder: (context, index) {
                final place = _searchResults[index];
                
                final latLng = place.location; 

                return ListTile(
                  title: Text(place.name),
                  subtitle: Text(place.subtitle),
                  onTap: () async {
                  // 選択した場所を TouristSpot に変換して返す
                  final spotToReturn = TouristSpot(
                    id: 'ors_${place.location.latitude}_${place.location.longitude}', // 一意のIDを生成
                    name: place.name,
                    // 🌟 以下の多言語用引数を追加してエラーを解消
                    nameEn: place.name, 
                    nameKo: place.name,
                    nameZh: place.name,
                    latitude: latLng.latitude, 
                    longitude: latLng.longitude, 
                  );
                  
                  // 選択したスポット情報を前の画面 (map_screen.dart) に返す
                  Navigator.pop(context, spotToReturn);
                },
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}