import 'package:flutter/foundation.dart';
import '../../models/breed_standard.dart';
import '../api/api_client.dart';

/// 품종 표준 데이터 서비스 (세션 내 캐시)
class BreedService {
  BreedService._();
  static final instance = BreedService._();

  final _api = ApiClient.instance;

  // 세션 내 캐시 (품종 데이터는 변경 빈도 낮음)
  List<BreedStandard>? _cachedBreeds;
  String? _cachedLanguage;

  /// 전체 품종 목록. 이름이 앱 언어로 오므로 언어를 바꾸면 다시 받는다.
  /// 받지 못하면 예외를 던진다.
  Future<List<BreedStandard>> loadBreeds({bool forceRefresh = false}) async {
    final language = _api.acceptLanguage;
    final cached = _cachedBreeds;
    if (!forceRefresh && cached != null && _cachedLanguage == language) {
      return cached;
    }
    final response = await _api.get('/breed-standards/');
    final breeds = (response as List)
        .map((json) => BreedStandard.fromJson(json))
        .toList();
    _cachedBreeds = breeds;
    _cachedLanguage = language;
    return breeds;
  }

  /// 전체 품종 목록 조회 (캐시-우선). 실패하면 가진 것이라도 돌려준다.
  Future<List<BreedStandard>> fetchBreedStandards({bool forceRefresh = false}) async {
    try {
      return await loadBreeds(forceRefresh: forceRefresh);
    } catch (e) {
      debugPrint('[BreedService] fetchBreedStandards() failed: $e');
      return _cachedBreeds ?? [];
    }
  }

  /// ID로 품종 조회
  Future<BreedStandard?> fetchBreedById(String breedId) async {
    // 캐시에서 먼저 검색
    if (_cachedBreeds != null) {
      try {
        return _cachedBreeds!.firstWhere((b) => b.id == breedId);
      } catch (_) {
        // not found in cache
      }
    }

    try {
      final response = await _api.get('/breed-standards/$breedId');
      return BreedStandard.fromJson(response);
    } catch (e) {
      debugPrint('[BreedService] fetchBreedById($breedId) failed: $e');
      return null;
    }
  }

  /// 캐시 무효화
  void invalidateCache() {
    _cachedBreeds = null;
  }
}
