import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../models/usage_stats.dart';
import '../services/analytics/analytics_service.dart';
import '../services/api/api_client.dart';
import '../services/api/token_service.dart';

/// 이용 통계를 모아도 되는지 묻고, 그 답대로 켜고 끈다.
abstract class UsageStatsRepository {
  /// 로그인한 사용자. 바뀌면 알린다.
  ValueListenable<String?> get currentUserId;

  /// 이 휴대폰에서 마지막으로 알던 [user]의 답. 없으면 null.
  Future<UsageStats?> lastKnown(String user);

  Future<UsageStats> fetch();

  Future<UsageStats> setEnabled(bool enabled);

  /// [user]의 답을 기억하고 그대로 켜거나 끈다. 로그인하지 않았으면 [user]가 null이고 끈다.
  Future<void> apply(String? user, UsageStats stats);
}

class UsageStatsRepositoryImpl implements UsageStatsRepository {
  static const _path = '/users/me/usage-stats';

  // 스플래시가 ApiClient를 다시 만들기 때문에 호출할 때 가져온다.
  ApiClient get _api => ApiClient.instance;

  // 사용자 ID가 들어 있어 탈퇴하면 함께 지워진다.
  static String _key(String user) => 'usage_stats_$user';

  @override
  ValueListenable<String?> get currentUserId =>
      TokenService.instance.currentUserId;

  @override
  Future<UsageStats?> lastKnown(String user) async {
    final enabled =
        (await SharedPreferences.getInstance()).getBool(_key(user));
    return enabled == null
        ? null
        : UsageStats(consented: true, enabled: enabled);
  }

  @override
  Future<UsageStats> fetch() async =>
      UsageStats.fromJson(await _api.get(_path));

  @override
  Future<UsageStats> setEnabled(bool enabled) async => UsageStats.fromJson(
        await _api.put(_path, body: {'enabled': enabled}),
      );

  @override
  Future<void> apply(String? user, UsageStats stats) async {
    await AnalyticsService.instance
        .setCollecting(user != null && stats.collecting);
    if (user == null) return;
    final prefs = await SharedPreferences.getInstance();
    stats.consented
        ? await prefs.setBool(_key(user), stats.enabled)
        : await prefs.remove(_key(user));
  }
}
