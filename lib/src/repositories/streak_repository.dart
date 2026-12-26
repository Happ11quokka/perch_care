import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../models/streak.dart';
import '../services/api/api_client.dart';
import '../services/api/token_service.dart';
import '../services/sync/sync_service.dart';

/// 이 휴대폰에서 오늘 이미 보였는지 남기는 것. 손으로 저장한 체중과 쉼터가 잰 체중이 함께
/// 쓴다.
enum StreakMoment {
  /// 배지의 `+1`. 쉼터 기능이 켜져 있을 때만 남기고, 그때는 하루에 한 번만 보인다.
  gain,

  /// 7·30·100일의 축하 시트. 언제나 하루에 한 번만 열린다.
  sheet,
}

/// 연속 기록. 서버가 센 값을 기기에 남겨 두고, 보내지 않은 체중을 더해 돌려준다.
abstract class StreakRepository {
  /// 기록이 서버에 도착했거나 로그인한 사용자가 바뀌면 알린다. 다시 읽을 때다.
  Listenable get changes;

  /// 네트워크 없이 아는 값. 이 기기에서 받은 적이 없으면 null이다.
  Future<Streak?> local();

  /// 서버가 다시 센 값. 로그인하지 않았거나 그사이 사용자가 바뀌었으면 null이다.
  /// 지운 체중을 서버가 아직 모를 때도 null이다. 지운 날까지 센 답이 오기 때문이다.
  Future<Streak?> fetch();

  /// 이 새의 [day] 체중을 모두 지웠다고 기기의 값에 남긴다. [someoneWeighed]는 다른
  /// 새의 그날 체중이 남아 있는지다.
  Future<void> forgetDay(
    String petId,
    DateTime day, {
    required bool someoneWeighed,
  });

  /// [day]에 이 휴대폰에서 이미 보인 것.
  Future<Set<StreakMoment>> shownOn(DateTime day);
  Future<void> rememberShown(StreakMoment moment, DateTime day);
}

class StreakRepositoryImpl implements StreakRepository {
  // 스플래시가 ApiClient를 다시 만들기 때문에 호출할 때 가져온다.
  ApiClient get _api => ApiClient.instance;
  TokenService get _tokens => TokenService.instance;
  SyncService get _sync => SyncService.instance;

  static String _key(String userId) => 'streak_$userId';

  @override
  late final Listenable changes = Listenable.merge([
    _tokens.currentUserId,
    _sync.recordsArrived,
  ]);

  @override
  Future<Streak?> local() async {
    final prefs = await SharedPreferences.getInstance();
    final user = _tokens.userId;
    if (user == null) return null;
    final saved = prefs.getString(_key(user));
    if (saved == null) return null;
    final streak = _withUnsent(
      Streak.fromJson(jsonDecode(saved) as Map<String, dynamic>),
      _unsent(),
    );
    // 전송이 끝나 큐에서 빠진 뒤에도, 서버 답이 오기 전까지 더한 날이 보이게 남긴다.
    await prefs.setString(_key(user), jsonEncode(streak.toJson()));
    return streak;
  }

  @override
  Future<void> forgetDay(
    String petId,
    DateTime day, {
    required bool someoneWeighed,
  }) async {
    final streak = await local();
    final user = _tokens.userId;
    if (streak == null || user == null) return;
    final next = streak.without(petId, day, someoneWeighed: someoneWeighed);
    (await SharedPreferences.getInstance())
        .setString(_key(user), jsonEncode(next.toJson()));
  }

  @override
  Future<Streak?> fetch() async {
    final prefs = await SharedPreferences.getInstance();
    final user = _tokens.userId;
    if (user == null) return null;
    // 받아 오는 동안 전송이 끝나면 큐에서 빠지므로 먼저 적어 둔다.
    final before = _unsent();
    final response = await _api.get('/users/me/streak');
    if (_tokens.userId != user) return null;
    if ([...before, ..._unsent()].any((i) => i.isDelete)) return null;
    final streak = _withUnsent(
      Streak.fromJson(response as Map<String, dynamic>),
      [...before, ..._unsent()],
    );
    await prefs.setString(_key(user), jsonEncode(streak.toJson()));
    return streak;
  }

  // 키에 사용자 ID가 있어 탈퇴하면 함께 지워진다.
  static String _shownKey(String userId) => 'streak_shown_$userId';

  @override
  Future<Set<StreakMoment>> shownOn(DateTime day) async =>
      _shown(await SharedPreferences.getInstance(), day);

  /// 날짜와 그날 보인 것의 이름. 날이 바뀌면 새로 적는다.
  Set<StreakMoment> _shown(SharedPreferences prefs, DateTime day) {
    final saved = prefs.getStringList(_shownKey(_tokens.userId ?? '')) ?? [];
    return {
      if (saved.firstOrNull == SyncService.dateKey(day))
        for (final moment in StreakMoment.values)
          if (saved.contains(moment.name)) moment,
    };
  }

  @override
  Future<void> rememberShown(StreakMoment moment, DateTime day) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setStringList(_shownKey(_tokens.userId ?? ''), [
      SyncService.dateKey(day),
      for (final shown in {..._shown(prefs, day), moment}) shown.name,
    ]);
  }

  List<SyncItem> _unsent() =>
      _sync.getPendingItems(SyncService.weightMeasurementType);

  static Streak _withUnsent(Streak streak, List<SyncItem> items) {
    // 고친 것은 날짜와 입력한 순간이 그대로라 세는 값이 바뀌지 않는다.
    final byDay = [...items.where((i) => !i.isEdit && !i.isDelete)]
      ..sort((a, b) => a.date.compareTo(b.date));
    return byDay.fold(
      streak,
      (streak, item) => streak.add(
        item.petId,
        DateTime.parse(item.date),
        StreakEntry.fromMeasurement(item.payload),
      ),
    );
  }
}
