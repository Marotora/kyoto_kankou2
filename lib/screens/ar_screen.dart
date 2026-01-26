import 'package:flutter/material.dart';
import 'package:camera/camera.dart';
import 'package:geolocator/geolocator.dart';
import 'package:kyoto_tourism_app/l10n/app_localizations.dart';
import 'package:latlong2/latlong.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'ar_route_painter.dart';
import 'dart:async';

// 多言語化用のインポート
import 'package:flutter_localizations/flutter_localizations.dart';
import '../services/language_manager.dart';

// 既存のサービス・モデル
import '../utils/ar_calculator.dart';
import '../services/compass_service.dart';
import '../services/ai_service.dart';
import '../services/route_state_service.dart';
import '../models/tourist_spot.dart';

// --- 定数 ---
const double kActivationDistance = 200.0;
const double kMaxDisplayDistance = 2000.0; 
const Color kRouteTargetColor = Colors.orangeAccent;
const Color kNormalSpotColor = Colors.blueAccent;

class ARPoint {
  final String name;
  final LatLng location;
  double relativeAngle = 0.0;
  double distance = 0.0;
  bool isRouteDestination = false;

  ARPoint({required this.name, required this.location, this.isRouteDestination = false});
}

class ARScreen extends StatefulWidget {
  const ARScreen({super.key});

  @override
  State<ARScreen> createState() => _ARScreenState();
}

class _ARScreenState extends State<ARScreen> with WidgetsBindingObserver {
  CameraController? _cameraController;
  final CompassService _compassService = CompassService();
  final ARCalculator _arCalculator = ARCalculator();
  final AIService _aiService = AIService();
  final RouteStateService _routeService = RouteStateService();

  List<ARPoint> _arPoints = [];
  Position? _currentPosition;
  double _currentHeading = 0.0;
  bool _isCameraInitialized = false;

