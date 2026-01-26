// lib/screens/map_screen.dart

import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart'; 
import 'package:latlong2/latlong.dart';
import 'package:geolocator/geolocator.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:kyoto_tourism_app/models/tourist_spot.dart';
import 'package:kyoto_tourism_app/screens/spot_detail_screen.dart';
import 'package:kyoto_tourism_app/screens/search_destination_screen.dart';
import 'package:kyoto_tourism_app/screens/ar_screen.dart';
import 'package:http/http.dart' as http;
import 'dart:convert';
import 'package:kyoto_tourism_app/secrets.dart'; // ★★★ 適切なAPIキーが定義されているか確認 ★★★
import 'dart:async';
import 'package:flutter_polyline_points/flutter_polyline_points.dart';
import 'package:kyoto_tourism_app/l10n/app_localizations.dart';

// --- 新しく追加・インポートするファイル ---
import 'package:kyoto_tourism_app/models/current_route_data.dart';
import 'package:kyoto_tourism_app/services/route_state_service.dart';
// ★★★ WebViewScreen のインポートを追加 ★★★
import 'web_view_screen.dart'; 
// ----------------------------------------

// LatLngBounds は latlong2 パッケージから自動的に利用可能です

class MapScreen extends StatefulWidget {
  const MapScreen({super.key});

  @override
  State<MapScreen> createState() => _MapScreenState();
}

class _MapScreenState extends State<MapScreen> {

  LatLng? _currentLocation;
  final MapController _mapController = MapController();
  bool _isFollowing = true;
  StreamSubscription<Position>? _positionStreamSubscription;

  List<Marker> _touristSpotMarkers = [];
  
  // ★★★ ルート情報をローカルステートからサービス経由に切り替える ★★★
  // LatLng? _destinationLocation; -> サービスから取得
  // List<LatLng> _routePoints = []; -> サービスから取得
  // TouristSpot? _selectedDestinationSpot; -> サービスから取得

  // ルート探索中のローディング状態のみローカルで保持
  bool _isLoadingRoute = false; 
  String _travelMode = 'driving-car';

  // ルート状態サービスのインスタンス
  final RouteStateService _routeService = RouteStateService();
  
  // 現在のルート情報をサービスから取得するゲッター
  CurrentRouteData? get _currentRouteData => _routeService.currentRoute;
  LatLng? get _destinationLocation => _currentRouteData?.destination;
  List<LatLng> get _routePoints => _currentRouteData?.polylinePoints ?? [];
  TouristSpot? get _selectedDestinationSpot => _currentRouteData?.selectedSpot;

  bool _isInitialPositionDetermined = false;
  @override
  void initState() {
    super.initState();

    //_determinePosition();
    //_determinePosition() と _loadTouristSpots() は didChangeDependencies に移動
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    
    // 観光地のロード
    _loadTouristSpots();
    
    // ★★★ 画面に戻ってきたときにルート情報を復元 ★★★
    // Future.microtask を使用して、ビルド完了後にマップを移動させる
    if (!_isInitialPositionDetermined) {
      _determinePosition();
      _isInitialPositionDetermined = true;
    
    }
  }
  
  // マップをルート全体にフィットさせるヘルパー関数
  void _fitMapToRoute(LatLng? origin, LatLng? destination) {
    if (origin != null && destination != null) {
      final bounds = LatLngBounds(origin, destination);
      _mapController.fitCamera(
        CameraFit.bounds(
          bounds: bounds,
          padding: const EdgeInsets.all(50),
        ),
      );
    }
  }


