import 'package:flutter_dotenv/flutter_dotenv.dart';

/// Key-value accessor for environment variables provided via `.env`.
class Environment {
  Environment._();

  static String get apiBaseUrl => _require('API_BASE_URL');

  /// 시험용 서버(staging, 이 컴퓨터)에 붙은 앱인지. TestFlight에 올리는 시험용 앱이 그렇다.
  static bool get isTestServer {
    if (!dotenv.isInitialized) return false;
    final host = Uri.tryParse(dotenv.maybeGet('API_BASE_URL') ?? '')?.host ?? '';
    return host.contains('staging') || host == 'localhost' || host == '127.0.0.1';
  }

  /// 병원 지도를 여는 네이버 지도의 Client ID. 없으면 null이고 앱은 목록만 보여 준다.
  static String? get naverMapClientId {
    if (!dotenv.isInitialized) return null;
    final value = dotenv.maybeGet('NAVER_MAP_CLIENT_ID')?.trim();
    return value == null || value.isEmpty ? null : value;
  }

  static String _require(String key) {
    final value = dotenv.maybeGet(key);
    if (value == null || value.isEmpty) {
      throw StateError('Missing `$key` in environment configuration.');
    }
    return value;
  }
}
