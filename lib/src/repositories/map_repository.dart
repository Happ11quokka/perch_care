import 'package:flutter/foundation.dart';
import 'package:flutter_naver_map/flutter_naver_map.dart';

import '../config/environment.dart';

/// 지도를 시작할 수 없다. 목록으로 찾게 한다.
class MapUnavailableException implements Exception {
  const MapUnavailableException();
}

abstract class MapRepository {
  /// 지도를 쓸 준비를 한다. 이때부터 지도 회사와 통신하므로 사용자가 지도를 열 때만 부른다.
  ///
  /// 못 하면 [MapUnavailableException]. 인증은 지도를 그리면서 따로 하므로, 나중에라도
  /// 거절되면(잘못된 ID, 사용량 초과) [onRefused]를 부른다.
  Future<void> start({required VoidCallback onRefused});
}

class MapRepositoryImpl implements MapRepository {
  final _sdk = FlutterNaverMap();

  /// 네이버가 이 앱을 받아 주지 않았다. 다시 물어도 같고, SDK가 또 알려 주지 않으면 빈 지도가
  /// 남으므로 앱을 다시 켤 때까지 열지 않는다.
  bool _refused = false;

  @override
  Future<void> start({required VoidCallback onRefused}) async {
    final clientId = Environment.naverMapClientId;
    if (clientId == null || _refused) throw const MapUnavailableException();
    try {
      await _sdk.init(
        clientId: clientId,
        onAuthFailed: (reason) {
          // 인터넷이 끊긴 것처럼 까닭을 모르면 다음에 다시 해 본다.
          _refused = reason is! NAnotherAuthFailedException;
          onRefused();
        },
      );
    } catch (_) {
      throw const MapUnavailableException();
    }
  }
}
