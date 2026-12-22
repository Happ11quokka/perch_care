import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:mocktail/mocktail.dart';

import 'package:perch_care/l10n/app_localizations.dart';
import 'package:perch_care/src/models/ai_quota.dart';
import 'package:perch_care/src/models/hospital.dart';
import 'package:perch_care/src/models/pet.dart';
import 'package:perch_care/src/providers/repository_providers.dart';
import 'package:perch_care/src/repositories/ai_quota_repository.dart';
import 'package:perch_care/src/repositories/external_app_repository.dart';
import 'package:perch_care/src/repositories/hospital_repository.dart';
import 'package:perch_care/src/repositories/location_repository.dart';
import 'package:perch_care/src/router/route_helpers.dart';
import 'package:perch_care/src/router/routes/hospital_routes.dart';
import 'package:perch_care/src/screens/angbaksa/angbaksa_home_screen.dart';
import 'package:perch_care/src/services/maps/map_links.dart';
import 'package:perch_care/src/theme/app_theme.dart';
import 'package:perch_care/src/view_models/pet/active_pet_view_model.dart';
import 'package:perch_care/src/view_models/pet/pet_list_view_model.dart';

import '../support/record_screen_harness.dart';

class _MockHospitals extends Mock implements HospitalRepository {}

class _MockLocation extends Mock implements LocationRepository {}

class _MockApps extends Mock implements ExternalAppRepository {}

class _NoQuestionsLeft implements AiQuotaRepository {
  @override
  Future<AiQuota> fetch() async => AiQuota(
        questions: const MonthlyLimit(limit: 30, remaining: 0),
        photos: const MonthlyLimit(limit: 10, remaining: 10),
        resetsAt: DateTime(2100),
      );
}

class _NoPets extends PetListViewModel {
  @override
  Future<List<Pet>> build() async => [];
}

const _withPhone = Hospital(
  id: 'phone',
  name: '24시 새 병원',
  region: HospitalRegion.seoul,
  address: '서울 강남구 논현로 12',
  addressComplete: true,
  location: GeoPoint(37.51, 127.03),
  phone: '02-000-0000',
  open24h: true,
);
const _nameOnly = Hospital(
  id: 'name',
  name: '이름만 아는 병원',
  region: HospitalRegion.busan,
);

