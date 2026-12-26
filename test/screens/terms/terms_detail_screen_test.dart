// 약관 화면: 글은 한 글자도 빠지지 않고, 조 제목만 본문과 다르게 보인다.
// ignore_for_file: invalid_use_of_visible_for_testing_member
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:perch_care/l10n/app_localizations.dart';
import 'package:perch_care/src/data/terms_content.dart';
import 'package:perch_care/src/router/app_router.dart';
import 'package:perch_care/src/router/route_helpers.dart';
import 'package:perch_care/src/router/route_paths.dart';

import '../layout/layout_harness.dart';

/// 글마다 첫 제목, 마지막 제목, 제목의 수.
const _headings = {
  ('ko', TermsType.termsOfService): ('제1조 (목적)', '부칙', 11),
  ('ko', TermsType.privacyPolicy): (
    '퍼치케어 개인정보처리방침',
    '10. 개인정보처리방침 변경',
    11,
  ),
  ('ko', TermsType.marketing): ('마케팅 정보 수신 동의', '5. 동의 거부권 및 불이익', 6),
  ('en', TermsType.termsOfService): ('Article 1 (Purpose)', 'Addendum', 11),
  ('en', TermsType.privacyPolicy): (
    'Perch Care Privacy Policy',
    '10. Changes to Privacy Policy',
    11,
  ),
  ('en', TermsType.marketing): (
    'Consent to Receive Marketing Communications',
    '5. Right to Refuse',
    6,
  ),
  ('zh', TermsType.termsOfService): ('第一条（目的）', '附则', 11),
  ('zh', TermsType.privacyPolicy): ('Perch Care 隐私政策', '10. 隐私政策变更', 11),
  ('zh', TermsType.marketing): ('营销信息接收同意', '5. 拒绝权利', 6),
};

void main() {
  setUpAll(setUpLayoutTests);

  setUp(() => SharedPreferences.setMockInitialValues({}));

  Future<GoRouter> open(
    WidgetTester tester,
    String path, {
    Object? extra,
    String language = 'ko',
  }) async {
    tester.view
      ..devicePixelRatio = 1
      ..physicalSize = const Size(390, 844);
    addTearDown(tester.view.reset);
    final router = GoRouter(
      navigatorKey: rootNavigatorKey,
      routes: AppRouter.router.configuration.routes,
      initialLocation: path,
      initialExtra: extra,
    );
    addTearDown(router.dispose);
    await tester.pumpWidget(layoutApp(
      router,
      language: language,
      scale: 1,
      container: layoutContainer(LayoutWorld()),
    ));
    await layoutFrames(tester);
    return router;
  }

  Future<void> finish(WidgetTester tester) async {
    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pump(const Duration(seconds: 1));
  }

  final article = find.byType(SingleChildScrollView);

  List<Text> shown(WidgetTester tester) => tester
      .widgetList<Text>(
        find.descendant(of: article, matching: find.byType(Text)),
      )
      .toList();

  /// 화면 읽기가 제목으로 읽는 글.
  List<String> headings(WidgetTester tester) => [
        for (final text in shown(tester))
          if (tester
              .getSemantics(find.byWidget(text))
              .flagsCollection
              .isHeader)
            text.data!,
      ];

  List<String> lines(String text) => [
        for (final line in text.split('\n'))
          if (line.isNotEmpty) line,
      ];

  for (final MapEntry(key: (language, type), value: (first, last, count))
      in _headings.entries) {
    testWidgets('$language ${type.name}: 글은 그대로이고 조 제목만 크고 진하다',
        (tester) async {
      await open(
        tester,
        RoutePaths.termsDetailPublic,
        extra: type,
        language: language,
      );

      final texts = shown(tester);
      expect(
        [for (final text in texts) ...lines(text.data!)],
        lines(TermsContent.getContent(type, locale: language)),
      );

      final titles = headings(tester);
      expect(titles, hasLength(count));
      expect((titles.first, titles.last), (first, last));

      final bodies = texts.where((text) => !titles.contains(text.data));
      for (final title in texts.where((text) => titles.contains(text.data))) {
        for (final body in bodies) {
          expect(title.style!.fontSize, greaterThan(body.style!.fontSize!));
          expect(
            title.style!.fontWeight!.value,
            greaterThan(body.style!.fontWeight!.value),
          );
        }
      }
      await finish(tester);
    });
  }

  testWidgets('설정에서 열어도 같은 약관이고, 뒤로 가면 설정으로 돌아온다', (tester) async {
    final l10n = lookupAppLocalizations(const Locale('ko'));
    await open(
      tester,
      RoutePaths.termsDetailPublic,
      extra: TermsType.termsOfService,
    );
    final atSignup = headings(tester);
    expect(atSignup, isNotEmpty);
    await finish(tester);

    await open(tester, '${RoutePaths.profile}/settings');
    final row = find.text(l10n.terms_termsOfService);
    await tester.scrollUntilVisible(
      row,
      200,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.tap(row);
    await layoutFrames(tester);
    expect(headings(tester), atSignup);

    await tester.tap(find.byTooltip(l10n.a11y_goBack));
    await layoutFrames(tester);
    expect(find.text(atSignup.first), findsNothing);
    expect(row, findsOneWidget);
    await finish(tester);
  });
}
