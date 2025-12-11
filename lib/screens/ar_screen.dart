// lib/screens/ar_screen.dart

import 'package:flutter/material.dart';
import 'package:camera/camera.dart';
import 'package:geolocator/geolocator.dart';
import 'package:geocoding/geocoding.dart' as geocoding; 
import 'package:latlong2/latlong.dart';
import 'package:cloud_firestore/cloud_firestore.dart'; 
import 'dart:async'; 

// 外部ファイルのインポート (プロジェクトの構造に合わせて調整してください)
import '../models/tourist_spot.dart'; 
import '../utils/ar_calculator.dart'; // ステップ1で実装済み
import '../services/compass_service.dart'; 
import '../services/ai_service.dart'; 
import '../services/route_state_service.dart';

// AR表示に必要な情報を持つクラス
class ARPoint {
  final String name;
  final String imageUrl;
  final LatLng location;
  double relativeAngle = 0.0; // デバイスの向きに対する相対角度 (画面の左右位置)
  double distance = 0.0; // 距離 (メートル)

  ARPoint({
    required this.name,
    required this.imageUrl,
    required this.location,
  });
}

class ARScreen extends StatefulWidget {
  const ARScreen({super.key});

  @override
  State<ARScreen> createState() => _ARScreenState();
}

class _ARScreenState extends State<ARScreen> with WidgetsBindingObserver {
  CameraController? _cameraController;
  List<ARPoint> _arPoints = [];
  bool _isCameraInitialized = false;
  
  // サービス/ロジッククラスのインスタンス
  final CompassService _compassService = CompassService();
  final ARCalculator _arCalculator = ARCalculator();
  final AIService _aiService = AIService(); // AIサービス
  
  // センサーデータ
  Position? _currentPosition;
  double _currentHeading = 0.0; // コンパスの向き (0-360)

  // StreamSubscription (センサーの購読を管理)
  StreamSubscription<Position>? _positionSubscription;
  StreamSubscription<double>? _headingSubscription;

