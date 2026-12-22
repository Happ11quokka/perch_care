import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:perch_care/src/models/visit_summary.dart';
import 'package:perch_care/src/providers/locale_provider.dart';
import 'package:perch_care/src/providers/repository_providers.dart';
import 'package:perch_care/src/providers/today_provider.dart';
import 'package:perch_care/src/repositories/report_share_repository.dart';
import 'package:perch_care/src/view_models/visit_summary/visit_summary_view_model.dart';

class _MockReportShareRepository extends Mock
    implements ReportShareRepository {}

final _today = DateTime(2026, 12, 9);
final _provider = visitSummaryViewModelProvider('p1');

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late _MockReportShareRepository repo;
  late ProviderContainer container;
  late DateTime now;

  VisitSummary summaryUntil(DateTime day) => VisitSummary(
        birdName: '콩이',
        start: DateTime(day.year, day.month, day.day - 29),
        end: day,
      );

  setUpAll(() => registerFallbackValue(_today));

  setUp(() {
    SharedPreferences.setMockInitialValues({});
    now = _today.add(const Duration(hours: 8));
    repo = _MockReportShareRepository();
    when(() => repo.fetchVetSummary(petId: 'p1', until: any(named: 'until')))
        .thenAnswer((i) async =>
            summaryUntil(i.namedArguments[#until] as DateTime));
    when(() => repo.unsentCount('p1')).thenReturn(0);
    container = ProviderContainer(overrides: [
      reportShareRepositoryProvider.overrideWithValue(repo),
      clockProvider.overrideWithValue(() => now),
    ]);
    addTearDown(container.dispose);
  });

  /// 화면을 연다. 닫을 때까지 provider가 남는다.
  Future<VisitSummaryState> open() {
    container.listen(_provider, (_, _) {});
    return container.read(_provider.future);
  }

  test('기기의 오늘까지 요약을 받고 못 보낸 기록 수를 알린다', () async {
    when(() => repo.unsentCount('p1')).thenReturn(2);
    final state = await open();
    expect(state.summary.end, _today);
    expect(state.unsent, 2);
  });

  test('화면에 보인 요약과 같은 날까지의 링크를 만든다', () async {
    when(() => repo.shareVetSummary(petId: 'p1', until: _today))
        .thenAnswer((_) async => 'https://example.com/view/1');
    await open();

    now = _today.add(const Duration(days: 1)); // 자정이 지나도 보던 요약을 보낸다
    expect(
      await container.read(_provider.notifier).createLink(),
      'https://example.com/view/1',
    );
  });

  test('링크를 못 만들면 알리고 요약은 그대로 둔다', () async {
    when(() => repo.shareVetSummary(petId: 'p1', until: any(named: 'until')))
        .thenThrow(Exception('offline'));
    await open();
    await expectLater(
      container.read(_provider.notifier).createLink(),
      throwsException,
    );
    expect(container.read(_provider).valueOrNull, isNotNull);
  });

  test('요약을 못 받으면 오류이고 다시 시도할 수 있다', () async {
    when(() => repo.fetchVetSummary(petId: 'p1', until: any(named: 'until')))
        .thenThrow(Exception('offline'));
    await expectLater(open(), throwsException);

    when(() => repo.fetchVetSummary(petId: 'p1', until: any(named: 'until')))
        .thenAnswer((_) async => summaryUntil(_today));
    container.invalidate(_provider);
    expect((await container.read(_provider.future)).summary.birdName, '콩이');
  });

  test('같은 날 앱으로 돌아와도 다시 받지 않는다', () async {
    await open();
    container.read(todayProvider.notifier).refresh();
    await pumpEventQueue();
    verify(() => repo.fetchVetSummary(petId: 'p1', until: _today)).called(1);
  });

  test('앱 언어를 바꾸면 그 언어로 다시 받는다', () async {
    await open();
    await container
        .read(localeNotifierProvider.notifier)
        .setLocale(const Locale('en'));
    await container.read(_provider.future);
    verify(() => repo.fetchVetSummary(petId: 'p1', until: _today)).called(2);
    await container.read(localeNotifierProvider.notifier).setLocale(null);
  });
}
