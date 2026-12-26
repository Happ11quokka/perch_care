// F09 회귀 가드: 작은 화면(en 320×568, 1.0x)과 접근성 큰 글자(ko 390×844, 2.0x)에서
// 주요 화면이 RenderFlex overflow 없이 레이아웃되는지 확인한다.
//
// 2026-09-09 감사에서 실제로 overflow가 재현된 7개 라우트를 실제 AppRouter 라우트 트리
// (쉘 포함)로 띄운다. 외부 데이터/네이티브 서비스만 mock으로 대체한다.
// ignore_for_file: invalid_use_of_visible_for_testing_member

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
// ignore: depend_on_referenced_packages
import 'package:go_router/go_router.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:perch_care/src/data/terms_content.dart';
import 'package:perch_care/src/router/routes/shelter_routes.dart';
import 'package:perch_care/src/models/first_use.dart';
import 'package:perch_care/src/router/app_router.dart';
import 'package:perch_care/src/router/route_helpers.dart';
import 'package:perch_care/src/router/route_paths.dart';
import 'package:perch_care/src/router/routes/auth_routes.dart';
import 'package:perch_care/src/router/routes/first_use_routes.dart';
import 'package:perch_care/src/screens/signup/signup_code_screen.dart';

import '../../support/fake_consultations.dart';
import '../../support/screen_checks.dart';
import 'layout_harness.dart';

typedef _Scenario = ({String label, String language, Size size, double scale});

final _scenarios = <_Scenario>[
  for (final language in ['ko', 'en', 'zh'])
    for (final size in const [Size(390, 844), Size(320, 568)])
      for (final scale in [1.0, 2.0])
        (
          label: '$language ${size.width.toInt()}x${size.height.toInt()} @${scale}x',
          language: language,
          size: size,
          scale: scale,
        ),
  // 안드로이드에 흔한 폭과, 위아래로 쌓기 전의 가장 큰 글자.
  for (final language in ['ko', 'en', 'zh'])
    for (final (width, height, scale) in const [
      (360.0, 800.0, 1.0),
      (360.0, 800.0, 1.25),
      (390.0, 844.0, 1.25),
      (320.0, 568.0, 1.25),
    ])
      (
        label: '$language ${width.toInt()}x${height.toInt()} @${scale}x',
        language: language,
        size: Size(width, height),
        scale: scale,
      ),
];

typedef _Route = ({String path, Object? extra});

