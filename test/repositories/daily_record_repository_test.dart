import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:perch_care/src/models/daily_record.dart';
import 'package:perch_care/src/repositories/daily_record_repository.dart';
import 'package:perch_care/src/services/daily_record/daily_record_service.dart';

class MockDailyRecordService extends Mock implements DailyRecordService {}

DailyRecord _record({String petId = 'p1'}) => DailyRecord(
      petId: petId,
      recordedDate: DateTime(2026, 4, 18),
      mood: 'good',
    );

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  late MockDailyRecordService service;
  late DailyRecordRepository repo;

  setUp(() {
    SharedPreferences.setMockInitialValues({});
    service = MockDailyRecordService();
    repo = DailyRecordRepositoryImpl(service: service);
  });

  test('getByDate delegates to service', () async {
    when(() => service.getRecordByDate(any(), any()))
        .thenAnswer((_) async => _record());
    final result = await repo.getByDate('p1', DateTime(2026, 4, 18));
    expect(result, isNotNull);
    verify(() => service.getRecordByDate('p1', DateTime(2026, 4, 18))).called(1);
  });
}
