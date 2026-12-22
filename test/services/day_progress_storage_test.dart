import 'package:flutter_test/flutter_test.dart';
import 'package:perch_care/src/models/day_progress.dart';
import 'package:perch_care/src/services/daily_record/day_progress_storage.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  final storage = DayProgressStorage.instance;
  final now = DateTime.now();
  DateTime day(int offset) => DateTime(now.year, now.month, now.day + offset);

  Future<void> skip(DateTime day, RecordStep step) => storage.update(
      'p1', day, (before) => DayProgress(skipped: {...before.skipped, step}));
  Future<Set<RecordStep>> skipped(DateTime day) async =>
      (await storage.load('p1', day)).skipped;

  setUp(() => SharedPreferences.setMockInitialValues({}));

  test('휴대폰 날짜가 앞서 있을 때 적은 것이 남아 있어도 오늘을 기억한다', () async {
    await skip(day(3), RecordStep.memo);
    await skip(day(0), RecordStep.food);
    expect(await skipped(day(0)), {RecordStep.food});
  });

  test('지난 날을 고쳐도 오늘 것은 남는다', () async {
    await skip(day(0), RecordStep.food);
    await skip(day(-1), RecordStep.memo);
    expect(await skipped(day(0)), {RecordStep.food});
  });
}
