import 'dart:async';
import 'dart:convert';

import 'package:uuid/uuid.dart';

import '../models/daily_record.dart';
import '../models/day_progress.dart';
import '../services/daily_record/daily_record_service.dart';
import '../services/daily_record/day_progress_storage.dart';
import '../services/records/month_cache.dart';
import '../services/sync/local_changes.dart';
import '../services/sync/sync_service.dart';

/// 하루 기록(기운, 메모) Repository.
///
/// [saveNote]로 바꿀 항목만 저장한다. 읽는 값에는 아직 보내지 않은 것도 들어 있다.
abstract class DailyRecordRepository {
  /// 기기에 있는 [day]의 기운·메모와 건너뛴 단계 (네트워크 미사용).
  Future<DayProgress> fetchLocal(String petId, DateTime day);

  /// 서버의 하루 기록. 오늘 것이면 [fetchLocal]이 읽는 값도 바꾼다.
  Future<DailyRecord?> getByDate(String petId, DateTime date);

  /// 기운과 메모 중 [note]에 담긴 것만 저장한다. 그날의 나머지 항목은 그대로다.
  /// 기기에 남으면 돌아오고, 서버 전송은 기다리지 않는다. 지우는 것도 이것으로 한다.
  Future<void> saveNote(DailyNote note);

  /// 이 새는 [day]에 [step]을 건너뛴다.
  Future<void> skipStep(String petId, DateTime day, RecordStep step);
}

class DailyRecordRepositoryImpl implements DailyRecordRepository {
  DailyRecordRepositoryImpl({
    DailyRecordService? service,
    SyncService? sync,
    DayProgressStorage? storage,
  })  : _service = service ?? DailyRecordService.instance,
        _sync = sync ?? SyncService.instance,
        _storage = storage ?? DayProgressStorage.instance;

  final DailyRecordService _service;
  final SyncService _sync;
  final DayProgressStorage _storage;

  @override
  Future<DayProgress> fetchLocal(String petId, DateTime day) =>
      _storage.load(petId, day);

  @override
  Future<DailyRecord?> getByDate(String petId, DateTime date) async {
    // 받아 오는 동안 전송이 끝나면 큐에서 빠지므로 먼저 읽어 둔다.
    final before = (await _storage.load(petId, date)).note;
    final unsent = _unsent(petId, date);
    var record = await _service.getRecordByDate(petId, date);
    final after = (await _storage.load(petId, date)).note;

    for (final note in [
      ...unsent,
      ..._unsent(petId, date),
      // 받아 오는 동안 저장하고 이미 보낸 것
      if (jsonEncode(after) != jsonEncode(before)) ...?after?.edits,
    ]) {
      record = DailyRecord.adding(note, to: record);
    }
    await _keepNote(petId, date, record);
    return record;
  }

  @override
  Future<void> saveNote(DailyNote written) async {
    final seen = (await _storage.load(written.petId, written.date)).note ??
        MonthCache.instance.of(written.petId, written.date)?.notes[written.date];
    final note = written.at(
      changeTimeAfter(seen?.updatedAt, written.editedAt),
    );
    // 큐에 먼저 넣는다. 로컬만 저장하고 앱이 꺼지면 서버로 갈 길이 없다.
    await _sync.enqueue(
      SyncItem(
        type: SyncService.dailyNoteType,
        petId: note.petId,
        date: SyncService.dateKey(note.date),
        // 항목마다 고친 시각이 다르므로 앞서 저장한 것과 합치지 않는다.
        entityId: const Uuid().v4(),
        payload: note.toPayload(),
      ),
    );
    await _storage.update(
      note.petId,
      note.date,
      (day) => DayProgress(
        note: DailyRecord.adding(note, to: day.note),
        skipped: day.skipped,
      ),
    );
    MonthCache.instance.addNote(note);
    unawaited(_sync.processQueue());
  }

  @override
  Future<void> skipStep(String petId, DateTime day, RecordStep step) =>
      _storage.update(
        petId,
        day,
        (day) => DayProgress(note: day.note, skipped: {...day.skipped, step}),
      );

  List<DailyNote> _unsent(String petId, [DateTime? date]) => [
        for (final item in _items(petId))
          if (date == null || item.date == SyncService.dateKey(date))
            DailyNote.fromPayload(
              item.payload,
              petId: petId,
              date: DateTime.parse(item.date),
            ),
      ];

  List<SyncItem> _items(String petId) =>
      _sync.getPendingItems(SyncService.dailyNoteType, petId);

  Future<void> _keepNote(String petId, DateTime day, DailyRecord? note) =>
      _storage.update(
        petId,
        day,
        (day) => DayProgress(note: note, skipped: day.skipped),
      );
}
