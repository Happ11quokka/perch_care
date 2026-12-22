// 요약을 다시 받지 못해도 보여 주던 것이 남는다. 진료실은 연결이 약하다.
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:mocktail/mocktail.dart';

import 'package:perch_care/l10n/app_localizations.dart';
import 'package:perch_care/src/models/visit_summary.dart';
import 'package:perch_care/src/providers/repository_providers.dart';
import 'package:perch_care/src/repositories/report_share_repository.dart';
import 'package:perch_care/src/router/routes/hospital_routes.dart';
import 'package:perch_care/src/screens/visit_summary/visit_summary_screen.dart';
import 'package:perch_care/src/view_models/pet/active_pet_view_model.dart';
import 'package:perch_care/src/view_models/visit_summary/visit_summary_view_model.dart';

import '../support/record_screen_harness.dart';

class _Reports extends Mock implements ReportShareRepository {}

void main() {
  testWidgets('다시 받지 못하면 보던 요약과 공유 버튼을 남긴다', (tester) async {
    final l10n = lookupAppLocalizations(const Locale('ko'));
    registerFallbackValue(DateTime(2026));
    final reports = _Reports();
    when(() => reports.unsentCount(any())).thenReturn(0);
    void answer(Future<VisitSummary> Function() summary) => when(
          () => reports.fetchVetSummary(
            petId: any(named: 'petId'),
            until: any(named: 'until'),
          ),
        ).thenAnswer((_) => summary());
    answer(
      () async => VisitSummary(
        birdName: '콩이',
        start: DateTime(2026, 11, 10),
        end: DateTime(2026, 12, 9),
      ),
    );

    final container = ProviderContainer(overrides: [
      reportShareRepositoryProvider.overrideWithValue(reports),
      activePetViewModelProvider.overrideWith(ControllableActivePet.new),
    ]);
    addTearDown(container.dispose);
    final router = GoRouter(
      routes: [
        GoRoute(
          path: '/',
          builder: (_, _) => const VisitSummaryScreen(petId: 'p1'),
        ),
        GoRoute(
          path: '/hospitals',
          name: hospitalSearchRouteName,
          builder: (_, state) => Text('${state.uri}'),
        ),
      ],
    );
    addTearDown(router.dispose);
    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: container,
        child: MaterialApp.router(
          locale: const Locale('ko'),
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          routerConfig: router,
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text(l10n.report_vetShareButton), findsOneWidget);

    answer(() async => throw Exception('offline'));
    container.invalidate(visitSummaryViewModelProvider('p1'));
    await tester.pumpAndSettle();
    expect(find.text('콩이'), findsWidgets);
    expect(find.text(l10n.report_vetShareButton), findsOneWidget);
    expect(find.text(l10n.visitSummary_loadFailed), findsNothing);

    // 여기서 응급 필터 없이 병원을 찾는다.
    await tester.scrollUntilVisible(find.text(l10n.hospital_find), 200);
    await tester.tap(find.text(l10n.hospital_find));
    await tester.pumpAndSettle();
    expect(find.text('/hospitals'), findsOneWidget);
  });
}
