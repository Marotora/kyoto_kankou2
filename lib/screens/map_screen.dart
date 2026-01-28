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
import 'package:kyoto_tourism_app/secrets.dart'; 
import 'dart:async';
import 'package:flutter_polyline_points/flutter_polyline_points.dart';
import 'package:kyoto_tourism_app/l10n/app_localizations.dart';

// 内部モデルとサービス
import 'package:kyoto_tourism_app/models/current_route_data.dart';
import 'package:kyoto_tourism_app/services/route_state_service.dart';
import 'web_view_screen.dart'; 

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
  bool _isLoadingRoute = false; 
  String _travelMode = 'driving-car';

  final RouteStateService _routeService = RouteStateService();
  
  CurrentRouteData? get _currentRouteData => _routeService.currentRoute;
  LatLng? get _destinationLocation => _currentRouteData?.destination;
  List<LatLng> get _routePoints => _currentRouteData?.polylinePoints ?? [];
  TouristSpot? get _selectedDestinationSpot => _currentRouteData?.selectedSpot;

  bool _isInitialPositionDetermined = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _loadTouristSpots(); // Firestoreからスポットを読み込む
    if (!_isInitialPositionDetermined) {
      _determinePosition();
      _isInitialPositionDetermined = true;
    }
  }

  // マップをルート全体が収まるように調整
  void _fitMapToRoute(LatLng? origin, LatLng? destination) {
    if (origin != null && destination != null) {
      final bounds = LatLngBounds(origin, destination);
      _mapController.fitCamera(
        CameraFit.bounds(
          bounds: bounds,
          padding: const EdgeInsets.all(70),
        ),
      );
    }
  }

  // 現在地にリセンター
  void _recenterMap() {
    final l10n = AppLocalizations.of(context)!;
    if (_currentLocation != null) {
      setState(() => _isFollowing = true);
      _mapController.move(_currentLocation!, 15.0);
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(l10n.recenterMessage)));
    } else {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(l10n.locationNotReady)));
    }
  }

  // 地図を長押しして目的地を設定
  void _setDestinationFromTap(TapPosition tapPosition, LatLng latLng) {
    final l10n = AppLocalizations.of(context)!;
    if (_currentLocation == null) return;
    _routeService.clearRoute();
    setState(() {});
    _getRoute(latLng, _travelMode, selectedSpot: null);
  }

  // 検索画面へ遷移
  Future<void> _navigateToSearch() async {
    final TouristSpot? selectedSpot = await Navigator.push(
      context,
      MaterialPageRoute(builder: (context) => const SearchDestinationScreen()),
    );

    if (selectedSpot != null) {
      _routeService.clearRoute();
      setState(() {});
      final destination = LatLng(selectedSpot.latitude, selectedSpot.longitude);
      _mapController.move(destination, 15.0);
      _getRoute(destination, _travelMode, selectedSpot: selectedSpot);
    }
  }

  // 位置情報の取得と監視
  Future<void> _determinePosition() async {
    _positionStreamSubscription?.cancel();
    bool serviceEnabled = await Geolocator.isLocationServiceEnabled();
    if (!serviceEnabled) return;

    LocationPermission permission = await Geolocator.checkPermission();
    if (permission == LocationPermission.denied) {
      permission = await Geolocator.requestPermission();
      if (permission == LocationPermission.denied) return;
    }

    _positionStreamSubscription = Geolocator.getPositionStream(
      locationSettings: const LocationSettings(accuracy: LocationAccuracy.high, distanceFilter: 5)
    ).listen((Position position) {
      if (!mounted) return;
      setState(() {
        _currentLocation = LatLng(position.latitude, position.longitude);
        if (_isFollowing) _mapController.move(_currentLocation!, 15.0);
      });
    });
  }

  // 🌟 Firestoreから観光スポットを取得してマーカーを作成
  Future<void> _loadTouristSpots() async {
    final String locale = Localizations.localeOf(context).languageCode;
    try {
      final querySnapshot = await FirebaseFirestore.instance.collection('tourist_spots').get();
      final List<Marker> markers = [];
      
      for (var doc in querySnapshot.docs) {
        final data = doc.data();
        final spot = TouristSpot.fromFirestore(data, doc.id);
        
        markers.add(
          Marker(
            point: LatLng(spot.latitude, spot.longitude),
            width: 120, height: 60,
            alignment: Alignment.topCenter,
            child: GestureDetector(
              onTap: () async {
                final LatLng? destination = await Navigator.push(
                  context,
                  MaterialPageRoute(builder: (context) => SpotDetailScreen(spot: spot, currentLocation: _currentLocation)),
                );
                if (destination != null) {
                  _routeService.clearRoute();
                  setState(() {});
                  _getRoute(destination, _travelMode, selectedSpot: spot);
                }
              },
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Icon(Icons.location_on, color: Colors.red, size: 35),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 1),
                    decoration: BoxDecoration(
                      color: Colors.white.withOpacity(0.9),
                      borderRadius: BorderRadius.circular(4),
                      boxShadow: const [BoxShadow(color: Colors.black26, blurRadius: 2)],
                    ),
                    child: Text(
                      // 言語設定に応じた名前表示
                      locale == 'en' ? spot.nameEn :
                      locale == 'ko' ? spot.nameKo :
                      locale == 'zh' ? spot.nameZh : spot.name,
                      style: const TextStyle(fontSize: 10, fontWeight: FontWeight.bold),
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                ],
              ),
            ),
          ),
        );
      }
      if (mounted) setState(() { _touristSpotMarkers = markers; });
    } catch (e) {
      debugPrint('Firestore Load Error: $e');
    }
  }

  // ルート探索 (OpenRouteService API)
  Future<void> _getRoute(LatLng destination, String travelMode, {TouristSpot? selectedSpot}) async {
    final l10n = AppLocalizations.of(context)!;
    if (_currentLocation == null) return;

    setState(() { _isLoadingRoute = true; });

    try {
      final Uri uri = Uri.https('api.openrouteservice.org', '/v2/directions/$travelMode', {
        'geometry': 'true',
      });
      
      final response = await http.post(uri, 
        headers: {'Authorization': openRouteServiceApiKey, 'Content-Type': 'application/json'},
        body: json.encode({
          "coordinates": [[_currentLocation!.longitude, _currentLocation!.latitude], [destination.longitude, destination.latitude]]
        }),
      );

      if (response.statusCode == 200) {
        final Map<String, dynamic> data = json.decode(response.body);
        final List<LatLng> parsedCoordinates = [];
        final routeData = data['routes'][0];
        
        if (routeData.containsKey('geometry')) {
          List<PointLatLng> decodedPoints = PolylinePoints().decodePolyline(routeData['geometry']);
          for (var p in decodedPoints) { parsedCoordinates.add(LatLng(p.latitude, p.longitude)); }
        }

        if (parsedCoordinates.isNotEmpty) {
          _routeService.setRoute(CurrentRouteData(
            origin: _currentLocation!,
            destination: destination,
            polylinePoints: parsedCoordinates,
            selectedSpot: selectedSpot,
          ));
          if (mounted) {
            setState(() {});
            _fitMapToRoute(_currentLocation, destination);
          }
        }
      }
    } catch (e) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(l10n.routeError)));
    } finally {
      if (mounted) setState(() { _isLoadingRoute = false; });
    }
  }

  @override
  void dispose() {
    _positionStreamSubscription?.cancel();
    _mapController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    
    return Scaffold(
      appBar: AppBar(
        title: Text(l10n.mapTitle),
        actions: [
          if (_destinationLocation != null)
            IconButton(
              icon: const Icon(Icons.view_in_ar, color: Colors.blue, size: 30),
              onPressed: () {
                _positionStreamSubscription?.cancel();
                Navigator.push(context, MaterialPageRoute(builder: (context) => const ARScreen()))
                  .then((_) => _determinePosition());
              },
            )
        ],
      ),
      body: Stack(
        children: [
          FlutterMap(
            mapController: _mapController,
            options: MapOptions(
              initialCenter: _destinationLocation ?? _currentLocation ?? const LatLng(35.0116, 135.7681),
              initialZoom: 14.0,
              onLongPress: _setDestinationFromTap,
              onPositionChanged: (pos, hasGesture) {
                if (hasGesture && _isFollowing) setState(() { _isFollowing = false; });
              },
            ),
            children: [
              TileLayer(
                urlTemplate: 'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
                userAgentPackageName: 'com.example.kyoto_tourism_app',
              ),
              if (_routePoints.isNotEmpty)
                PolylineLayer(polylines: [
                  Polyline(points: _routePoints, color: Colors.blueAccent.withOpacity(0.7), strokeWidth: 6.0),
                ]),
              // 観光スポットのピン
              MarkerLayer(markers: _touristSpotMarkers),
              // 現在地のピン
              if (_currentLocation != null)
                MarkerLayer(markers: [
                  Marker(point: _currentLocation!, width: 40, height: 40, 
                    child: const Icon(Icons.my_location, color: Colors.blue, size: 25))
                ]),
              RichAttributionWidget(
                attributions: [TextSourceAttribution('OpenStreetMap contributors')],
              ),
            ],
          ),
          
          // UIコントロール（右上のリセンターボタン）
          Positioned(
            top: 20, right: 20,
            child: FloatingActionButton(
              heroTag: 'recenter', mini: true,
              backgroundColor: _isFollowing ? Colors.blue : Colors.white,
              onPressed: _recenterMap,
              child: Icon(Icons.my_location, color: _isFollowing ? Colors.white : Colors.blue),
            ),
          ),
          
          // 下部操作パネル
          Align(
            alignment: Alignment.bottomCenter,
            child: Container(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
              decoration: BoxDecoration(
                color: Colors.white.withOpacity(0.9),
                borderRadius: const BorderRadius.vertical(top: Radius.circular(20)),
                boxShadow: [BoxShadow(color: Colors.black12, blurRadius: 10)],
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  SegmentedButton<String>(
                    segments: [
                      ButtonSegment(value: 'driving-car', icon: const Icon(Icons.directions_car), label: Text(l10n.travelModeCar)),
                      ButtonSegment(value: 'foot-walking', icon: const Icon(Icons.directions_walk), label: Text(l10n.travelModeWalk)),
                    ],
                    selected: {_travelMode},
                    onSelectionChanged: (newVal) {
                      setState(() { _travelMode = newVal.first; });
                      if (_destinationLocation != null) _getRoute(_destinationLocation!, _travelMode, selectedSpot: _selectedDestinationSpot);
                    },
                  ),
                  const SizedBox(height: 12),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                    children: [
                      ElevatedButton.icon(onPressed: _navigateToSearch, icon: const Icon(Icons.search), label: Text(l10n.searchDestination)),
                      if (_destinationLocation != null)
                        ElevatedButton.icon(
                          onPressed: _isLoadingRoute ? null : () => _getRoute(_destinationLocation!, _travelMode, selectedSpot: _selectedDestinationSpot),
                          icon: _isLoadingRoute ? const SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2)) : const Icon(Icons.directions),
                          label: Text(_isLoadingRoute ? l10n.searching : l10n.showRoute),
                        ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
      floatingActionButton: Padding(
        padding: const EdgeInsets.only(bottom: 100), // ボトムパネルと重ならないように調整
        child: FloatingActionButton(
          heroTag: 'webMap',
          backgroundColor: Colors.teal,
          onPressed: () => Navigator.push(context, MaterialPageRoute(builder: (context) => WebViewScreen(assetPath: 'assets/style.html'))),
          child: const Icon(Icons.map_outlined, color: Colors.white),
        ),
      ),
    );
  }
}
