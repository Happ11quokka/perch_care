import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';

import 'package:perch_care/src/repositories/report_share_repository.dart';
import 'package:perch_care/src/services/api/api_client.dart';

class MockApiClient extends Mock implements ApiClient {}

void main() {
  late MockApiClient api;
  late ReportShareRepository repo;

  setUp(() {
    api = MockApiClient();
    repo = ReportShareRepositoryImpl(api: api);
  });

  test(
      'shareVetSummary posts to /reports/share/vet-summary/{petId} '
      'and returns share_url', () async {
    when(() => api.post(any()))
        .thenAnswer((_) async => {'share_url': 'https://perchcare.app/s/xyz'});

    final result = await repo.shareVetSummary(
      petId: 'pet-1',
      until: DateTime(2026, 12, 9),
    );

    expect(result, 'https://perchcare.app/s/xyz');
    verify(() => api.post(
          '/reports/share/vet-summary/pet-1?until=2026-12-09',
        )).called(1);
  });

  test('shareVetSummary propagates ApiClient errors', () async {
    when(() => api.post(any())).thenThrow(
      ApiException(statusCode: 500, message: 'boom'),
    );

    await expectLater(
      repo.shareVetSummary(
      petId: 'pet-1',
      until: DateTime(2026, 12, 9),
    ),
      throwsA(isA<ApiException>()),
    );
  });

  test('fetchVetSummary reads the server summary up to the given day', () async {
    when(() => api.get(any(), queryParams: any(named: 'queryParams')))
        .thenAnswer((_) async => {
              'bird_name': '콩이',
              'bird_facts': ['모란앵무'],
              'start': '2026-11-10',
              'end': '2026-12-09',
              'weights': [
                {
                  'date': '2026-12-09',
                  'weight': 38,
                  'measurements': [
                    {'time': '08:10', 'weight': 39.2, 'source': 'manual'},
                    {'time': null, 'weight': 38, 'source': 'manual'},
                  ],
                },
              ],
              'photo_checks': [
                {
                  'date': '2026-12-08',
                  'target': '배설물',
                  'lines': ['변이 초록색으로 보여요'],
                },
              ],
              'memos': [
                {'date': '2026-12-07', 'mood': null, 'memo': '잘 놀았어요'},
              ],
            });

    final summary = await repo.fetchVetSummary(
      petId: 'pet-1',
      until: DateTime(2026, 12, 9),
    );

    verify(() => api.get(
          '/reports/vet-summary/pet-1',
          queryParams: {'until': '2026-12-09'},
        )).called(1);
    expect(summary.weights.single.weight, 38.0);
    expect(summary.weights.single.measurementCount, 2);
    expect(summary.photoChecks.single.lines, ['변이 초록색으로 보여요']);
    expect(summary.memos.single.memo, '잘 놀았어요');
    expect(summary.end, DateTime(2026, 12, 9));
  });
}
