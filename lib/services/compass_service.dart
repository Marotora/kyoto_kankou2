// lib/services/compass_service.dart

import 'package:flutter_compass/flutter_compass.dart';

class CompassService {
  // 現在のコンパスの向きを監視するStream
  Stream<double> get headingStream {
    return FlutterCompass.events!.map((event) {
      // センサーから取得した向き (0-360度)
      double? heading = event.heading;
      
      // nullチェックと、角度を正規化
      if (heading == null) {
        return 0.0;
      }
      return heading;
    });
  }
}
