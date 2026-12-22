import 'daily_record.dart';
import 'meal.dart';

/// 하루의 사료, 기운, 메모. 체중은 `WeightHistory`에서 찾는다.
class DayRecord {
  const DayRecord({
    this.meals = const [],
    this.foodGrams,
    this.mood,
    this.activityLevel,
    this.memo,
  });

  /// [meals]와 [note]를 모아 만든다. 둘 다 없으면 null이다.
  static DayRecord? from(List<Meal> meals, DailyRecord? note) {
    final memo = note?.notes?.trim();
    final record = DayRecord(
      meals: meals,
      foodGrams: meals.isEmpty
          ? null
          : meals
              .where((m) => !m.isServing)
              .fold<double>(0, (sum, m) => sum + m.grams),
      mood: Mood.fromValue(note?.mood),
      activityLevel: note?.activityLevel,
      memo: memo == null || memo.isEmpty ? null : memo,
    );
    return record.isEmpty ? null : record;
  }

  /// 그날의 끼니. 시각 순이고 시각 모름은 맨 앞이다.
  final List<Meal> meals;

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