  // 💡 緑枠のチカチカ対策: Geocodingの結果を一度だけ保持するための変数
  Future<List<geocoding.Placemark>>? _currentPlacemarkFuture; 


  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _initializeCamera();
    _fetchTouristSpots();
    _startLocationUpdates();
    _startHeadingUpdates();
  }
  
  // --- センサー初期化と購読管理 --------------------------------------------------

  Future<void> _initializeCamera() async {
    try {
      final cameras = await availableCameras();
      if (cameras.isEmpty) {
        // カメラがない場合の処理
        return;
      }
      // 通常は最初のカメラ (背面カメラ) を使用
      final backCamera = cameras.firstWhere(
        (camera) => camera.lensDirection == CameraLensDirection.back,
        orElse: () => cameras.first,
      );

      _cameraController = CameraController(
        backCamera,
        ResolutionPreset.medium,
        enableAudio: false,
      );

      await _cameraController!.initialize();
      if (!mounted) return;

      setState(() {
        _isCameraInitialized = true;
      });
    } catch (e) {
      print("カメラの初期化中にエラーが発生しました: $e");
    }
  }

  void _startLocationUpdates() {
    // GPSの位置更新を開始
    _positionSubscription = Geolocator.getPositionStream(
      locationSettings: const LocationSettings(
        accuracy: LocationAccuracy.bestForNavigation,
        distanceFilter: 1, // 1メートル動いたら更新
      ),
    ).listen((Position position) {
      setState(() {
        _currentPosition = position;
        // GPSが更新されたらARポイントを再計算
        _calculateARPoints();
      });
    }, onError: (e) {
      print("GPS更新エラー: $e");
    });
  }

  void _startHeadingUpdates() {
    // コンパスの向きの更新を開始
    _headingSubscription = _compassService.headingStream.listen((double heading) {
      setState(() {
        // heading は 0.0 から 360.0 の正規化された値
        _currentHeading = heading;
        // コンパスが更新されたらARポイントを再計算
        _calculateARPoints();
      });
    }, onError: (e) {
      print("コンパス更新エラー: $e");
    });
  }
  
  // --- 観光スポットデータ取得 ----------------------------------------------------

  void _fetchTouristSpots() async {
    try {
      final querySnapshot = await FirebaseFirestore.instance.collection('tourist_spots').get();
      
      final spots = querySnapshot.docs.map((doc) {
        final data = doc.data();
        return ARPoint(
          name: data['name'] ?? '名前なし',
          imageUrl: data['imageUrl'] ?? '',
          location: LatLng(data['latitude'], data['longitude']),
        );
      }).toList();

      setState(() {
        _arPoints = spots;
      });
      // データ取得後、一度ARポイントを計算
      _calculateARPoints(); 

    } catch (e) {
      print("観光スポットの取得中にエラーが発生しました: $e");
    }
  }

  // --- AR計算ロジック ---------------------------------------------------------
  
  void _calculateARPoints() {
    if (_currentPosition == null) {
      return;
    }

    final currentLat = _currentPosition!.latitude;
    final currentLon = _currentPosition!.longitude;
    final currentHeading = _currentHeading; // コンパスの現在の向き (0-360)

    // AR表示の計算を行う
    final updatedPoints = _arPoints.map((point) {
      // 緯度・経度を個別の double 値として渡す
      final (distanceKm, targetBearing) = _arCalculator.calculateTargetInfo(
        currentLat,
        currentLon,
        point.location.latitude,
        point.location.longitude,
      );
      
      // 画面上の相対角度を計算
      final relativeAngle = _arCalculator.calculateARAngleDifference(
        targetBearing,
        currentHeading,
      );

      point.distance = distanceKm * 1000; // メートルに戻す
      point.relativeAngle = relativeAngle;
      return point;
    }).toList();

    // 画面の更新（ARポイントの位置を更新）
    setState(() {
      _arPoints = updatedPoints;
    });
  }
  
  // --- AI解説ロジック（画面タップ時） ---------------------------------------------
  
// lib/screens/ar_screen.dart の _fetchAndShowAISummary メソッド全体

// lib/screens/ar_screen.dart の _fetchAndShowAISummary メソッド全体

