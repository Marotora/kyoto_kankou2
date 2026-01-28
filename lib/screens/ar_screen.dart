import 'package:flutter/material.dart';
import 'package:camera/camera.dart';
import 'package:geolocator/geolocator.dart';
import 'package:kyoto_tourism_app/l10n/app_localizations.dart';
import 'package:latlong2/latlong.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'ar_route_painter.dart';
import 'dart:async';

// サービス・モデル
import '../utils/ar_calculator.dart';
import '../services/compass_service.dart';
import '../services/ai_service.dart';
import '../services/route_state_service.dart';
import '../models/tourist_spot.dart';
import '../services/language_manager.dart';

// --- 定数 ---
const double kActivationDistance = 200.0; // AIが喋ってくれる距離 (m)
const double kMaxDisplayDistance = 3000.0; // AR表示する最大距離 (m)
const Color kRouteTargetColor = Colors.orangeAccent;
const Color kNormalSpotColor = Colors.blueAccent;

class ARPoint {
  final TouristSpot spot; // 🌟 スポットデータを保持
  final LatLng location;
  double relativeAngle = 0.0;
  double distance = 0.0;
  bool isRouteDestination = false;

  ARPoint({required this.spot, required this.location, this.isRouteDestination = false});

  // 🌟 言語に応じた名前を返す便利メソッド
  String getName(String locale) {
    if (locale == 'en') return spot.nameEn;
    if (locale == 'ko') return spot.nameKo;
    if (locale == 'zh') return spot.nameZh;
    return spot.name;
  }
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

  void _subscribeSensors() async {
    try {
      Position initialPos = await Geolocator.getCurrentPosition(desiredAccuracy: LocationAccuracy.high);
      if (mounted) {
        setState(() {
          _currentPosition = initialPos;
          _updateARPoints();
        });
      }
    } catch (e) {
      debugPrint("初期位置取得失敗: $e");
    }

    _positionSub = Geolocator.getPositionStream(
      locationSettings: const LocationSettings(accuracy: LocationAccuracy.high, distanceFilter: 1),
    ).listen((pos) {
      if (mounted) {
        setState(() {
          _currentPosition = pos;
          _updateARPoints();
        });
      }
    });

    _headingSub = _compassService.headingStream.listen((heading) {
      if (mounted) {
        setState(() {
          _currentHeading = heading;
          _updateARPoints();
        });
      }
    });
  }

  void _fetchTouristSpots() async {
    try {
      final snap = await FirebaseFirestore.instance.collection('tourist_spots').get();
      final routeDest = _routeService.currentRoute?.destination;

      setState(() {
        _arPoints = snap.docs.map((doc) {
          final spot = TouristSpot.fromFirestore(doc.data(), doc.id);
          bool isDest = false;
          if (routeDest != null) {
            isDest = (spot.latitude - routeDest.latitude).abs() < 0.0001 && 
                     (spot.longitude - routeDest.longitude).abs() < 0.0001;
          }

          return ARPoint(
            spot: spot,
            location: LatLng(spot.latitude, spot.longitude),
            isRouteDestination: isDest,
          );
        }).toList();
      });
      _updateARPoints(); 
    } catch (e) {
      debugPrint("観光地データの読み込みに失敗しました: $e");
    }
  }

