import 'dart:convert';

import '../models/daily_record.dart';
import '../models/day_record.dart';
import '../models/meal.dart';
import '../services/daily_record/daily_record_service.dart';
import '../services/food/meal_service.dart';
import '../services/records/month_cache.dart';
import '../services/sync/sync_service.dart';

/// 캘린더와 날짜 상세가 보여 줄 한 달의 사료, 기운, 메모.
abstract class CalendarRepository {
  /// [month]가 속한 달에서 기록이 있는 날만 담는다. 키는 그날의 현지 자정이다.
  ///
  /// 요청은 날 수와 상관없이 두 번이다. 아직 못 보낸 변경도 들어간다.
  /// 하나라도 받지 못하면 예외가 난다. 빈 날과 모르는 날을 섞지 않기 위해서다.
  Future<Map<DateTime, DayRecord>> fetchMonth({
    required String petId,
    required DateTime month,
  });

  /// 앱을 켠 뒤 받은 적이 있는 달 (네트워크 미사용). 그 뒤 고친 것도 들어 있다.
  /// 받은 적이 없으면 null이다.
  Map<DateTime, DayRecord>? cachedMonth({
    required String petId,
    required DateTime month,
  });

  /// 처음부터 지금까지 사료 기록이 있는 날과 그날 먹은 양(g). 먹은 양을 모르는 날은
  /// null이다. 아직 못 보낸 변경도 들어간다.
  ///
  /// 받지 못하면 앞서 받은 것을 주고, 그것도 없으면 예외가 난다.
  Future<Map<DateTime, double?>> fetchFoodTotals({required String petId});
}

class CalendarRepositoryImpl implements CalendarRepository {
  CalendarRepositoryImpl({
    MealService? meals,
    DailyRecordService? daily,
    SyncService? sync,
    MonthCache? cache,
  })  : _meals = meals ?? MealService.instance,
        _daily = daily ?? DailyRecordService.instance,
        _sync = sync ?? SyncService.instance,
        _cache = cache ?? MonthCache.instance;

  final MealService _meals;
  final DailyRecordService _daily;
  final SyncService _sync;
  final MonthCache _cache;

  int _requestId = 0;
  final _latest = <(String, DateTime), int>{};

  @override
  Map<DateTime, DayRecord>? cachedMonth({
    required String petId,
    required DateTime month,
  }) {
    final records = _cache.of(petId, month);
    return records == null ? null : _days(records);
  }

  @override
  Future<Map<DateTime, DayRecord>> fetchMonth({
    required String petId,
    required DateTime month,
  }) async {
    final start = DateTime(month.year, month.month);
    final end = DateTime(month.year, month.month + 1, 0);
    final request = _latest[(petId, start)] = ++_requestId;

    List<SyncItem> unsentMeals() =>
        MealService.unsent(petId, from: start, to: end);
    List<DailyNote> unsentNotes() => [
          for (final item in _sync.getPendingItems(
            SyncService.dailyNoteType,
            petId,
          ))
            if (DateTime.tryParse(item.date) case final day?
                when !day.isBefore(start) && !day.isAfter(end))
              DailyNote.fromPayload(item.payload, petId: petId, date: day),
        ];

    // 받아 오는 동안 전송이 끝나면 큐에서 빠지므로 먼저 읽어 둔다.
    final before = _cache.of(petId, start) ?? const MonthRecords();
    final mealsBefore = unsentMeals();
    final notesBefore = unsentNotes();
    final oldDays = _unsentByOldApp(petId);
    final (meals, dailies) = await (
      _meals.fetch(petId, start: start, end: end),
      _daily.getRecordsByDateRange(petId, start, end),
    ).wait;
    final now = _cache.of(petId, start) ?? const MonthRecords();

    final notes = {for (final r in dailies) r.recordedDate: r};
    for (final note in [
      ...notesBefore,
      ...unsentNotes(),
      // 받아 오는 동안 저장하고 이미 보낸 것
      for (final MapEntry(key: day, value: note) in now.notes.entries)
        if (jsonEncode(note) != jsonEncode(before.notes[day])) ...note.edits,
    ]) {
      notes[note.date] = DailyRecord.adding(note, to: notes[note.date]);
    }

    final records = MonthRecords(
      notes: notes,
      meals: MealService.changes.over(
        [
          // 하루치는 출시된 앱이 적은 항목만 바꾼다. 그 항목은 적은 순간을 모른다.
          for (final meal in meals)
            if (meal.updatedAt != null || !oldDays.containsKey(meal.date)) meal,
          for (final MapEntry(key: day, value: entries) in oldDays.entries)
            if (!day.isBefore(start) && !day.isAfter(end)) ...entries,
        ],
        before: before.meals,
        now: now.meals,
        unsentBefore: mealsBefore,
        unsentNow: unsentMeals(),
      ),
    );
    if (_latest[(petId, start)] == request) _cache.put(petId, start, records);
    return _days(records);
  }

