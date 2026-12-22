import '../../models/daily_record.dart';
import '../../models/meal.dart';

/// 한 달의 사료와 하루 기록. 아직 보내지 않은 변경까지 들어 있다.
class MonthRecords {
  const MonthRecords({this.meals = const [], this.notes = const {}});

  final List<Meal> meals;

  /// 키는 그날의 현지 자정이다.
  final Map<DateTime, DailyRecord> notes;
}

/// 받은 달을 앱이 켜져 있는 동안 기억한다. 지난 날을 고치면 서버 답을 기다리지 않고
/// 여기에서 바꿔 바로 보여 준다. 오프라인에서도 같다.
class MonthCache {
  MonthCache._();
  static final instance = MonthCache._();

  final _months = <(String, int, int), MonthRecords>{};

  static (String, int, int) _key(String petId, DateTime day) =>
      (petId, day.year, day.month);

  MonthRecords? of(String petId, DateTime day) => _months[_key(petId, day)];

  void put(String petId, DateTime month, MonthRecords records) =>
      _months[_key(petId, month)] = records;

  /// 받아 둔 [petId]의 달. 1일로 나타낸다.
  Iterable<DateTime> monthsOf(String petId) => [
        for (final (id, year, month) in _months.keys)
          if (id == petId) DateTime(year, month),
      ];

  /// 마지막으로 받은 하루치 합계. 키는 새의 ID다. 그 뒤의 변경은 들어 있지 않다.
  final foodTotals = <String, Map<DateTime, double?>>{};

  void clear() {
    _months.clear();
    foodTotals.clear();
  }

  void putMeal(Meal meal) => _changeMeals(meal, (meals) {
        final at = meals.indexWhere((m) => m.id == meal.id);
        return at < 0 ? [...meals, meal] : ([...meals]..[at] = meal);
      });

  void removeMeal(Meal meal) => _changeMeals(
        meal,
        (meals) => [...meals.where((m) => m.id != meal.id)],
      );

  void _changeMeals(Meal meal, List<Meal> Function(List<Meal>) change) {
    final month = of(meal.petId, meal.date);
    if (month == null) return;
    put(
      meal.petId,
      meal.date,
      MonthRecords(meals: change(month.meals), notes: month.notes),
    );
  }

  void addNote(DailyNote note) {
    final month = of(note.petId, note.date);
    if (month == null) return;
    put(
      note.petId,
      note.date,
      MonthRecords(
        meals: month.meals,
        notes: {
          ...month.notes,
          note.date: DailyRecord.adding(note, to: month.notes[note.date]),
        },
      ),
    );
  }
}