  void _updateARPoints() {
    if (_currentPosition == null) return;
    setState(() {
      for (var p in _arPoints) {
        final (distKm, bearing) = _arCalculator.calculateTargetInfo(
            _currentPosition!.latitude, _currentPosition!.longitude, 
            p.location.latitude, p.location.longitude);
        p.distance = distKm * 1000; // メートルに変換
        p.relativeAngle = _arCalculator.calculateARAngleDifference(bearing, _currentHeading);
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    if (!_isCameraInitialized) return const Scaffold(body: Center(child: CircularProgressIndicator()));
    final size = MediaQuery.of(context).size;

    return ValueListenableBuilder<Locale>(
      valueListenable: LanguageManager.localeNotifier,
      builder: (context, locale, child) {
        final langCode = locale.languageCode;
        List<ARPoint> sortedPoints = List.from(_arPoints);
        try {
          sortedPoints.sort((a, b) => b.distance.compareTo(a.distance));
        } catch (e) {
          debugPrint("Sort Error: $e");
        }

        return Scaffold(
          body: GestureDetector(
            onTap: () => _handleTap(langCode),
            child: Stack(
              children: [
                SizedBox.expand(child: CameraPreview(_cameraController!)),
                
                if (_routeService.currentRoute != null && _currentPosition != null)
                  CustomPaint(
                    size: Size.infinite,
                    painter: ARRoutePainter(
                      currentPosition: _currentPosition,
                      heading: _currentHeading,
                      routePoints: _routeService.currentRoute!.polylinePoints,
                      calculator: _arCalculator,
                    ),
                  ),

                ...sortedPoints.map((p) => _buildARMarker(p, size.width, size.height, langCode)),
                
                _buildOverlayUI(langCode),
                
                Positioned(top: 50, right: 20, child: _buildLanguageSwitcher()),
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

  Widget _buildARMarker(ARPoint p, double width, double height, String locale) {
    if (p.relativeAngle.abs() > 1.2) return const SizedBox.shrink();
    if (p.distance > kMaxDisplayDistance && !p.isRouteDestination) return const SizedBox.shrink();

    double distanceFactor = (p.distance / kMaxDisplayDistance).clamp(0.0, 1.0);
    double topPosition = (height * 0.5) - (distanceFactor * 100); 
    double scale = (1.2 - (distanceFactor * 0.6)).clamp(0.5, 1.2);
    final x = (p.relativeAngle * 0.5 + 0.5) * width;

    final markerColor = p.isRouteDestination ? kRouteTargetColor : 
                        (p.distance <= kActivationDistance ? kNormalSpotColor : Colors.redAccent);

    return Positioned(
      left: x - (60 * scale),
      top: topPosition,
      child: Transform.scale(
        scale: scale,
        child: Column(
          children: [
            Icon(Icons.location_on, color: markerColor, size: 50),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
              decoration: BoxDecoration(
                color: Colors.black87,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: markerColor, width: 2),
              ),
              child: Text(
                "${p.getName(locale)}\n${p.distance.toStringAsFixed(0)}m",
                textAlign: TextAlign.center,
                style: const TextStyle(color: Colors.white, fontSize: 12, fontWeight: FontWeight.bold),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildOverlayUI(String locale) {
    final destPoint = _arPoints.where((p) => p.isRouteDestination).firstOrNull;
    final l10n = AppLocalizations.of(context)!;

    return Positioned(
      bottom: 40, left: 20, right: 20,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (destPoint != null)
            Container(
              margin: const EdgeInsets.only(bottom: 15),
              padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 16),
              decoration: BoxDecoration(
                color: kRouteTargetColor.withOpacity(0.95),
                borderRadius: BorderRadius.circular(25),
                boxShadow: const [BoxShadow(color: Colors.black26, blurRadius: 10)],
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Icon(Icons.flag, color: Colors.black87),
                  const SizedBox(width: 12),
                  Flexible(
                    child: Text(
                      "${destPoint.getName(locale)}: ${destPoint.distance.toStringAsFixed(0)}m",
                      style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 18, color: Colors.black87),
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                ],
              ),
            ),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
            decoration: BoxDecoration(color: Colors.black45, borderRadius: BorderRadius.circular(20)),
            child: Text(l10n.tapToListen, style: const TextStyle(color: Colors.white, fontSize: 13)),
          ),
        ],
      ),
    );
  }

 void _handleTap(String locale) async {
    // 1. まず、画面に映っている（左右の角度が一定範囲内）スポットだけに絞る
    // 0.3はかなり「中心付近」に限定した判定です
    final visibleTargets = _arPoints.where((p) => p.relativeAngle.abs() < 0.3).toList();
    
    if (visibleTargets.isEmpty) return;

    // 2. 判定の優先順位をつける
    // 「目的地（RouteDestination）があれば最優先」かつ「距離が近い順」にソート
    visibleTargets.sort((a, b) {
      // 目的地を最優先にする
      if (a.isRouteDestination && !b.isRouteDestination) return -1;
      if (!a.isRouteDestination && b.isRouteDestination) return 1;
      
      // 両方目的地、あるいは両方通常スポットなら「距離」が近い方を優先
      return a.distance.compareTo(b.distance);
    });

    final spot = visibleTargets.first;

    // --- 以下、通知やAI解説の処理 ---
    if (spot.distance <= kActivationDistance) {
      _showLoading();
      final summary = await _aiService.generateSpotSummary(spot.getName(locale), LanguageManager.aiLanguageName);
      if (!mounted) return;
      Navigator.pop(context);
      _showAIResult(spot.getName(locale), summary);
    } else {
      String message;
      double needToWalk = spot.distance - kActivationDistance;
      String name = spot.getName(locale);

      if (locale == 'en') message = "Please get ${needToWalk.toStringAsFixed(0)}m closer to $name";
      else if (locale == 'ko') message = "$name ${needToWalk.toStringAsFixed(0)}m 더 가까이 가주세요";
      else if (locale == 'zh') message = "请再靠近 $name ${needToWalk.toStringAsFixed(0)}m";
      else message = "$nameまであと${needToWalk.toStringAsFixed(0)}m近づいてください";

      ScaffoldMessenger.of(context).showSnackBar(SnackBar(
        content: Text(message),
        duration: const Duration(seconds: 2),
      ));
    }
  }

  void _showLoading() => showDialog(context: context, barrierDismissible: false, builder: (_) => const Center(child: CircularProgressIndicator()));
  
  void _showAIResult(String name, String text) {
    showGeneralDialog(
      context: context,
      barrierDismissible: true,
      barrierLabel: "",
      pageBuilder: (context, _, __) => AlertDialog(
        title: Text(name, style: const TextStyle(fontWeight: FontWeight.bold)),
        content: SingleChildScrollView(child: Text(text)),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        actions: [TextButton(onPressed: () => Navigator.pop(context), child: const Text("OK"))],
      ),
    );
  }

  @override
  void dispose() {
    _positionSub?.cancel();
    _headingSub?.cancel();
    _cameraController?.dispose();
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.inactive) _cameraController?.dispose();
    else if (state == AppLifecycleState.resumed) _initializeCamera();
  }
}