final _routes = <String, _Route>{
  'angbaksa': (path: RoutePaths.angbaksa, extra: null),
  'angbaksa-limit': (path: RoutePaths.angbaksa, extra: null),
  'angbaksa-chat': (path: '${RoutePaths.angbaksa}/chat?bird=layout-pet', extra: null),
  'angbaksa-chat-limit': (
    path: '${RoutePaths.angbaksa}/chat?bird=layout-pet',
    extra: (question: 'www', suggested: false, photo: null, day: null),
  ),
  'angbaksa-chat-old': (path: '${RoutePaths.angbaksa}/chat?conversation=layout-old', extra: null),
  'angbaksa-past-chats': (path: '${RoutePaths.angbaksa}/chats', extra: null),
  'records': (path: RoutePaths.records, extra: null),
  'hospital-search': (path: '${RoutePaths.angbaksa}/hospitals', extra: null),
  'hospital-emergency': (
    path: '${RoutePaths.angbaksa}/hospitals?emergency=true',
    extra: null,
  ),
  'hospital-detail': (
    path: '${RoutePaths.angbaksa}/hospitals/h1',
    extra: null,
  ),
  'hospital-detail-abroad': (
    path: '${RoutePaths.angbaksa}/hospitals/hongkong',
    extra: null,
  ),
  'vet-summary': (path: RoutePaths.vetSummary, extra: null),
  'vet-summary-two-birds': (path: RoutePaths.vetSummary, extra: null),
  'profile': (path: RoutePaths.profile, extra: null),
  'settings': (path: '${RoutePaths.profile}/settings', extra: null),
  'linked-accounts': (
    path: '${RoutePaths.profile}/settings/accounts',
    extra: null,
  ),
  'delete-account': (
    path: '${RoutePaths.profile}/settings/delete-account',
    extra: null,
  ),
  'profile-edit': (path: '${RoutePaths.profile}/edit', extra: null),
  'faq': (path: '${RoutePaths.profile}/faq', extra: null),
  'notification-settings': (
    path: '${RoutePaths.profile}/settings/notifications',
    extra: null,
  ),
  'friend-sharing': (
    path: '${RoutePaths.profile}/settings/friends',
    extra: null,
  ),
  'bird-register': (path: '${RoutePaths.profile}/bird/new', extra: null),
  'bird-profile': (path: '${RoutePaths.profile}/bird/layout-pet', extra: null),
  'bird-photos': (
    path: '${RoutePaths.profile}/bird/layout-pet/photos?open=check-1',
    extra: null,
  ),
  'bird-edit': (
    path: '${RoutePaths.profile}/bird/layout-pet/edit',
    extra: null,
  ),
  'intro': (path: RoutePaths.onboarding, extra: null),
  'login': (path: RoutePaths.login, extra: null),
  'email-login': (path: RoutePaths.emailLogin, extra: null),
  'email-password': (path: RoutePaths.emailPassword, extra: 'bird@example.com'),
  'signup': (path: RoutePaths.signup, extra: 'bird@example.com'),
  'signup-code': (
    path: signupCodePath,
    extra: const SignupDraft(
      email: 'bird@example.com',
      password: 'password1',
      consent: TermsConsent(marketing: false),
    ),
  ),
  'password-reset': (
    path: RoutePaths.forgotPasswordReset,
    extra: 'bird@example.com',
  ),
  for (final step in ['terms', 'nickname', 'bird'])
    'first-use-$step': (path: firstUsePath, extra: null),
  'terms': (path: RoutePaths.termsDetailPublic, extra: TermsType.termsOfService),
  'terms-marketing': (
    path: RoutePaths.termsDetailPublic,
    extra: TermsType.marketing,
  ),
  'terms-profile': (
    path: '${RoutePaths.profile}/terms/detail',
    extra: TermsType.privacyPolicy,
  ),
  'photo-check': (
    path: '${RoutePaths.records}/photo-check?petId=layout-pet',
    extra: null,
  ),
  'food-register': (path: '${RoutePaths.records}/food/new', extra: null),
  'food-manual': (path: '${RoutePaths.records}/food/new/manual', extra: null),
  'notification': (path: RoutePaths.notification, extra: null),
  'friend-find': (path: '${RoutePaths.profile}/friends/find', extra: null),
  'friend-detail': (path: '${RoutePaths.profile}/friends/juno', extra: null),
  'friend-hides-today': (path: '${RoutePaths.profile}/friends/mina', extra: null),
  'friend-unknown': (path: '${RoutePaths.profile}/friends/gone', extra: null),
  'shelter-intro': (path: '${RoutePaths.profile}/shelter', extra: null),
  'shelter-connect': (path: '${RoutePaths.profile}/shelter/connect', extra: null),
  'shelter-device': (path: shelterDevicePath('shelter'), extra: null),
  'shelter-readings': (path: shelterReadingsPath('shelter'), extra: null),
  'first-use-shelter': (path: firstUseShelterPath, extra: layoutPet),
};

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUpAll(setUpLayoutTests);

  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  for (final scenario in _scenarios) {
    group(scenario.label, () {
      for (final entry in _routes.entries) {
        testWidgets('${entry.key} lays out without overflow', (tester) async {
          if (!realFontLoaded) {
            markTestSkipped('실측 폭 검증에 필요한 시스템 폰트를 찾지 못했습니다 (macOS 전용).');
            return;
          }
          tester.view.devicePixelRatio = 1;
          tester.view.physicalSize = scenario.size;
          addTearDown(tester.view.resetPhysicalSize);
          addTearDown(tester.view.resetDevicePixelRatio);

          final router = GoRouter(
            navigatorKey: rootNavigatorKey,
            routes: AppRouter.router.configuration.routes,
            initialLocation: entry.value.path,
            initialExtra: entry.value.extra,
          );
          addTearDown(router.dispose);

          // 한 프레임에 여러 overflow가 나도 전부 모아서 보고한다.
          final layoutErrors = <String>[];
          final previous = FlutterError.onError;
          FlutterError.onError = (details) {
            if (details.exceptionAsString().contains('overflowed')) {
              // "The relevant error-causing widget was:" 다음 줄들 중
              // "Row:file:///...:line:col" 형태의 생성 위치를 찾는다.
              final lines = details.toString().split('\n');
              final index = lines.indexWhere(
                (line) => line.contains('error-causing widget'),
              );
              final widget = index < 0
                  ? ''
                  : lines
                      .skip(index + 1)
                      .take(3)
                      .firstWhere(
                        (line) => line.contains(':file:///'),
                        orElse: () => index + 1 < lines.length
                            ? lines[index + 1]
                            : '',
                      )
                      .trim();
              layoutErrors.add(
                '${details.exceptionAsString()} | ${details.context ?? ''} | $widget',
              );
            } else {
              previous?.call(details);
            }
          };
          try {
            final world = LayoutWorld(
              firstUseStep: FirstUseStep.values
                  .asNameMap()[entry.key.replaceFirst('first-use-', '')],
              questionsLeft: entry.key == 'angbaksa-limit' ? 0 : 27,
            )..consultations.answer = (_, _) async =>
                limitWithGuidanceJson(List.filled(7, 'www ' * 20));
            if (entry.key == 'vet-summary-two-birds') {
              world.pets.add(layoutPet.copyWith(id: 'layout-pet-2'));
            }
            await tester.pumpWidget(layoutApp(
              router,
              language: scenario.language,
              scale: scenario.scale,
              container: layoutContainer(world),
            ));
            await layoutFrames(tester);
            layoutErrors.addAll(textProblems(isUserText: isLayoutUserText));
            layoutErrors.addAll(tapTargetProblems());
            await tester.pumpWidget(const SizedBox.shrink());
            await tester.pump(const Duration(seconds: 1));
          } finally {
            FlutterError.onError = previous;
          }

          expect(layoutErrors, isEmpty, reason: layoutErrors.join('\n'));
          expect(tester.takeException(), isNull);
        });
      }
    });
  }
}
