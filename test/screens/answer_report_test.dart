// AI가 만든 글의 신고: 답마다 있고, 앱을 나가지 않고 보내며, 실패해도 적은 글이 남는다.
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:perch_care/l10n/app_localizations.dart';
import 'package:perch_care/src/models/answer_report.dart';
import 'package:perch_care/src/models/app_feature.dart';
import 'package:perch_care/src/models/consultation.dart';
import 'package:perch_care/src/models/health_check_record.dart';
import 'package:perch_care/src/providers/repository_providers.dart';
import 'package:perch_care/src/repositories/answer_report_repository.dart';
import 'package:perch_care/src/screens/angbaksa/answer_bubble.dart';
import 'package:perch_care/src/view_models/feature_switch/feature_switch_view_model.dart';
import 'package:perch_care/src/widgets/photo_check_result_body.dart';

typedef _Sent = ({
  String? answer,
  String? photo,
  AnswerReportKind kind,
  String? detail,
});

class _Reports implements AnswerReportRepository {
  final sent = <_Sent>[];
  Exception? failure;

  @override
  Future<void> report(
    ReportedAnswer target, {
    required AnswerReportKind kind,
    String? detail,
  }) async {
    if (failure case final failure?) throw failure;
    sent.add(
      (
        answer: target.answerId,
        photo: target.photoCheckId,
        kind: kind,
        detail: detail,
      ),
    );
  }
}

void main() {
  final l10n = lookupAppLocalizations(const Locale('ko'));
  late _Reports reports;

  setUp(() => reports = _Reports());

  Future<void> show(
    WidgetTester tester,
    Widget child, {
    Locale locale = const Locale('ko'),
    double textScale = 1,
  }) async {
    tester.view
      ..devicePixelRatio = 1
      ..physicalSize = const Size(320, 800);
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          answerReportRepositoryProvider.overrideWithValue(reports),
          featureEnabledProvider(AppFeature.assertiveMedicalText)
              .overrideWithValue(false),
        ],
        child: MaterialApp(
          locale: locale,
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          builder: (context, child) => MediaQuery(
            data: MediaQuery.of(context)
                .copyWith(textScaler: TextScaler.linear(textScale)),
            child: child!,
          ),
          home: Scaffold(body: SingleChildScrollView(child: child)),
        ),
      ),
    );
    await tester.pumpAndSettle();
  }

  const answer = AnswerBubble(
    message: ConsultationMessage(id: 'answer-1', text: '첫 문단\n\n둘째 문단'),
  );

  testWidgets('앵박사의 답을 까닭을 골라 신고한다', (tester) async {
    await show(tester, answer);
    await tester.tap(find.text(l10n.answerReport_button));
    await tester.pumpAndSettle();
    expect(find.text(l10n.answerReport_noteAnswer), findsOneWidget);

    // 까닭을 고르기 전에는 보낼 수 없다.
    await tester.tap(find.text(l10n.answerReport_send));
    await tester.pumpAndSettle();
    expect(reports.sent, isEmpty);

    await tester.tap(find.text(l10n.answerReport_harmful));
    await tester.pump();
    await tester.tap(find.text(l10n.answerReport_send));
    await tester.pump(const Duration(milliseconds: 500));
    expect(find.text(l10n.answerReport_sent), findsOneWidget);
    expect(reports.sent, [
      (
        answer: 'answer-1',
        photo: null,
        kind: AnswerReportKind.harmful,
        detail: null,
      ),
    ]);
    await tester.pumpAndSettle(const Duration(seconds: 1));
    expect(find.text(l10n.answerReport_title), findsNothing);
  });

  testWidgets('기타는 내용을 적어야 하고, 보내지 못하면 적은 글을 남긴다', (tester) async {
    await show(tester, answer);
    await tester.tap(find.text(l10n.answerReport_button));
    await tester.pumpAndSettle();
    await tester.tap(find.text(l10n.answerReport_other));
    await tester.pump();
    await tester.tap(find.text(l10n.answerReport_send));
    await tester.pump();
    expect(find.text(l10n.answerReport_detailRequired), findsOneWidget);

    reports.failure = Exception('offline');
    await tester.enterText(find.byType(TextField), ' 이상한 말이에요 ');
    await tester.tap(find.text(l10n.answerReport_send));
    await tester.pumpAndSettle(const Duration(seconds: 1));
    expect(find.text(' 이상한 말이에요 '), findsOneWidget);

    reports.failure = null;
    await tester.tap(find.text(l10n.answerReport_send));
    await tester.pumpAndSettle(const Duration(seconds: 1));
    expect(find.text(l10n.answerReport_title), findsNothing);
    expect(reports.sent.single.detail, '이상한 말이에요');
  });

  testWidgets('하루 한도를 넘으면 내일 다시 하라고 알린다', (tester) async {
    reports.failure = AnswerReportLimitReached();
    await show(tester, answer);
    await tester.tap(find.text(l10n.answerReport_button));
    await tester.pumpAndSettle();
    await tester.tap(find.text(l10n.answerReport_wrong));
    await tester.pump();
    await tester.tap(find.text(l10n.answerReport_send));
    await tester.pump(const Duration(milliseconds: 500));
    expect(find.text(l10n.answerReport_limit), findsOneWidget);
    await tester.pumpAndSettle(const Duration(seconds: 1));
  });

  testWidgets('사진 확인 결과도 신고한다', (tester) async {
    await show(
      tester,
      PhotoCheckResultBody(
        record: HealthCheckRecord(
          id: 'check-1',
          mode: 'droppings',
          status: 'normal',
          result: const {'target': 'droppings'},
          checkedAt: DateTime(2026, 12, 27),
        ),
      ),
    );
    await tester.tap(find.text(l10n.answerReport_button));
    await tester.pumpAndSettle();
    expect(find.text(l10n.answerReport_notePhoto), findsOneWidget);
    await tester.tap(find.text(l10n.answerReport_wrong));
    await tester.pump();
    await tester.tap(find.text(l10n.answerReport_send));
    await tester.pumpAndSettle(const Duration(seconds: 1));
    expect(reports.sent.single.photo, 'check-1');
    expect(reports.sent.single.answer, isNull);
  });

  for (final locale in AppLocalizations.supportedLocales) {
    testWidgets('좁은 화면의 큰 글자에서도 넘치지 않는다 ($locale)', (tester) async {
      final words = lookupAppLocalizations(locale);
      await show(tester, answer, locale: locale, textScale: 2);
      await tester.tap(find.text(words.answerReport_button));
      await tester.pumpAndSettle();
      expect(find.text(words.answerReport_title), findsOneWidget);
      expect(tester.takeException(), isNull);
    });
  }
}