void main() {
  late _MockHospitals hospitals;
  late _MockLocation location;
  late _MockApps apps;

  setUpAll(() {
    registerFallbackValue(MapApp.kakao);
    registerFallbackValue(_nameOnly);
  });

  setUp(() {
    hospitals = _MockHospitals();
    location = _MockLocation();
    apps = _MockApps();
    when(() => hospitals.fetchAll()).thenAnswer(
      (_) async => const HospitalDirectory(hospitals: [_withPhone, _nameOnly]),
    );
    when(() => location.isAllowed()).thenAnswer((_) async => false);
    when(() => location.current()).thenAnswer(
      (_) async => const DevicePosition(GeoPoint(37.5665, 126.978)),
    );
    when(() => apps.installedMapApps())
        .thenAnswer((_) async => {MapApp.kakao});
    when(() => apps.openDirections(any(), any())).thenAnswer((_) async => true);
    when(() => apps.dial(any())).thenAnswer((_) async => true);
  });

  Future<AppLocalizations> open(
    WidgetTester tester,
    String path, {
    String language = 'ko',
  }) async {
    tester.view
      ..devicePixelRatio = 1
      ..physicalSize = const Size(390, 1400);
    addTearDown(tester.view.reset);
    await tester.pumpWidget(ProviderScope(
      overrides: [
        hospitalRepositoryProvider.overrideWithValue(hospitals),
        locationRepositoryProvider.overrideWithValue(location),
        externalAppRepositoryProvider.overrideWithValue(apps),
        aiQuotaRepositoryProvider.overrideWithValue(_NoQuestionsLeft()),
        activePetViewModelProvider.overrideWith(ControllableActivePet.new),
        petListViewModelProvider.overrideWith(_NoPets.new),
      ],
      child: MaterialApp.router(
        theme: AppTheme.light,
        locale: Locale(language),
        supportedLocales: AppLocalizations.supportedLocales,
        localizationsDelegates: const [
          AppLocalizations.delegate,
          GlobalMaterialLocalizations.delegate,
          GlobalWidgetsLocalizations.delegate,
          GlobalCupertinoLocalizations.delegate,
        ],
        routerConfig: GoRouter(
          navigatorKey: rootNavigatorKey,
          initialLocation: path,
          routes: [
            GoRoute(
              path: '/',
              builder: (_, _) => const AngbaksaHomeScreen(),
              routes: hospitalRoutes,
            ),
          ],
        ),
      ),
    ));
    await tester.pumpAndSettle();
    return lookupAppLocalizations(Locale(language));
  }

  testWidgets('질문을 다 쓰면 앵박사 첫 화면에서 병원을 찾고, 닫으면 돌아온다', (tester) async {
    final l10n = await open(tester, '/');
    await tester.tap(find.text(l10n.angbaksa_findHospital));
    await tester.pumpAndSettle();
    expect(find.text(_withPhone.name), findsOneWidget);

    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    expect(find.text(l10n.angbaksa_findHospital), findsOneWidget);
  });

  testWidgets('전화번호를 모르면 전화 버튼이 없고, 확인 전이라고 밝힌다', (tester) async {
    final l10n = await open(tester, '/hospitals');
    expect(find.text(l10n.hospital_call), findsOneWidget); // 두 병원 중 하나만
    expect(find.text(l10n.hospital_directions), findsNWidgets(2));
    expect(find.text(l10n.hospital_pending), findsNWidgets(2));
    expect(find.text(l10n.hospital_hoursUnknown), findsNWidgets(2));
    expect(find.text(l10n.hospital_phoneUnconfirmed), findsOneWidget);
    // 이름의 24시를 밤에도 새를 본다는 뜻으로 보여 주지 않는다.
    expect(find.text(l10n.hospital_nightUnknown), findsOneWidget);

    await tester.tap(find.text(l10n.hospital_call));
    await tester.pumpAndSettle();
    verify(() => apps.dial('02-000-0000')).called(1);
    expect(find.text(l10n.hospital_title), findsOneWidget); // 상세로 가지 않는다
  });

  testWidgets('내 주변은 까닭을 알린 뒤에만 위치를 묻는다', (tester) async {
    final l10n = await open(tester, '/hospitals');
    await tester.tap(find.text(l10n.hospital_nearMe));
    await tester.pumpAndSettle();
    await tester.tap(find.text(l10n.common_cancel));
    await tester.pumpAndSettle();
    verifyNever(() => location.current());

    await tester.tap(find.text(l10n.hospital_nearMe));
    await tester.pumpAndSettle();
    await tester.tap(find.text(l10n.hospital_locationUse).last);
    await tester.pumpAndSettle();
    verify(() => location.current()).called(1);
    expect(find.text(_withPhone.name), findsOneWidget);
    expect(find.text(_nameOnly.name), findsNothing);
    expect(find.text(l10n.hospital_unlocated(1)), findsOneWidget);

    await tester.tap(find.text(l10n.hospital_regionCount('부산', '1')));
    await tester.pumpAndSettle();
    expect(find.text(_nameOnly.name), findsOneWidget);
    expect(find.text(l10n.hospital_distanceUnknown), findsOneWidget);
  });

  testWidgets('설치되지 않은 지도는 웹으로 연다고 알리고, 좌표가 없으면 검색이라고 알린다',
      (tester) async {
    final l10n = await open(tester, '/hospitals/name');
    expect(find.text(l10n.hospital_callAction), findsNothing);
    await tester.tap(find.text(l10n.hospital_directions));
    await tester.pumpAndSettle();
    expect(find.text(l10n.hospital_mapKakao), findsOneWidget);
    expect(find.text(l10n.hospital_mapSearchNote), findsOneWidget);
    await tester.tap(find.text(l10n.hospital_mapNaverWeb));
    await tester.pumpAndSettle();
    verify(() => apps.openDirections(MapApp.naver, _nameOnly)).called(1);
  });

  testWidgets('신고를 보내지 못하면 적은 글을 남긴다', (tester) async {
    final l10n = await open(tester, '/hospitals/phone');
    Future<void> report({required String detail}) => hospitals.report(
          hospitalId: 'phone',
          kind: HospitalReportKind.other,
          detail: detail,
        );
    when(() => report(detail: '이사했어요')).thenThrow(Exception('offline'));

    await tester.tap(find.text(l10n.hospital_report));
    await tester.pumpAndSettle();
    await tester.tap(find.text(l10n.hospital_reportOther));
    await tester.pump();
    await tester.tap(find.text(l10n.hospital_reportSend));
    await tester.pump();
    expect(find.text(l10n.hospital_reportDetailRequired), findsOneWidget);

    await tester.enterText(find.byType(TextField), '이사했어요');
    await tester.tap(find.text(l10n.hospital_reportSend));
    await tester.pumpAndSettle(const Duration(seconds: 1));
    expect(find.text('이사했어요'), findsOneWidget);

    when(() => report(detail: '이사했어요')).thenAnswer((_) async {});
    await tester.tap(find.text(l10n.hospital_reportSend));
    await tester.pumpAndSettle(const Duration(seconds: 1));
    expect(find.text('이사했어요'), findsNothing);
  });

  testWidgets('한국어를 못 읽는 사용자에게 기사에게 보여 줄 한국어 주소를 준다', (tester) async {
    final l10n = await open(tester, '/hospitals/phone', language: 'zh');
    await tester.tap(find.text(l10n.hospital_showDriver));
    await tester.pumpAndSettle();
    expect(find.text(_withPhone.address!), findsNWidgets(2));
  });
}
