/// 이용 통계를 모아도 되는지. 규칙은 서버의 `usage_stats_service.py`가 정한다.
class UsageStats {
  const UsageStats({required this.consented, required this.enabled});

  factory UsageStats.fromJson(Map<String, dynamic> json) => UsageStats(
        consented: json['consented'] as bool,
        enabled: json['enabled'] as bool,
      );

  /// 아직 모른다. 모으지 않는다.
  static const unknown = UsageStats(consented: false, enabled: true);

  /// 새 앱에서 동의했다.
  final bool consented;

  /// 설정에서 끄지 않았다.
  final bool enabled;

  bool get collecting => consented && enabled;
}
