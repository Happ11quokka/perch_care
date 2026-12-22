import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../models/app_feature.dart';
import '../services/api/api_client.dart';
import '../services/api/token_service.dart';

/// 지금 사용자에게 켜진 기능. 결과에 없는 기능은 꺼진 것이다.
abstract class FeatureSwitchRepository {
  /// 로그인한 사용자가 바뀌면 알린다.
  Listenable get userChanges;

  /// 이 기기에서 이 사용자가 마지막으로 받은 값. 받은 적이 없으면 빈 집합.
  Future<Set<AppFeature>> lastKnown();

  /// 서버에서 받아 저장한다. 실패하면 예외를 던지고 저장된 값은 그대로 둔다.
  Future<Set<AppFeature>> fetch();
}

class FeatureSwitchRepositoryImpl implements FeatureSwitchRepository {
  FeatureSwitchRepositoryImpl({TokenService? tokenService})
      : _tokenService = tokenService ?? TokenService.instance;

  final TokenService _tokenService;

  // 테스트 사용자 여부가 사람마다 달라 사용자별로 저장한다.
  String _cacheKey(String userId) => 'feature_switches_$userId';

  @override
  Listenable get userChanges => _tokenService.currentUserId;

  @override
  Future<Set<AppFeature>> lastKnown() async {
    final userId = _tokenService.userId;
    if (userId == null) return const {};
    final prefs = await SharedPreferences.getInstance();
    return AppFeature.fromKeys(
      prefs.getStringList(_cacheKey(userId)) ?? const [],
    );
  }

  @override
  Future<Set<AppFeature>> fetch() async {
    final userId = _tokenService.userId;
    if (userId == null) return const {};
    // 스플래시가 ApiClient를 다시 만들기 때문에 호출할 때 가져온다.
    final response = await ApiClient.instance.get('/feature-switches');
    final enabled = AppFeature.fromKeys(
      ((response as Map<String, dynamic>)['enabled'] as List).cast<String>(),
    );
    final prefs = await SharedPreferences.getInstance();
    await prefs.setStringList(
      _cacheKey(userId),
      [for (final feature in enabled) feature.key],
    );
    return enabled;
  }
}