  void _recenterMap() {
    // 💡 国際化テキストを取得
    final l10n = AppLocalizations.of(context)!;
    
    if (_currentLocation != null) {
      setState(() {
        _isFollowing = true;
      });
      _mapController.move(_currentLocation!, 15.0);
      if (mounted) {
        // ✅ 国際化テキスト
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(l10n.recenterMessage)), 
        );
      }
    } else {
      if (mounted) {
        // ✅ 国際化テキスト
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(l10n.locationNotReady)), 
        );
      }
    }
  }

  void _setDestinationFromTap(TapPosition tapPosition, LatLng latLng) {
    // 💡 国際化テキストを取得
    final l10n = AppLocalizations.of(context)!;
    
    if (_currentLocation == null) {
      if (mounted) {
        // ✅ 国際化テキスト
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(l10n.locationNotReady)),
        );
      }
      return;
    }
    
    // ★★★ サービスをクリアし、ルートを再取得 ★★★
    _routeService.clearRoute();
    setState(() { /* _routePoints や _destinationLocation はゲッターで取得されるため、ここでは不要 */ });
    
    _getRoute(latLng, _travelMode, selectedSpot: null); // selectedSpot は null
    
    if (mounted) {
      // ✅ 国際化テキスト
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(l10n.destinationSetTap)),
      );
    }
  }

  Future<void> _navigateToSearch() async {
    final TouristSpot? selectedSpot = await Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => const SearchDestinationScreen(),
      ),
    );

    // 💡 国際化テキストを取得
    final l10n = AppLocalizations.of(context)!;

    if (selectedSpot != null) {
      // ★★★ サービスをクリアし、ルートを再取得 ★★★
      _routeService.clearRoute();
      setState(() { /* ゲッターが値を更新する */ });
      
      final destination = LatLng(selectedSpot.latitude, selectedSpot.longitude);
      _mapController.move(destination, 15.0);
      _getRoute(destination, _travelMode, selectedSpot: selectedSpot);
      
      if (mounted) {
        // ✅ 国際化テキスト
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(l10n.destinationSetSearch),
          ),
        );
      }
    }
  }
  
  // ... _determinePosition() のコードは変更なし ...
// lib/screens/map_screen.dart の _determinePosition() メソッド全体

