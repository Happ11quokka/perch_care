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

  /// [user]가 끈 것을 아직 서버에 보내지 못했는지. 앱을 다시 켜도 남는다.
  Future<bool> isOffUnsent(String user);

  Future<void> setOffUnsent(String user, bool unsent);

  /// 아직 답을 모르는 동안 멈춘다. 부르는 즉시 멈추고, 통계용 번호는 그대로 둔다.
  Future<void> pause();

  /// [user]의 답을 기억하고 그대로 켜거나 끈다. 로그인하지 않았으면 [user]가 null이고 끈다.
  ///
  /// 통계용 번호는 사용자가 끄거나, 로그아웃하거나, 다른 사람이 로그인했을 때만 지운다.
  Future<void> apply(String? user, UsageStats stats);
}

class UsageStatsRepositoryImpl implements UsageStatsRepository {
  static const _path = '/users/me/usage-stats';

  // 스플래시가 ApiClient를 다시 만들기 때문에 호출할 때 가져온다.
  ApiClient get _api => ApiClient.instance;

  // 사용자 ID가 들어 있어 탈퇴하면 함께 지워진다.
  static String _key(String user) => 'usage_stats_$user';
  static String _unsentKey(String user) => 'usage_stats_unsent_$user';

  /// 통계용 번호의 주인. 마지막으로 로그인했던 사용자다.
  static const _ownerKey = 'usage_stats_owner';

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
  Future<bool> isOffUnsent(String user) async =>
      (await SharedPreferences.getInstance()).getBool(_unsentKey(user)) ??
      false;

  @override
  Future<void> setOffUnsent(String user, bool unsent) async {
    final prefs = await SharedPreferences.getInstance();
    unsent
        ? await prefs.setBool(_unsentKey(user), true)
        : await prefs.remove(_unsentKey(user));
  }

  @override
  Future<void> pause() => AnalyticsService.instance.setCollecting(false);

  @override
  Future<void> apply(String? user, UsageStats stats) async {
    // 휴대폰에 적어 둔 것을 읽기 전에 멈춘다.
    final collecting = user != null && stats.collecting;
    if (!collecting) await pause();
    final prefs = await SharedPreferences.getInstance();
    // 로그인이 풀리기만 했으면 주인은 그대로다.
    final owner = user ?? TokenService.instance.ownerId;
    final before = prefs.getString(_ownerKey);
    final turnedOff = user != null &&
        stats.consented &&
        !stats.enabled &&
        prefs.getBool(_key(user)) != false;
    final reset = turnedOff || (before != null && before != owner);
    if (collecting || reset) {
      await AnalyticsService.instance.setCollecting(collecting, reset: reset);
    }
    if (owner != before) {
      owner == null
          ? await prefs.remove(_ownerKey)
          : await prefs.setString(_ownerKey, owner);
    }
    if (user == null) return;
    stats.consented
        ? await prefs.setBool(_key(user), stats.enabled)
        : await prefs.remove(_key(user));
  }
}