  @override
  Future<Map<DateTime, double?>> fetchFoodTotals({
    required String petId,
  }) async {
    Set<DateTime> unsentMonths() => {
          for (final type in const [SyncService.mealType, 'food'])
            for (final item in _sync.getPendingItems(type, petId))
              if (DateTime.tryParse(item.date) case final day?)
                DateTime(day.year, day.month),
        };

    // 서버 합계에 없는 변경이 있는 달은 달력과 같은 기록으로 바꾼다. 받아 오는 동안
    // 전송이 끝날 수 있어 앞뒤로 본다.
    final changed = unsentMonths();
    Map<DateTime, double?> totals;
    try {
      totals = await _meals.fetchDailyTotals(petId);
      _cache.foodTotals[petId] = totals;
    } on Object {
      final last = _cache.foodTotals[petId];
      if (last == null) rethrow;
      totals = last;
      // 그 뒤에 고쳐 이미 보낸 것은 큐에 없고 기억해 둔 달에만 있다.
      changed.addAll(_cache.monthsOf(petId));
    }
    changed.addAll(unsentMonths());
    if (changed.isEmpty) return totals;

    final months = [
      for (final month in changed)
        cachedMonth(petId: petId, month: month) ??
            await fetchMonth(petId: petId, month: month),
    ];
    return {
      for (final MapEntry(key: day, value: grams) in totals.entries)
        if (!changed.contains(DateTime(day.year, day.month))) day: grams,
      for (final month in months)
        for (final MapEntry(key: day, value: record) in month.entries)
          if (record.meals.isNotEmpty) day: Meal.eaten(record.meals),
    };
  }

  static Map<DateTime, DayRecord> _days(MonthRecords records) {
    final meals = <DateTime, List<Meal>>{};
    for (final meal in records.meals) {
      (meals[meal.date] ??= []).add(meal);
    }
    return {
      for (final day in {...meals.keys, ...records.notes.keys})
        day: ?DayRecord.from(
          MealHistory.inOrder(meals[day] ?? const []),
          records.notes[day],
        ),
    };
  }

  /// 이 기기의 이전 버전 앱이 쌓아 둔 하루치 사료. ID가 없어 보내기 전에는 고칠 수 없다.
  Map<DateTime, List<Meal>> _unsentByOldApp(String petId) => {
        for (final item in _sync.getPendingItems('food', petId))
          if (DateTime.tryParse(item.date) case final day?)
            day: _entries(petId, day, item.payload),
      };

  static List<Meal> _entries(
    String petId,
    DateTime day,
    Map<String, dynamic> payload,
  ) {
    Meal meal(num grams, {String name = '', bool serving = false, Map? raw}) =>
        Meal(
          petId: petId,
          date: day,
          hour: raw?['recordedMinute'] == null
              ? null
              : raw?['recordedHour'] as int?,
          minute: raw?['recordedMinute'] as int?,
          foodName: name,
          grams: grams.toDouble(),
          memo: raw?['memo'] as String?,
          isServing: serving,
        );
    try {
      return [
        for (final raw in jsonDecode(payload['entriesJson'] as String) as List)
          // ID가 있으면 새 앱의 끼니라 따로 온다.
          if (raw is Map && raw['id'] == null)
            meal(
              raw['grams'] as num? ?? 0,
              name: raw['foodName'] as String? ?? '',
              serving: raw['type'] != 'eating',
              raw: raw,
            ),
      ];
    } on Object {
      // 읽을 수 없는 옛 항목은 합계만 보여 준다.
      return [
        for (final (key, serving) in [
          ('targetGrams', true),
          ('totalGrams', false),
        ])
          if (payload[key] case final num grams when grams > 0)
            meal(grams, serving: serving),
      ];
    }
  }
}