  StreamSubscription? _positionSub;
  StreamSubscription? _headingSub;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _initializeCamera();
    _fetchTouristSpots();
    _subscribeSensors();
  }

  Future<void> _initializeCamera() async {
    final cameras = await availableCameras();
    if (cameras.isEmpty) return;
    _cameraController = CameraController(cameras.first, ResolutionPreset.medium, enableAudio: false);
    await _cameraController!.initialize();
    if (mounted) setState(() => _isCameraInitialized = true);
  }

  void _subscribeSensors() {
    _positionSub = Geolocator.getPositionStream(
      locationSettings: const LocationSettings(accuracy: LocationAccuracy.high, distanceFilter: 1),
    ).listen((pos) {
      if (mounted) setState(() {
        _currentPosition = pos;
        _updateARPoints();
      });
    });

    _headingSub = _compassService.headingStream.listen((heading) {
      if (mounted) setState(() {
        _currentHeading = heading;
        _updateARPoints();
      });
    });
  }

  void _fetchTouristSpots() async {
    try {
      final snap = await FirebaseFirestore.instance.collection('tourist_spots').get();
      final routeDest = _routeService.currentRoute?.destination;

      setState(() {
        // 全スポットを一度モデルに変換
        final allSpots = snap.docs.map((doc) {
          final spot = TouristSpot.fromFirestore(doc.data(), doc.id);
          bool isDest = false;
          if (routeDest != null) {
            // 緯度経度の微小な差で目的地かどうかを判定
            isDest = (spot.latitude - routeDest.latitude).abs() < 0.0001 && 
                     (spot.longitude - routeDest.longitude).abs() < 0.0001;
          }
          return ARPoint(
            name: spot.name,
            location: LatLng(spot.latitude, spot.longitude),
            isRouteDestination: isDest,
          );
        }).toList();

        // 🌟 ここがポイント：目的地がある場合は、その目的地だけを残す
        if (routeDest != null) {
          _arPoints = allSpots.where((p) => p.isRouteDestination).toList();
          
          // 万が一、Firestore側に目的地のデータがなかった場合のための安全策
          if (_arPoints.isEmpty) {
             _arPoints = allSpots; // 目的地が見つからなければ全表示に戻す
          }
        } else {
          // 目的地がない場合は全表示
          _arPoints = allSpots;
        }
      });
      _updateARPoints(); 
    } catch (e) {
      print("観光地データの読み込みに失敗しました: $e");
    }
  }

  void _updateARPoints() {
    if (_currentPosition == null) return;
    for (var p in _arPoints) {
      final (distKm, bearing) = _arCalculator.calculateTargetInfo(
          _currentPosition!.latitude, _currentPosition!.longitude, p.location.latitude, p.location.longitude);
      p.distance = distKm * 1000;
      p.relativeAngle = _arCalculator.calculateARAngleDifference(bearing, _currentHeading);
    }
  }

  @override
  Widget build(BuildContext context) {
    if (!_isCameraInitialized) return const Scaffold(body: Center(child: CircularProgressIndicator()));
    final size = MediaQuery.of(context).size;

    return ValueListenableBuilder<Locale>(
      valueListenable: LanguageManager.localeNotifier,
      builder: (context, locale, child) {
        List<ARPoint> sortedPoints = List.from(_arPoints);
        sortedPoints.sort((a, b) => b.distance.compareTo(a.distance));

        return Scaffold(
          body: GestureDetector(
            onTap: _handleTap,
            child: Stack(
              children: [
                SizedBox.expand(child: CameraPreview(_cameraController!)),
                // 🌟 ルート表示用のレイヤーを追加
                  if (_routeService.currentRoute != null)
                    CustomPaint(
                      size: Size.infinite,
                      painter: ARRoutePainter(
                        currentPosition: _currentPosition,
                        heading: _currentHeading,
                        routePoints: _routeService.currentRoute!.polylinePoints,
                        calculator: _arCalculator,
                      ),
                    ),

                  ...sortedPoints.map((p) => _buildARMarker(p, size.width, size.height)),
                _buildOverlayUI(),
                Positioned(
                  top: 50,
                  right: 20,
                  child: _buildLanguageSwitcher(),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _buildLanguageSwitcher() {
    return Container(
      decoration: BoxDecoration(color: Colors.black54, borderRadius: BorderRadius.circular(30)),
      child: PopupMenuButton<String>(
        icon: const Icon(Icons.language, color: Colors.white),
        onSelected: (langCode) => LanguageManager.updateLocale(langCode),
        itemBuilder: (context) => [
          const PopupMenuItem(value: 'ja', child: Text("日本語")),
          const PopupMenuItem(value: 'en', child: Text("English")),
          const PopupMenuItem(value: 'zh', child: Text("中文")),
          const PopupMenuItem(value: 'ko', child: Text("한국어")),
        ],
      ),
    );
  }

  Widget _buildARMarker(ARPoint p, double width, double height) {
    if (p.relativeAngle.abs() > 1.0 || (p.distance > kMaxDisplayDistance && !p.isRouteDestination)) {
      return const SizedBox.shrink();
    }
    double distanceFactor = (p.distance / kMaxDisplayDistance).clamp(0.0, 1.0);
    double topPosition = (height * 0.55) - (distanceFactor * 250); 
    double scale = (1.2 - (distanceFactor * 0.7)).clamp(0.4, 1.2);

    final x = (p.relativeAngle * 0.5 + 0.5) * width;
    final markerColor = p.isRouteDestination ? kRouteTargetColor : (p.distance <= kActivationDistance ? kNormalSpotColor : Colors.redAccent);

    return Positioned(
      left: x - (60 * scale),
      top: topPosition,
      child: Transform.scale(
        scale: scale,
        child: Opacity(
          opacity: (1.1 - distanceFactor).clamp(0.4, 1.0),
          child: Column(
            children: [
              Icon(Icons.location_on, color: markerColor, size: 55),
              Container(
                width: 2, height: 80,
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    colors: [markerColor, Colors.transparent],
                    begin: Alignment.topCenter, end: Alignment.bottomCenter,
                  ),
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                decoration: BoxDecoration(
                  color: Colors.black87,
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(color: markerColor, width: p.isRouteDestination ? 2 : 0.5),
                ),
                child: Text("${p.name}\n${p.distance.toStringAsFixed(0)}m",
                    textAlign: TextAlign.center, style: const TextStyle(color: Colors.white, fontSize: 11, fontWeight: FontWeight.bold)),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildOverlayUI() {
    final l10n = AppLocalizations.of(context)!;
    final dest = _arPoints.where((p) => p.isRouteDestination).firstOrNull;

    return Positioned(
      bottom: 40, left: 20, right: 20,
      child: Column(
        children: [
          if (dest != null)
            Container(
              margin: const EdgeInsets.only(bottom: 12),
              padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
              decoration: BoxDecoration(color: kRouteTargetColor.withOpacity(0.9), borderRadius: BorderRadius.circular(20)),
              child: Text("${l10n.searchDestination}: ${dest.name} (${dest.distance.toStringAsFixed(0)}m)", 
                style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
            ),
          Container(
            padding: const EdgeInsets.all(8),
            decoration: BoxDecoration(color: Colors.black45, borderRadius: BorderRadius.circular(10)),
            child: Text(l10n.tapToListen, style: const TextStyle(color: Colors.white)),
          ),
        ],
      ),
    );
  }

  void _handleTap() async {
    
    final targets = _arPoints.where((p) => p.relativeAngle.abs() < 0.8).toList();
    if (targets.isEmpty) return;
    targets.sort((a, b) => a.relativeAngle.abs().compareTo(b.relativeAngle.abs()));
    final spot = targets.first;

    // 🌟 現在選択されている言語名をしっかり取得する
    final currentLanguage = LanguageManager.aiLanguageName; 
    print("DEBUG: AIに依頼する言語 = $currentLanguage");

    if (spot.distance > kActivationDistance) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text("${spot.name}: ${spot.distance.toStringAsFixed(0)}m")));
      return;
    }

    _showLoading();
    
    
    final summary = await _aiService.generateSpotSummary(
      spot.name, 
      LanguageManager.aiLanguageName
    );

    if (!mounted) return;
    Navigator.pop(context); 
    
    _showAIResult(spot.name, summary); 
  }

  void _showLoading() => showDialog(context: context, barrierDismissible: false, builder: (_) => const Center(child: CircularProgressIndicator()));
  
  void _showAIResult(String name, String text) {
    showDialog(
      context: context, 
      builder: (_) => AlertDialog(
        title: Text(name), 
        content: SingleChildScrollView(child: Text(text)), 
        actions: [TextButton(onPressed: () => Navigator.pop(context), child: const Text("OK"))]
      )
    );
  }
  
  @override
void dispose() {
  _positionSub?.cancel();
  _headingSub?.cancel();
  // 🌟 カメラのコントローラを確実に停止させてから破棄する
  if (_cameraController != null) {
    _cameraController!.stopImageStream();
    _cameraController!.dispose();
  }
  WidgetsBinding.instance.removeObserver(this);
  super.dispose();
}

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.inactive) _cameraController?.dispose();
    else if (state == AppLifecycleState.resumed) _initializeCamera();
  }
} // 🌟 ここがクラス全体の最後の閉じカッコです
