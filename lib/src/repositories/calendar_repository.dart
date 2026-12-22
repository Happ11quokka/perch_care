import 'dart:convert';

import '../models/daily_record.dart';
import '../models/day_record.dart';
import '../services/daily_record/daily_record_service.dart';
import '../services/food/food_record_service.dart';
import '../services/sync/sync_service.dart';

/// 캘린더가 보여 줄 한 달의 사료, 기운, 메모.
abstract class CalendarRepository {
  /// [month]가 속한 달에서 기록이 있는 날만 담는다. 키는 그날의 현지 자정이다.
  ///
  /// 요청은 날 수와 상관없이 두 번이다. 아직 못 보낸 기록도 들어간다.
  /// 하나라도 받지 못하면 예외가 난다. 빈 날과 모르는 날을 섞지 않기 위해서다.
  Future<Map<DateTime, DayRecord>> fetchMonth({
    required String petId,
    required DateTime month,
  });
}

class CalendarRepositoryImpl implements CalendarRepository {
  CalendarRepositoryImpl({
    FoodRecordService? food,
    DailyRecordService? daily,
    SyncService? sync,
  })  : _food = food ?? FoodRecordService.instance,
        _daily = daily ?? DailyRecordService.instance,
        _sync = sync ?? SyncService.instance;

  final FoodRecordService _food;
  final DailyRecordService _daily;
  final SyncService _sync;

  @override
  Future<Map<DateTime, DayRecord>> fetchMonth({
    required String petId,
    required DateTime month,
  }) async {
    final start = DateTime(month.year, month.month);
    final end = DateTime(month.year, month.month + 1, 0);

    final foods = <DateTime, double?>{};
    // 그날 합계에 이미 들어 있는 끼니의 ID.
    final counted = <String>{};
    void putFood(
        DateTime day, num eaten, num served, int count, String? entriesJson) {
      final mealIds = _mealIds(entriesJson);
      // 항목을 모두 지운 날도 줄은 남는다. 끼니는 0g이어도 기록이다.
      foods[day] = count > 0 && (eaten > 0 || served > 0 || mealIds.isNotEmpty)
          ? eaten.toDouble()
          : null;
      counted.addAll(mealIds);
    }

    // 받아 오는 동안 전송이 끝나면 큐에서 빠지므로 먼저 읽어 둔다.
    final unsent = _sync.getPendingItems('food', petId);
    final unsentMeals = _sync.getPendingItems(SyncService.mealType, petId);
    final unsentNotes =
        _sync.getPendingItems(SyncService.dailyNoteType, petId);
    final (foodRecords, dailies) = await (
      _food.getByRange(petId, start, end),
      _daily.getRecordsByDateRange(petId, start, end),
    ).wait;

    for (final r in foodRecords) {
      putFood(
          r.recordedDate, r.totalGrams, r.targetGrams, r.count, r.entriesJson);
    }
    for (final item in unsent) {
      final day = DateTime.tryParse(item.date);
      if (day == null || day.isBefore(start) || day.isAfter(end)) continue;
      putFood(
        day,
        item.payload['totalGrams'] as num? ?? 0,
        item.payload['targetGrams'] as num? ?? 0,
        (item.payload['count'] as num? ?? 0).toInt(),
        item.payload['entriesJson'] as String?,
      );
    }
    // 하루치는 그날 값을 바꾸지만 끼니는 더한다. 받아 오는 동안 도착한 것은 이미 들어 있다.
    for (final item in unsentMeals) {
      final day = DateTime.tryParse(item.date);
      if (day == null || day.isBefore(start) || day.isAfter(end)) continue;
      if (!counted.add(item.entityId)) continue;
      foods[day] = (foods[day] ?? 0) + (item.payload['grams'] as num);
    }

    final daily = {for (final r in dailies) r.recordedDate: r};
    for (final item in unsentNotes) {
      final day = DateTime.tryParse(item.date);
      if (day == null || day.isBefore(start) || day.isAfter(end)) continue;
      final note =
          DailyNote.fromPayload(item.payload, petId: petId, date: day);
      daily[day] = (daily[day] ?? DailyRecord(petId: petId, recordedDate: day))
          .withNote(note);
    }
    final days = <DateTime, DayRecord>{};
    for (final day in {...foods.keys, ...daily.keys}) {
      final note = daily[day];
      final memo = note?.notes?.trim();
      final record = DayRecord(
        foodGrams: foods[day],
        mood: Mood.fromValue(note?.mood),
        activityLevel: note?.activityLevel,
        memo: memo == null || memo.isEmpty ? null : memo,
      );
      if (!record.isEmpty) days[day] = record;
    }
    return days;
  }

  static List<String> _mealIds(String? entriesJson) {
    if (entriesJson == null) return const [];
    try {
      return [
        for (final entry in jsonDecode(entriesJson) as List)
          if (entry case {'id': final String id}) id,
      ];
    } on Object {
      return const []; // 읽을 수 없는 옛 항목
    }
  }
}
