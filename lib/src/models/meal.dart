/// 사료 기록 하나. 이름과 양은 기록할 때의 것이라 사료를 지워도 그대로다.
class Meal {
  const Meal({
    this.id,
    required this.petId,
    required this.date,
    this.hour,
    this.minute,
    this.foodId,
    required this.foodName,
    required this.grams,
    this.memo,
    this.isServing = false,
  });

  factory Meal.fromJson(Map<String, dynamic> json, {required String petId}) {
    final time = (json['recorded_time'] as String?)?.split(':');
    return Meal(
      id: json['id'] as String?,
      petId: petId,
      date: DateTime.parse(json['recorded_date'] as String),
      hour: time == null ? null : int.parse(time[0]),
      minute: time == null ? null : int.parse(time[1]),
      foodId: json['food_id'] as String?,
      foodName: json['food_name'] as String,
      grams: (json['grams'] as num).toDouble(),
      memo: json['memo'] as String?,
      isServing: json['type'] == 'serving',
    );
  }

  /// null이면 출시된 앱이 하루치로 저장한 항목이라 하나씩 고칠 수 없다.
  final String? id;
  final String petId;

  /// 기록한 기기의 현지 날짜와 시각. [hour]가 null이면 시각 모름이다.
  final DateTime date;
  final int? hour;
  final int? minute;

  final String? foodId;
  final String foodName;
  final double grams;
  final String? memo;

  /// 출시된 앱이 적은 "준 양"이다. 먹은 양에 더하지 않는다.
  final bool isServing;

  Meal withId(String id) => Meal(
        id: id,
        petId: petId,
        date: date,
        hour: hour,
        minute: minute,
        foodId: foodId,
        foodName: foodName,
        grams: grams,
        memo: memo,
        isServing: isServing,
      );

  /// `POST /pets/{id}/meals/`의 본문이고 기기에 저장하는 형태다.
  Map<String, dynamic> toJson() => {
        'id': id,
        'recorded_date': date.toIso8601String().split('T').first,
        'recorded_time': hour == null
            ? null
            : '${'$hour'.padLeft(2, '0')}:${'$minute'.padLeft(2, '0')}:00',
        'food_id': foodId,
        'food_name': foodName,
        'grams': grams,
        'memo': memo,
        if (isServing) 'type': 'serving',
      };
}

/// 한 새의 최근 사료 기록.
class MealHistory {
  const MealHistory([this.meals = const []]);

  final List<Meal> meals;

  /// [day]의 기록이 있는지. 출시된 앱이 적은 것과 준 양만 적은 것도 센다.
  bool hasAny(DateTime day) => meals.any((m) => _dateOnly(m.date) == _dateOnly(day));

  static DateTime _dateOnly(DateTime d) => DateTime(d.year, d.month, d.day);

  /// [day]까지의 기록 중 가장 나중 것. [foodId]를 주면 그 사료의 것만 본다.
  /// 출시된 앱이 적은 항목은 등록한 사료가 아니라서 보지 않는다.
  Meal? last(DateTime day, {String? foodId}) {
    Meal? latest;
    for (final meal in meals) {
      if (meal.foodId == null || meal.isServing) continue;
      if (foodId != null && meal.foodId != foodId) continue;
      if (meal.date.isAfter(day)) continue;
      if (latest == null || !_isBefore(meal, latest)) latest = meal;
    }
    return latest;
  }

  static bool _isBefore(Meal a, Meal b) {
    final days = a.date.compareTo(b.date);
    return days < 0 || (days == 0 && _minutes(a) < _minutes(b));
  }

  static int _minutes(Meal m) => (m.hour ?? 0) * 60 + (m.minute ?? 0);
}
