import 'daily_record.dart';

/// 하루의 사료, 기운, 메모. 체중은 `WeightHistory`에서 찾는다.
class DayRecord {
  const DayRecord({
    this.foodGrams,
    this.mood,
    this.activityLevel,
    this.memo,
  });

  /// 먹은 양(g). 사료 기록이 없으면 null, 먹은 양을 적지 않았으면 0이다.
  final double? foodGrams;
  final Mood? mood;

  /// 1~5. 새 화면은 묻지 않지만 출시된 앱의 기록에는 있다.
  final int? activityLevel;
  final String? memo;

  bool get isEmpty =>
      foodGrams == null &&
      mood == null &&
      activityLevel == null &&
      memo == null;
}
