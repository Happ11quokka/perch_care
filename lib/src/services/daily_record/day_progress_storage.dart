import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../models/daily_record.dart';
import '../../models/day_progress.dart';
import '../sync/sync_service.dart';

/// 새마다 가장 최근 하루의 [DayProgress]를 기기에 둔다. 앱을 껐다 켜거나 오프라인이어도
/// 기록 버튼이 남은 일을 안다.
class DayProgressStorage {
  DayProgressStorage._();
  static final instance = DayProgressStorage._();

  static const _keyPrefix = 'day_progress_';

  Future<DayProgress> load(String petId, DateTime day) async {
    final prefs = await SharedPreferences.getInstance();
    final saved = _read(prefs, petId);
    return saved?.date == SyncService.dateKey(day)
        ? saved!.progress
        : const DayProgress();
  }

  /// [day]보다 나중 날이 남아 있으면 아무것도 바꾸지 않는다. 오늘보다도 나중이면 휴대폰
  /// 날짜가 앞서 있을 때 적은 것이라 덮는다.
  ///
  /// 읽고 쓰는 사이에 기다리지 않아서 동시에 불러도 서로의 변경을 덮지 않는다.
  Future<void> update(
    String petId,
    DateTime day,
    DayProgress Function(DayProgress) change,
  ) async {
    final prefs = await SharedPreferences.getInstance();
    final date = SyncService.dateKey(day);
    final saved = _read(prefs, petId);
    if (saved != null &&
        saved.date.compareTo(date) > 0 &&
        saved.date.compareTo(SyncService.dateKey(DateTime.now())) <= 0) {
      return;
    }

    final next =
        change(saved?.date == date ? saved!.progress : const DayProgress());
    await prefs.setString(
      '$_keyPrefix$petId',
      jsonEncode({
        'date': date,
        'note': next.note?.toJson(),
        'skipped': [for (final step in next.skipped) step.name],
      }),
    );
  }

  /// 기기에 둔 것을 모두 지운다.
  Future<void> clear() async {
    final prefs = await SharedPreferences.getInstance();
    for (final key in prefs.getKeys().where((k) => k.startsWith(_keyPrefix))) {
      await prefs.remove(key);
    }
  }

  ({String date, DayProgress progress})? _read(
    SharedPreferences prefs,
    String petId,
  ) {
    final raw = prefs.getString('$_keyPrefix$petId');
    if (raw == null) return null;
    try {
      final json = jsonDecode(raw) as Map<String, dynamic>;
      final note = json['note'] as Map<String, dynamic>?;
      return (
        date: json['date'] as String,
        progress: DayProgress(
          note: note == null ? null : DailyRecord.fromJson(note),
          skipped: {
            for (final name in json['skipped'] as List)
              RecordStep.values.byName(name as String),
          },
        ),
      );
    } catch (e) {
      debugPrint('[DayProgressStorage] Skipping corrupted item: $e');
      return null;
    }
  }
}