// 画面をタップしたときに、AIによる解説を表示する
void _fetchAndShowAISummary(BuildContext context) async {
  if (_arPoints.isEmpty) {
    return;
  }

  // ルート設定サービスのインスタンスを取得
  final routeStateService = RouteStateService();
  final currentRoute = routeStateService.currentRoute;
  
  ARPoint? targetSpot;
  double minAngleDifference = double.infinity;

  // 1. 画面の中心に最も近いARスポットを探す (候補の特定)
  // relativeAngle が 0.0（画面中央）に最も近いスポットを見つける
  for (final point in _arPoints) {
    final absAngle = point.relativeAngle.abs();
    // 画面中央から±0.3以内（画面の30%以内）のスポットを検出対象とする
    if (absAngle < 0.3 && absAngle < minAngleDifference) {
      minAngleDifference = absAngle;
      targetSpot = point;
    }
  }

  // 2. ルート設定がある場合の優先処理 (ただし、エラー回避のためロジックを簡略化)
  // ルートが設定されている場合でも、タップ時は「画面に写っている」ARPointを優先する。
  // これにより、LatLng型のdestinationオブジェクトのnameプロパティを参照する必要がなくなる。
  if (currentRoute != null && currentRoute.destination != null) {
    // 目的地が LatLng 型の場合、ここで直接名前を参照できないため、
    // ARPointのリストから、座標が最も近いものを探すロジックに拡張することも可能ですが、
    // シンプルに「画面中央のスポット」を解説するという元の要望に立ち返ります。

    // ルート目的地（京都タワーなど）が画面中央の検出範囲内にあるかチェックする代わりに、
    // targetSpot (画面中央の最も近い ARPoint) の情報をそのまま使うようにします。
    // ★★★ これにより、タップ解説は「画面に写っている建物」が常に優先されます ★★★
  }

  // 3. 最終的な対象スポットの確認
  if (targetSpot == null) {
    // 画面の中心に解説できるスポットがない場合
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('画面中央にスポットが見つかりません。')),
    );
    return;
  }
  
  // 4. AIに解説をリクエスト
  // ローディングダイアログ表示
  showDialog(
    context: context,
    barrierDismissible: false,
    builder: (context) => const AlertDialog(
      title: Text('AI解説を生成中'),
      content: LinearProgressIndicator(),
    ),
  );

  // 画面に写っている targetSpot の名前を使って解説をリクエスト
  final summary = await _aiService.generateSpotSummary(targetSpot.name);

  // ローディングダイアログを閉じる
  Navigator.pop(context); 

  // 解説結果を表示
  showDialog(
    context: context,
    builder: (context) => AlertDialog(
      title: Text(targetSpot!.name),
      content: Text(summary),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('閉じる'),
        ),
      ],
    ),
  );
}
  
  // --- ウィジェット構築 -------------------------------------------------------

  // ARポイントのオーバーレイを描画する
  Widget _buildAROverlay(double screenWidth) {
    return Stack(
      children: _arPoints.map((point) {
        // relativeAngle は -1.0 (左端) から 1.0 (右端)
        // 画面外のスポットは表示しない
        if (point.relativeAngle.abs() > 1.0) {
          return const SizedBox.shrink();
        }

        // 画面中央 (0.0) を基準に、スポットの位置を計算
        // -1.0 は screenWidth * 0.0、1.0 は screenWidth * 1.0 に対応させる
        final screenPositionX = (point.relativeAngle * -0.5 + 0.5) * screenWidth;
        
        // 距離に応じて、アイコンのサイズや透明度を調整しても良い (今回は省略)
        // ここでは、距離が近いほど画面下部に表示するようにY位置を計算
        double yPosition = 150 + point.distance / 10; // ダミー計算

        return Positioned(
          left: screenPositionX - 50, // アイコンの中心を合わせるために調整
          top: 350 - yPosition.clamp(0, 300), 
          child: Column(
            children: [
              // ARアイコン（位置）
              Icon(
                Icons.location_on, 
                color: Colors.redAccent, 
                size: 40,
                shadows: [
                  BoxShadow(color: Colors.black.withOpacity(0.5), blurRadius: 5),
                ],
              ),
              // スポット名と距離
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                decoration: BoxDecoration(
                  color: Colors.black.withOpacity(0.5),
                  borderRadius: BorderRadius.circular(5),
                ),
                child: Text(
                  '${point.name}\n${point.distance.toStringAsFixed(0)} m',
                  textAlign: TextAlign.center,
                  style: const TextStyle(color: Colors.white, fontSize: 12),
                ),
              ),
            ],
          ),
        );
      }).toList(),
    );
  }
  
  // 緑枠の現在向いている方向/現在地付近の情報を表示する (チカチカ対策済み)
  Widget _buildCurrentDirectionInfo() {
    if (_currentPosition == null) {
      // GPSがまだ取得できていない場合は表示しない
      return const SizedBox.shrink();
    }

    // FutureBuilder の Future に、一度だけ実行される変数 _currentPlacemarkFuture を使用
    // GPS更新時に再計算されないよう、Future変数に結果を保持する
    if (_currentPlacemarkFuture == null) {
      _currentPlacemarkFuture = geocoding.placemarkFromCoordinates(
        _currentPosition!.latitude,
        _currentPosition!.longitude,
      );
    }

    return FutureBuilder<List<geocoding.Placemark>>(
      future: _currentPlacemarkFuture, 
      builder: (context, snapshot) {
        String infoText = '建物の情報を取得中...';
        Color bgColor = Colors.black.withOpacity(0.6);

        if (snapshot.connectionState == ConnectionState.waiting) {
          infoText = '読み込み中...';
        } else if (snapshot.hasError) {
          infoText = '情報取得エラー';
        } else if (snapshot.data != null && snapshot.data!.isNotEmpty) {
          final placemark = snapshot.data!.first;
          
          // 建物名/POI名
          final name = placemark.name ?? placemark.street ?? '名前不明の場所';
          // 住所の一部
          final subInfo = placemark.street ?? placemark.locality ?? '';

          // ユーザーが見やすいように情報を整形
          infoText = '現在地付近:\n${name}\n(${subInfo})'; 
          bgColor = Colors.green.withOpacity(0.7);
        } else {
          infoText = '現在地付近の建物情報が見つかりません';
        }

        return Center(
          child: Container(
            padding: const EdgeInsets.all(12),
            constraints: const BoxConstraints(maxWidth: 300),
            decoration: BoxDecoration(
              color: bgColor,
              borderRadius: BorderRadius.circular(10),
            ),
            child: Text(
              infoText,
              textAlign: TextAlign.center,
              style: const TextStyle(color: Colors.white, fontSize: 14),
            ),
          ),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    if (!_isCameraInitialized || _cameraController == null || !_cameraController!.value.isInitialized) {
      return const Center(child: CircularProgressIndicator());
    }
    
    final screenWidth = MediaQuery.of(context).size.width;

    return GestureDetector(
      // 画面タップでAI解説を実行
      onTap: () {
        _fetchAndShowAISummary(context);
      },
      child: Scaffold(
        body: Stack(
          children: <Widget>[
            // 1. カメラプレビュー (背景)
            SizedBox(
              width: screenWidth,
              height: MediaQuery.of(context).size.height,
              child: CameraPreview(_cameraController!),
            ),

            // 2. ARオーバーレイ
            _buildAROverlay(screenWidth),

            // 3. 現在方向/ステータス表示 (画面上部)
            Positioned(
              top: 40,
              left: 0,
              right: 0,
              child: _buildCurrentDirectionInfo(),
            ),

            // 4. デバッグ情報（コンパス）
            Positioned(
              bottom: 20,
              left: 20,
              child: Text(
                'Heading: ${_currentHeading.toStringAsFixed(1)}°',
                style: const TextStyle(color: Colors.white, fontSize: 18, fontWeight: FontWeight.bold),
              ),
            ),
            
            // 5. デバッグ情報（GPS）
            Positioned(
              bottom: 40,
              right: 20,
              child: Text(
                'Lat/Lon: ${_currentPosition?.latitude.toStringAsFixed(4) ?? '...'}, ${_currentPosition?.longitude.toStringAsFixed(4) ?? '...'}',
                style: const TextStyle(color: Colors.white, fontSize: 18, fontWeight: FontWeight.bold),
              ),
            ),
          ],
        ),
      ),
    );
  }
  
  // --- ライフサイクル管理 -----------------------------------------------------

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    final CameraController? controller = _cameraController;

    // カメラが初期化されていない、またはコントローラがない場合は無視
    if (controller == null || !controller.value.isInitialized) {
      return;
    }

    if (state == AppLifecycleState.inactive) {
      // アプリが非アクティブになったらカメラを破棄
      controller.dispose();
    } else if (state == AppLifecycleState.resumed) {
      // アプリが再開されたらカメラを再初期化
      _initializeCamera();
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _cameraController?.dispose();
    _positionSubscription?.cancel();
    _headingSubscription?.cancel();
    super.dispose();
  }
}

// ⚠️ 注意: firstWhereOrNull は dart:collection (または別の拡張機能) にある可能性があります。
// 以下の拡張機能を _ARScreenState クラスの外に追加することで、エラーを回避できます。
extension IterableExtensions<T> on Iterable<T> {
  T? firstWhereOrNull(bool Function(T element) test) {
    for (var element in this) {
      if (test(element)) return element;
    }
    return null;
  }
}
