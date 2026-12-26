import 'package:flutter/foundation.dart';
import 'package:perch_care/src/models/usage_stats.dart';
import 'package:perch_care/src/repositories/usage_stats_repository.dart';

/// 동의하고 끄지 않은 사용자로 시작한다.
class FakeUsageStats implements UsageStatsRepository {
  @override
  final ValueNotifier<String?> currentUserId = ValueNotifier('user-a');

  final server = <String, UsageStats>{
    'user-a': const UsageStats(consented: true, enabled: true),
  };
  final phone = <String, UsageStats>{};

  /// 끈 것을 아직 서버에 보내지 못한 사용자.
  final unsent = <String>{};
  bool offline = false;

  /// 이 휴대폰이 지금 모으는지. 한 번도 정하지 않았으면 null이다.
  bool? collecting;

  @override
  Future<UsageStats?> lastKnown(String user) async => phone[user];

  @override
  Future<UsageStats> fetch() async {
    final user = currentUserId.value;
    if (offline) throw Exception('offline');
    return server[user] ?? UsageStats.unknown;
  }

  @override
  Future<UsageStats> setEnabled(bool enabled) async {
    final now = await fetch();
    return server[currentUserId.value!] =
        UsageStats(consented: now.consented, enabled: enabled);
  }

  @override
  Future<bool> isOffUnsent(String user) async => unsent.contains(user);

  @override
  Future<void> setOffUnsent(String user, bool value) async =>
      value ? unsent.add(user) : unsent.remove(user);

  @override
  Future<void> pause() async => collecting = false;

  @override
  Future<void> apply(String? user, UsageStats stats) async {
    collecting = user != null && stats.collecting;
    if (user != null) phone[user] = stats;
  }
}