Future<void> _determinePosition() async {

  // 1. 既存ストリームをキャンセル (重複防止とAR画面からの復帰時の処理)
  _positionStreamSubscription?.cancel();
  _positionStreamSubscription = null;

  // 💡 国際化テキストを取得
  final l10n = AppLocalizations.of(context)!;

  // 2. 権限チェックに必要な変数を定義
  bool serviceEnabled;
  LocationPermission permission;

  // サービス有効性のチェック
  serviceEnabled = await Geolocator.isLocationServiceEnabled();
  if (!serviceEnabled) {
    print('DEBUG: Location service is DISABLED');
    if(mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(l10n.locationServiceDisabled)),
      );
    }
    return Future.error('Location services are disabled.');
  }

  // 権限のチェック
  permission = await Geolocator.checkPermission();
  if (permission == LocationPermission.denied) {
    print('DEBUG: Location permission is DENIED, requesting...');
    permission = await Geolocator.requestPermission();
    if (permission == LocationPermission.denied) {
      print('DEBUG: Location permission was DENIED after request');
      if(mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(l10n.locationDenied)),
        );
      }
      return Future.error('Location permissions are denied');
    }
  }

  if (permission == LocationPermission.deniedForever) {
    if(mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(l10n.locationDeniedForever)),
      );
    }
    return Future.error(
        'Location permissions are permanently denied, we cannot request permissions.');
  }

  // ★★★ 3. 権限がある場合のみ、ストリームを一度だけ開始する ★★★
  const LocationSettings locationSettings = LocationSettings(
    accuracy: LocationAccuracy.high,
    distanceFilter: 1,
  );

  _positionStreamSubscription = Geolocator.getPositionStream(
    locationSettings: locationSettings,
  ).listen((Position position) {
    if (!mounted) return;
    print('DEBUG: Position received: ${position.latitude}, ${position.longitude}');
    setState(() {
      _currentLocation = LatLng(position.latitude, position.longitude);
      if (_isFollowing) {
        _mapController.move(_currentLocation!, 15.0);
      }
    });
    print('DEBUG: Position stream started.');
  });
}

  Future<void> _loadTouristSpots() async {
    // 💡 国際化テキストを取得
    final l10n = AppLocalizations.of(context)!;
    
    // ... (観光地読み込みのコードは変更なし。ただし、ルート設定の setState は変更あり)
    try {
      final querySnapshot =
          await FirebaseFirestore.instance.collection('tourist_spots').get();
      final List<Marker> markers = [];
      for (var doc in querySnapshot.docs) {
        final data = doc.data();
        final spot = TouristSpot.fromFirestore(data, doc.id);

        markers.add(
          Marker(
            point: LatLng(spot.latitude, spot.longitude),
            width: 100,
            height: 100,
            child: GestureDetector(
              onTap: () async {
                final LatLng? destination = await Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (context) => SpotDetailScreen(
                      spot: spot,
                      currentLocation: _currentLocation,
                      ),
                  ),
                );
                if (destination != null) {
                  // ★★★ スポット選択時のルート設定ロジックを変更 ★★★
                  _routeService.clearRoute();
                  setState(() { /* ゲッターが値を更新する */ });
                  _getRoute(destination, _travelMode, selectedSpot: spot);
                }
              },
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Icon(Icons.location_pin,
                      color: Colors.red, size: 40),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 3, vertical: 1),
                      decoration: BoxDecoration(
                        color: Colors.white70,
                        borderRadius: BorderRadius.circular(3),
                      ),
                    child: Text(
                      spot.name,
                      style: const TextStyle(
                        color: Colors.black,
                        fontSize: 10,
                        fontWeight: FontWeight.bold,
                      ),
                      textAlign: TextAlign.center,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                ],
              ),
            ),
          ),
        );
      }
      if (mounted) {
        setState(() {
          _touristSpotMarkers = markers;
        });
      }
    } catch (e) {
      print('観光地データの読み込みに失敗しました: $e');
      if (mounted) {
        // ✅ 国際化テキスト
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('${l10n.loadDataFailed}: ${e.toString()}')),
        );
      }
    }
  }

  // selectedSpot パラメータを追加
  Future<void> _getRoute(LatLng destination, String travelMode, {TouristSpot? selectedSpot}) async {
    // 💡 国際化テキストを取得
    final l10n = AppLocalizations.of(context)!;
    
    // ... (ルート取得のコードは変更なし)
    if (_currentLocation == null) {
      if (mounted) {
        // ✅ 国際化テキスト
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(l10n.locationNotReady)),
        );
      }
      return;
    }

    setState(() {
      _isLoadingRoute = true;
      // _routePoints はサービスから取得されるため、ここではクリアしない
    });

    try {
      final Uri uri = Uri.https(
          'api.openrouteservice.org', '/v2/directions/$travelMode', {
        'geometry': 'true',
        'geometry_simplify': 'false',
      });
      final String apiKey = openRouteServiceApiKey;

      final Map<String, dynamic> body = {
        "coordinates": [
          [_currentLocation!.longitude, _currentLocation!.latitude],
          [destination.longitude, destination.latitude]
        ]
      };

      final response = await http.post(
        uri,
        headers: {
          'Authorization': apiKey,
          'Content-Type': 'application/json',
        },
        body: json.encode(body),
      );

      if (response.statusCode == 200) {
        final Map<String, dynamic> data = json.decode(response.body);
        if (data.containsKey('routes') &&
            data['routes'] is List &&
            data['routes'].isNotEmpty) {
          final routeData = data['routes'][0];
          final List<LatLng> parsedCoordinates = [];

          // ... ルートのデコードロジックは変更なし ...
          if (routeData.containsKey('geometry')) {
            final geometry = routeData['geometry'];
            if (geometry is Map && geometry.containsKey('coordinates')) {
              final List<dynamic> coords = geometry['coordinates'];
              for (var coord in coords) {
                parsedCoordinates.add(LatLng(coord[1].toDouble(), coord[0].toDouble()));
              }
            } else if (geometry is String) {
              PolylinePoints polylinePoints = PolylinePoints();
              List<PointLatLng> decodedPoints = polylinePoints.decodePolyline(geometry);
              for (var point in decodedPoints) {
                parsedCoordinates.add(LatLng(point.latitude, point.longitude));
              }
            }
          }

          if (parsedCoordinates.isNotEmpty) {
            
            // ★★★ ルート情報をサービスに保存 ★★★
            final newRoute = CurrentRouteData(
              origin: _currentLocation!,
              destination: destination,
              polylinePoints: parsedCoordinates,
              selectedSpot: selectedSpot,
            );
            _routeService.setRoute(newRoute);
            
            if (mounted) {
              setState(() {
                // setState を呼び出すことで、_routePoints ゲッターが新しいデータを参照する
              });
              
              // マップをルート全体にフィット
              _fitMapToRoute(_currentLocation, destination);

              // ✅ 国際化テキスト
              ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(content: Text(l10n.routeDisplayed)),
              );
            }
          } else {
              if (mounted) {
                // ✅ 国際化テキスト
              ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(content: Text(l10n.routeCoordsNotFound)),
              );
            }
          }
        } else {
            if (mounted) {
              // ✅ 国際化テキスト
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(content: Text(l10n.routeInfoNotFound)),
            );
          }
        }
      } else {
          if (mounted) {
            // ✅ 国際化テキスト
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
                content: Text('${l10n.routeFailed}: ${response.statusCode}')),
          );
        }
      }
    } catch (e) {
        if (mounted) {
          // ✅ 国際化テキスト
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('${l10n.routeError}: ${e.toString()}')),
        );
      }
    } finally {
      if (mounted) {
        setState(() {
          _isLoadingRoute = false;
        });
      }
    }
  }

  @override
  void dispose() {
    _positionStreamSubscription?.cancel();
    _mapController.dispose();
    // ★ AR画面から戻ってルートを残すため、ルート情報は dispose でクリアしない ★
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final LatLng kyotoCenter = LatLng(35.008, 135.768);
    // 💡 国際化テキストのインスタンスを取得
    final l10n = AppLocalizations.of(context)!;

    return Scaffold(
      appBar: AppBar(
        title: Text(l10n.mapTitle), // ✅ 国際化テキスト
        actions: [
          if (_destinationLocation != null) // ルートが設定されている場合のみARボタンを表示
            IconButton(
              icon: const Icon(Icons.view_in_ar, color: Colors.blue),
              onPressed: () {
                _positionStreamSubscription?.cancel();
                _positionStreamSubscription = null;

                Navigator.push(
                  context, 
                  MaterialPageRoute(
                    // ARScreen に現在設定されているルートの目的地情報を渡すことも検討
                    builder: (context) => const ARScreen() 
                  )
                ).then((_) {
                    // 💡 修正: AR画面から戻ってきた後（Futureが完了した後）にストリームを再開
                    // didChangeDependencies のロジックとは独立して再開させる
                    _determinePosition(); 
                  });
              },
            )
        ],
      ),
      body: Stack(
        children: [
          // FlutterMap
          FlutterMap(
            mapController: _mapController,
            options: MapOptions(
              // 初期の中心座標を現在地またはルートの始点/終点に合わせて調整
              initialCenter: _destinationLocation ?? _currentLocation ?? kyotoCenter,
              initialZoom: _currentLocation != null ? 15.0 : 12.0,
              minZoom: 5.0,
              maxZoom: 18.0,
              onLongPress: _setDestinationFromTap,
              onPositionChanged: (position, hasGesture) {
                if (hasGesture && _isFollowing) {
                  setState(() {
                    _isFollowing = false;
                  });
                }
              },
            ),
            children: [
              TileLayer(
                urlTemplate: 'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
                userAgentPackageName: 'kyoto_tourism_app',
                subdomains: const [],
              ),
              
              // ★★★ _routePoints はサービスから取得される ★★★
              if (_routePoints.isNotEmpty)
                PolylineLayer(
                  polylines: [
                    Polyline(
                      points: _routePoints,
                      color: Colors.blueAccent.withOpacity(0.8), // 🌟 少し透過させると見やすい
                      strokeWidth: 8.0, // 🌟 少し太くして視認性を上げる
                    ),
                  ],
                ),
                
              // 2. 観光地マーカーをその上に描画
              if (_touristSpotMarkers.isNotEmpty)
                MarkerLayer(markers: _touristSpotMarkers),
                
              if (_currentLocation != null)
                MarkerLayer(
                  markers: [
                    Marker(
                      point: _currentLocation!,
                      width: 80,
                      height: 80,
                      child: const Icon(
                        Icons.my_location,
                        color: Colors.blueAccent,
                        size: 35,
                      ),
                    ),
                  ],
                ),
                
              // ★★★ _destinationLocation はサービスから取得される ★★★
              if (_destinationLocation != null)
                MarkerLayer(
                  markers: [
                    Marker(
                      point: _destinationLocation!,
                      width: 80,
                      height: 80,
                      child: _selectedDestinationSpot != null && _selectedDestinationSpot!.imageUrl.isNotEmpty
                          // 画像URLがある場合: マーカーとして丸い画像を表示
                          ? ClipOval(
                              child: Image.network(
                                _selectedDestinationSpot!.imageUrl,
                                fit: BoxFit.cover,
                                width: 80, // Marker の幅と合わせる
                                height: 80, // Marker の高さと合わせる
                                loadingBuilder: (context, child, loadingProgress) {
                                  if (loadingProgress == null) return child;
                                  return const Center(
                                    child: CircularProgressIndicator(strokeWidth: 2),
                                  );
                                },
                                errorBuilder: (context, error, stackTrace) => const Icon(
                                  Icons.image_not_supported,
                                  color: Colors.red,
                                  size: 40,
                                ),
                              ),
                            )
                          // 画像URLがない場合: デフォルトの旗アイコンを表示
                          : const Icon( 
                              Icons.flag_circle,
                              color: Colors.green,
                              size: 40,
                            ),
                    ),
                  ],
                ),
            ],
          ),

          // --- UI要素 ---
          Positioned(
            top: MediaQuery.of(context).padding.top + 10,
            right: 10,
            child: FloatingActionButton(
              heroTag: 'recenterBtn',
              mini: true,
              backgroundColor: _isFollowing ? Colors.blue.withOpacity(0.8) : Colors.grey.withOpacity(0.8),
              child: const Icon(Icons.my_location, color: Colors.white),
              onPressed: _recenterMap,
            ),
          ),
          Align(
            alignment: Alignment.bottomCenter,
            child: Container(
              color: Colors.black.withOpacity(0.1),
              padding: const EdgeInsets.only(bottom: 16.0, left: 16.0, right: 16.0, top: 8.0),
              // Container の 'child' は Column です
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  SegmentedButton<String>(
                    segments: [
                      // ✅ 国際化テキスト
                      ButtonSegment(value: 'driving-car', icon: const Icon(Icons.directions_car), label: Text(l10n.travelModeCar)),
                      ButtonSegment(value: 'public-transport', icon: const Icon(Icons.directions_bus), label: Text(l10n.travelModePublic)),
                      ButtonSegment(value: 'foot-walking', icon: const Icon(Icons.directions_walk), label: Text(l10n.travelModeWalk)),
                    ],
                    selected: {_travelMode},
                    onSelectionChanged: (Set<String> newSelection) {
                      setState(() {
                        _travelMode = newSelection.first;
                        // ルートが設定されている場合、新しい移動手段でルートを再検索
                        if (_destinationLocation != null) { 
                          _getRoute(_destinationLocation!, _travelMode, selectedSpot: _selectedDestinationSpot);
                        }
                      });
                    },
                    style: SegmentedButton.styleFrom(
                      visualDensity: VisualDensity.compact,
                      padding: const EdgeInsets.symmetric(horizontal: 10)
                    ),
                  ),
                  const SizedBox(height: 8),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                    children: [
                      ElevatedButton.icon(
                        icon: const Icon(Icons.search),
                        label: Text(l10n.searchDestination), // ✅ 国際化テキスト
                        onPressed: _navigateToSearch,
                      ),
                      // ★★★ _destinationLocation はサービスから取得される ★★★
                      if (_destinationLocation != null)
                        ElevatedButton.icon(
                          icon: _isLoadingRoute 
                            ? const SizedBox(
                                width: 18, 
                                height: 18, 
                                child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white,)
                              ) 
                            : const Icon(Icons.directions),
                          label: Text(_isLoadingRoute ? l10n.searching : l10n.showRoute), // ✅ 国際化テキスト
                          onPressed: _isLoadingRoute
                            ? null
                            // ★★★ ルートの再計算時には、現在の目的地とスポット情報を渡す ★★★
                            : () => _getRoute(_destinationLocation!, _travelMode, selectedSpot: _selectedDestinationSpot),
                        ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  Container(
                    padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 12),
                    decoration: BoxDecoration(
                      color: Colors.white.withOpacity(0.9),
                      borderRadius: BorderRadius.circular(10),
                      boxShadow: [
                        BoxShadow(
                          color: Colors.black.withOpacity(0.1),
                          blurRadius: 5,
                          offset: const Offset(0, 2),
                        ),
                      ],
                    ),
                    // Container の 'child' は Text です
                    child: Text(
                      _currentLocation == null
                        ? l10n.locationGetting // ✅ 国際化テキスト
                        : '${l10n.currentLocation}: ${_currentLocation!.latitude.toStringAsFixed(4)}, ${_currentLocation!.longitude.toStringAsFixed(4)}', // ✅ 国際化テキスト
                      style: const TextStyle(fontSize: 14),
                      textAlign: TextAlign.center,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
      
      // ★★★ ここに floatingActionButton を追加しました ★★★
      floatingActionButton: FloatingActionButton(
        heroTag: 'webMapFab', // 他のFABとの衝突を防ぐために一意なタグが必要
        onPressed: () {
          // WebViewScreen への遷移
          Navigator.push(
            context,
            MaterialPageRoute(
              // const キーワードを削除済み
              builder: (context) => WebViewScreen(assetPath: 'assets/style.html'),
            ),
          );
        },
        backgroundColor: Colors.teal, // マップに合う色
        child: const Icon(Icons.map_outlined),
      ),
     
    );
  }
}
