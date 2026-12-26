import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:mocktail/mocktail.dart';

import 'package:perch_care/l10n/app_localizations.dart';
import 'package:perch_care/src/models/ai_quota.dart';
import 'package:perch_care/src/models/health_check_record.dart';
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
import 'package:perch_care/src/screens/health_check/photo_check_screen.dart';
import 'package:perch_care/src/screens/hospital/hospital_map_canvas.dart';
import 'package:perch_care/src/services/maps/map_links.dart';
import 'package:perch_care/src/theme/app_theme.dart';
import 'package:perch_care/src/view_models/health_check/photo_check_view_model.dart';
import 'package:perch_care/src/view_models/hospital/hospital_search_view_model.dart';
import 'package:perch_care/src/view_models/pet/active_pet_view_model.dart';
import 'package:perch_care/src/view_models/pet/pet_list_view_model.dart';

import '../support/fake_hospital_map.dart';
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

class _UrgentPhoto extends PhotoCheckViewModel {
  @override
  PhotoCheckState build(String arg) => PhotoCheckDone(
        Uint8List(0),
        HealthCheckRecord(
          id: 'check',
          mode: 'droppings',
          result: const {
            'target': 'droppings',
            'wording': 'observed',
            'advice': 'call_now',
            'findings': [
              {'code': 'feces_red', 'observation': '변에 붉은 부분이 보여요'},
            ],
            'recommendations': ['지금 바로 병원에 전화해 주세요.'],
          },
          status: 'warning',
          checkedAt: DateTime(2026, 12, 23),
        ),
      );
}

class _PhotoResult extends PhotoCheckViewModel {
  @override
  PhotoCheckState build(String arg) => PhotoCheckDone(
        Uint8List(0),
        HealthCheckRecord(
          id: 'check',
          mode: 'droppings',
          result: const {'target': 'droppings', 'wording': 'observed'},
          status: 'normal',
          checkedAt: DateTime(2026, 12, 23),
        ),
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

Hospital _night(GeoPoint? location) => Hospital(
      id: 'night',
      name: '밤 병원',
      region: HospitalRegion.seoul,
      location: location,
      phone: '02-000-0001',
      confirmed: true,
      verifiedUntil: DateTime(2100),
      nightBirdCare: true,
      nightBirdCareVerifiedOn: DateTime(2026, 12, 1),
      nightBirdCareValidUntil: DateTime(2100),
    );

Hospital _abroad(
  String name,
  HospitalRegion region, {
  bool confirmed = true,
}) =>
    Hospital(
      id: name,
      name: name,
      region: region,
      address: '前锋街1号',
      addressComplete: true,
      phone: '+86-18500000000',
      confirmed: confirmed,
      verifiedUntil: confirmed ? DateTime(2100) : null,
    );

void main() {
  late _MockHospitals hospitals;
  late _MockLocation location;
  late _MockApps apps;
  late FakeMaps maps;

  setUpAll(() {
    registerFallbackValue(MapApp.kakao);
    registerFallbackValue(_nameOnly);
  });

  setUp(() {
    hospitals = _MockHospitals();
    location = _MockLocation();
    apps = _MockApps();
    maps = FakeMaps();
    when(() => hospitals.fetchAll()).thenAnswer(
      (_) async => const HospitalDirectory(hospitals: [_withPhone, _nameOnly]),
    );
    when(() => hospitals.lastKnown()).thenAnswer((_) async => null);
    when(() => hospitals.prepareForOffline()).thenAnswer((_) async {});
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
    PhotoCheckViewModel Function() photo = _PhotoResult.new,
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
        mapRepositoryProvider.overrideWithValue(maps),
        hospitalMapCanvasProvider.overrideWithValue(FakeHospitalMap.new),
        aiQuotaRepositoryProvider.overrideWithValue(_NoQuestionsLeft()),
        activePetViewModelProvider.overrideWith(ControllableActivePet.new),
        petListViewModelProvider.overrideWith(_NoPets.new),
        photoCheckViewModelProvider.overrideWith(photo),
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
            GoRoute(
              path: '/photo',
              builder: (_, _) => const PhotoCheckScreen(petId: 'pet'),
            ),
          ],
        ),
      ),
    ));
    await tester.pumpAndSettle();
    return lookupAppLocalizations(Locale(language));
  }

  group('중국어권', () {
    void withAbroad(List<Hospital> abroad) =>
        when(() => hospitals.fetchAll()).thenAnswer(
          (_) async => HospitalDirectory(
            hospitals: [_withPhone, _nameOnly, ...abroad],
          ),
        );

    testWidgets('중국어권 병원이 없으면 한국 목록만 보인다', (tester) async {
      final l10n = await open(tester, '/hospitals');
      expect(find.text(l10n.hospital_areaChinese), findsNothing);
    });

    testWidgets('약도에서 도시를 골라 전화하고, 지도 앱을 고르고, 주소를 복사한다', (tester) async {
      String? copied;
      tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
        SystemChannels.platform,
        (call) async {
          if (call.method == 'Clipboard.setData') {
            copied = (call.arguments as Map)['text'] as String;
          }
          return null;
        },
      );
      withAbroad([
        _abroad('成都医院', HospitalRegion.chengdu, confirmed: false),
        _abroad('北京医院', HospitalRegion.beijing, confirmed: false),
        _abroad('香港醫院', HospitalRegion.hongkong),
      ]);
      final l10n = await open(tester, '/hospitals', language: 'zh');
      expect(find.text('成都医院'), findsNothing);

      await tester.tap(find.text(l10n.hospital_areaChinese).last);
      await tester.pumpAndSettle();
      expect(find.text(_withPhone.name), findsNothing);
      expect(find.text('香港醫院'), findsOneWidget);
      // 한국에서만 되는 것은 보이지 않는다.
      expect(find.text(l10n.hospital_nearMe), findsNothing);
      expect(find.text(l10n.hospital_viewMap), findsNothing);
      expect(find.text(l10n.hospital_locationTitle), findsNothing);

      await tester.tap(find.bySemanticsLabel('成都 1'));
      await tester.pumpAndSettle();
      expect(find.text('成都医院'), findsOneWidget);
      expect(find.text('香港醫院'), findsNothing);

      await tester.tap(find.text(l10n.hospital_call));
      await tester.pumpAndSettle();
      verify(() => apps.dial('+86-18500000000')).called(1);

      await tester.tap(find.text(l10n.hospital_openMap));
      await tester.pumpAndSettle();
      expect(find.text(l10n.hospital_mapSearchCity), findsOneWidget);
      expect(find.text(l10n.hospital_mapKakao), findsNothing);
      await tester.tap(find.text(l10n.hospital_mapAmapWeb));
      await tester.pumpAndSettle();
      verify(() => apps.openDirections(MapApp.amap, any())).called(1);

      await tester.tap(find.text(l10n.hospital_openMap));
      await tester.pumpAndSettle();
      await tester.tap(find.text(l10n.hospital_copyAddress).last);
      await tester.pumpAndSettle();
      expect(copied, '成都医院\n前锋街1号');
      expect(find.text(l10n.hospital_copiedLocal), findsOneWidget);

      await tester.tap(find.text(l10n.hospital_cityAll));
      await tester.pumpAndSettle();
      expect(find.text('北京医院'), findsOneWidget);
      await tester.pumpAndSettle(const Duration(seconds: 5));
    });

    testWidgets('상세에는 한국 시간, 한국어 주소 안내, 한국 자료의 출처가 없다', (tester) async {
      withAbroad([_abroad('成都医院', HospitalRegion.chengdu)]);
      final l10n = await open(tester, '/hospitals/成都医院', language: 'zh');
      expect(find.text('成都医院'), findsOneWidget);
      expect(find.text(l10n.hospital_todayHoursLocal), findsOneWidget);
      expect(find.text(l10n.hospital_todayHours), findsNothing);
      expect(find.text(l10n.hospital_showDriver), findsNothing);
      expect(find.text(l10n.hospital_sources), findsNothing);
    });

    testWidgets('도시가 적으면 약도 대신 칩으로 고른다', (tester) async {
      withAbroad([
        _abroad('成都医院', HospitalRegion.chengdu),
        _abroad('北京医院', HospitalRegion.beijing),
      ]);
      final l10n = await open(tester, '/hospitals');
      await tester.tap(find.text(l10n.hospital_areaChinese).last);
      await tester.pumpAndSettle();
      expect(find.text(l10n.hospital_cityNote), findsNothing);
      await tester.tap(find.text('청두 1'));
      await tester.pumpAndSettle();
      expect(find.text('北京医院'), findsNothing);
      expect(find.text('成都医院'), findsOneWidget);
    });
  });

  testWidgets('질문을 다 쓰면 앵박사 첫 화면에서 병원을 찾고, 닫으면 돌아온다', (tester) async {
    final l10n = await open(tester, '/');
    await tester.tap(find.text(l10n.angbaksa_findHospital));
    await tester.pumpAndSettle();
    expect(find.text(_withPhone.name), findsOneWidget);

    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    expect(find.text(l10n.angbaksa_findHospital), findsOneWidget);
  });

  testWidgets('질문을 다 써도 위급해요에서 전화까지 이어지고, 밤에는 먼저 전화하라고 알린다',
      (tester) async {
    final l10n = await open(tester, '/');
    await tester.tap(find.text(l10n.emergency_button));
    await tester.pumpAndSettle();
    expect(find.text(l10n.emergency_callBefore), findsOneWidget);
    for (final sign in l10n.emergency_signs.split('\n')) {
      expect(find.text(sign), findsOneWidget);
    }
    expect(find.text(l10n.emergency_notListed), findsOneWidget);
    await tester.tap(find.text(l10n.angbaksa_findHospital).last);
    await tester.pumpAndSettle();

    expect(find.text(l10n.hospital_emergencyNoneBody), findsOneWidget);
    // 전화해 볼 병원을 야간 진료 병원으로 세지 않는다.
    expect(find.text(l10n.hospital_emergencyCount(1)), findsNothing);
    expect(find.text(l10n.hospital_mapCount(1)), findsOneWidget);
    expect(find.text(l10n.hospital_visitSummary), findsOneWidget);
    expect(find.text(l10n.hospital_callFirstTitle(1)), findsOneWidget);
    expect(find.text(_withPhone.name), findsOneWidget);
    expect(find.text(_nameOnly.name), findsNothing); // 전화할 수 없다
    verifyNever(() => location.current());

    await tester.tap(find.text(l10n.hospital_call));
    await tester.pumpAndSettle();
    verify(() => apps.dial(_withPhone.phone!)).called(1);

    // 고른 지역에 전화할 곳이 없으면 다른 지역을 보여 준다.
    final region = find.text(l10n.hospital_regionChip(l10n.hospital_regionAll));
    await tester.ensureVisible(region);
    await tester.pumpAndSettle();
    await tester.tap(region);
    await tester.pumpAndSettle();
    await tester.tap(find.text(l10n.hospital_regionCount('부산', '0')));
    await tester.pumpAndSettle();
    expect(find.text(l10n.hospital_callFirstElsewhere), findsOneWidget);
    expect(find.text(_withPhone.name), findsOneWidget);

    await tester.tap(find.text(l10n.hospital_showAll));
    await tester.pumpAndSettle();
    expect(find.text(_nameOnly.name), findsOneWidget);
    expect(find.text(l10n.hospital_emergencyNoneBody), findsNothing);
  });

  testWidgets('사진 결과에서도 위급해요로 병원을 찾고, 닫으면 결과로 돌아온다', (tester) async {
    final l10n = await open(tester, '/photo');
    await tester.tap(find.text(l10n.emergency_button));
    await tester.pumpAndSettle();
    await tester.tap(find.text(l10n.angbaksa_findHospital));
    await tester.pumpAndSettle();
    expect(find.text(l10n.hospital_emergencyNoneBody), findsOneWidget);

    await tester.tap(find.byTooltip(l10n.a11y_goBack));
    await tester.pumpAndSettle();
    expect(find.text(l10n.photo_resultTitle), findsOneWidget);
  });

  testWidgets('바로 전화할 점이 보인 사진은 할 일을 먼저 보이고 병원으로 잇는다', (tester) async {
    final l10n = await open(tester, '/photo', photo: _UrgentPhoto.new);
    expect(
      tester.getTopLeft(find.text(l10n.photo_callNowTitle)).dy,
      lessThan(tester.getTopLeft(find.text(l10n.photo_seen)).dy),
    );
    await tester.tap(find.text(l10n.angbaksa_findHospital));
    await tester.pumpAndSettle();
    expect(find.text(l10n.hospital_emergencyNoneBody), findsOneWidget);
  });

  testWidgets('오늘 방문은 확인된 곳과 전화해 볼 곳을 나눠 보인다',
      (tester) async {
    final l10n = await open(tester, '/hospitals');
    await tester.tap(find.text(l10n.hospital_todayVisit));
    await tester.pumpAndSettle();
    expect(find.text(l10n.hospital_todayVisitAsk), findsOneWidget);
    expect(find.text(l10n.hospital_todayVisitCount(1)), findsNothing);
    expect(find.text(l10n.hospital_askByPhoneTitle(1)), findsOneWidget);
    expect(find.text(_withPhone.name), findsOneWidget);
    expect(find.text(_nameOnly.name), findsNothing);

    when(() => hospitals.fetchAll()).thenAnswer(
      (_) async => HospitalDirectory(hospitals: [
        _withPhone,
        Hospital(
          id: 'consult',
          name: '상담 병원',
          phone: '02-000-0002',
          confirmed: true,
          verifiedUntil: DateTime(2100),
          visitPolicy: HospitalVisitPolicy.reservation,
          phoneConsult: true,
        ),
      ]),
    );
    await tester.pumpWidget(const SizedBox());
    await open(tester, '/hospitals');
    await tester.tap(find.text(l10n.hospital_phoneConsult));
    await tester.pumpAndSettle();
    expect(find.text(l10n.hospital_phoneConsultCount(1)), findsOneWidget);
    expect(find.text(l10n.hospital_consultYes), findsOneWidget);
    expect(find.text(l10n.hospital_visitReservation), findsOneWidget);
    expect(find.text(l10n.hospital_askByPhoneTitle(1)), findsOneWidget);
    expect(
      tester.getTopLeft(find.text('상담 병원')).dy,
      lessThan(tester.getTopLeft(find.text(_withPhone.name)).dy),
    );

    await tester.tap(find.text(l10n.hospital_phoneConsult)); // 다시 누르면 꺼진다
    await tester.pumpAndSettle();
    expect(find.text(l10n.hospital_askByPhoneTitle(1)), findsNothing);
  });

  testWidgets('급할 때는 병원이 문을 연 것만으로 진료 중이라고 하지 않는다', (tester) async {
    when(() => hospitals.fetchAll()).thenAnswer(
      (_) async => const HospitalDirectory(hospitals: [
        Hospital(
          id: 'open',
          name: '24시 병원',
          phone: '02-000-0000',
          open24h: true,
          status: HospitalStatus(state: HospitalOpenState.open),
        ),
      ]),
    );
    final l10n = await open(tester, '/hospitals?emergency=true');
    expect(find.text(l10n.hospital_open), findsNothing);
    expect(find.text(l10n.hospital_hospitalOpenOnly), findsOneWidget);
    expect(find.text(l10n.hospital_nightAsk), findsOneWidget);
  });

  testWidgets('확인한 지 오래된 병원은 목록과 상세에서 확인됐다고 하지 않고 그날을 알린다',
      (tester) async {
    when(() => hospitals.fetchAll()).thenAnswer(
      (_) async => HospitalDirectory(hospitals: [
        Hospital(
          id: 'old',
          name: '오래전 확인 병원',
          phone: '02-000-0000',
          phoneConfirmed: true,
          confirmed: true,
          verifiedOn: DateTime(2020, 1, 2),
          verifiedUntil: DateTime(2020, 6, 30),
          nightBirdCare: true,
          nightBirdCareVerifiedOn: DateTime(2020, 1, 2),
          nightBirdCareValidUntil: DateTime(2020, 6, 30),
          status: const HospitalStatus(
            state: HospitalOpenState.open,
            birdHours: true,
            today: HospitalDayHours(open: '09:00', close: '18:00'),
          ),
        ),
        _nameOnly,
      ]),
    );
    final l10n = await open(tester, '/hospitals');
    final outdated = l10n.hospital_outdated('2020년 1월 2일');
    expect(find.text(outdated), findsOneWidget);
    expect(find.text(l10n.hospital_open), findsNothing);

    await tester.tap(find.text('오래전 확인 병원'));
    await tester.pumpAndSettle();
    expect(find.text(outdated), findsOneWidget);
    expect(find.text(l10n.hospital_confirmedOn('2020년 1월 2일')), findsNothing);
    expect(find.text(l10n.hospital_open), findsNothing);
    expect(find.text(l10n.hospital_hoursBird), findsNothing);
    expect(find.text(l10n.hospital_hoursOutdated), findsOneWidget);
  });

  testWidgets('상세는 확인한 날을 한 번만 적고, 야간 진료를 다른 날 확인했으면 그날도 적는다',
      (tester) async {
    Hospital confirmed(String id, {required int nightDay}) => Hospital(
          id: id,
          name: id,
          region: HospitalRegion.seoul,
          phone: '02-000-0000',
          confirmed: true,
          verifiedOn: DateTime(2026, 12, 1),
          verifiedUntil: DateTime(2100),
          nightBirdCare: true,
          nightBirdCareVerifiedOn: DateTime(2026, 12, nightDay),
          nightBirdCareValidUntil: DateTime(2100),
          status: const HospitalStatus(
            state: HospitalOpenState.closed,
            birdHours: true,
            today: HospitalDayHours(open: '09:00', close: '18:00'),
          ),
        );
    when(() => hospitals.fetchAll()).thenAnswer(
      (_) async => HospitalDirectory(hospitals: [
        confirmed('같은 날', nightDay: 1),
        confirmed('다른 날', nightDay: 3),
      ]),
    );
    final l10n = await open(tester, '/hospitals/같은 날');
    expect(find.text('서울 · ${l10n.hospital_nightConfirmed}'), findsOneWidget);
    expect(find.textContaining('2026년 12월 1일'), findsOneWidget);

    await tester.pumpWidget(const SizedBox());
    await open(tester, '/hospitals/다른 날');
    expect(find.textContaining('2026년 12월 1일'), findsOneWidget);
    expect(find.textContaining('2026년 12월 3일'), findsOneWidget);
  });

  testWidgets('모르는 것은 적지 않고, 상세에서 전화로 물어보라고 알린다', (tester) async {
    final l10n = await open(tester, '/hospitals');
    expect(find.text(l10n.hospital_call), findsOneWidget); // 두 병원 중 하나만
    expect(find.text(l10n.hospital_directions), findsNWidgets(2));
    expect(find.text(_withPhone.address!), findsOneWidget);
    expect(
      find.textContaining(RegExp('미확인|확인 안 됨|확인 예정|확인 필요|모름|몰라')),
      findsNothing,
    );
    // 이름의 24시를 밤에도 새를 본다는 뜻으로 보여 주지 않는다.
    expect(find.text(l10n.hospital_nightAsk), findsOneWidget);

    await tester.tap(find.text(l10n.hospital_call));
    await tester.pumpAndSettle();
    verify(() => apps.dial('02-000-0000')).called(1);
    expect(find.text(l10n.hospital_title), findsOneWidget); // 상세로 가지 않는다

    for (final hospital in [_withPhone, _nameOnly]) {
      await tester.tap(find.text(hospital.name));
      await tester.pumpAndSettle();
      expect(find.text(l10n.hospital_callAhead), findsOneWidget);
      expect(
        find.textContaining(RegExp('미확인|확인 안 됨|확인 예정|확인 필요|모름|몰라')),
        findsNothing,
      );
      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();
    }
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

  group('지도', () {
    Future<void> showMap(WidgetTester tester, AppLocalizations l10n) =>
        // 선택된 모양의 폭을 재는 글자가 뒤에 하나 더 있다.
        tester.tap(find.text(l10n.hospital_viewMap).last);

    FakeHospitalMap map(WidgetTester tester) =>
        tester.widget(find.byType(FakeHospitalMap));

    testWidgets('지도를 눌러야 시작하고, 핀을 누르면 요약에서 전화하고 상세를 연다', (tester) async {
      final l10n = await open(tester, '/hospitals');
      expect(maps.starts, 0);
      await showMap(tester, l10n);
      await tester.pumpAndSettle();
      expect(maps.starts, 1);
      expect(find.text(l10n.hospital_mapFromNaver), findsOneWidget);
      expect(find.text(l10n.hospital_mapUnlocated(1)), findsOneWidget);
      expect(find.text(_withPhone.name), findsNothing);

      await tester.tap(find.text('핀 phone'));
      await tester.pumpAndSettle();
      expect(map(tester).selectedId, 'phone');
      expect(find.text(_withPhone.name), findsOneWidget);
      expect(find.text(l10n.hospital_mapFromNaver), findsOneWidget);
      await tester.tap(find.text(l10n.hospital_call));
      await tester.pumpAndSettle();
      verify(() => apps.dial(_withPhone.phone!)).called(1);

      await tester.tap(find.text('빈 곳'));
      await tester.pumpAndSettle();
      expect(find.text(_withPhone.name), findsNothing);

      await tester.tap(find.text('핀 phone'));
      await tester.pumpAndSettle();
      await tester.tap(find.text(_withPhone.name));
      await tester.pumpAndSettle();
      expect(find.text(l10n.hospital_detailTitle), findsOneWidget);
    });

    testWidgets('목록과 같은 조건을 쓰고, 좌표 없는 병원은 목록으로 잇는다', (tester) async {
      final l10n = await open(tester, '/hospitals');
      await showMap(tester, l10n);
      await tester.pumpAndSettle();
      final everywhere = map(tester).areaKey;

      final region = find.text(l10n.hospital_regionChip('전국'));
      await tester.ensureVisible(region);
      await tester.pumpAndSettle();
      await tester.tap(region);
      await tester.pumpAndSettle();
      await tester.tap(find.text(l10n.hospital_regionCount('부산', '1')));
      await tester.pumpAndSettle();
      expect(map(tester).pins, isEmpty);
      expect(map(tester).areaKey, isNot(everywhere));
      expect(map(tester).area.contains(HospitalRegion.busan.center), isTrue);

      await tester.tap(find.text(l10n.hospital_mapShowList));
      await tester.pumpAndSettle();
      expect(find.byType(FakeHospitalMap), findsNothing);
      expect(find.text(_nameOnly.name), findsOneWidget);
    });

    testWidgets('내 주변을 누르면 나를 보여 주고, 거부하면 까닭과 고른 지역을 보여 준다',
        (tester) async {
      final l10n = await open(tester, '/hospitals');
      await showMap(tester, l10n);
      await tester.pumpAndSettle();
      expect(map(tester).here, isNull);

      Future<void> nearMe() async {
        await tester.tap(find.text(l10n.hospital_nearMe));
        await tester.pumpAndSettle();
        await tester.tap(find.text(l10n.hospital_locationUse));
        await tester.pumpAndSettle();
      }

      when(() => location.current())
          .thenThrow(const LocationException(LocationProblem.denied));
      await nearMe();
      expect(find.text(l10n.hospital_locationDenied), findsOneWidget);
      expect(map(tester).here, isNull);
      expect(map(tester).area.contains(_withPhone.location!), isTrue);

      const here = GeoPoint(37.5665, 126.978);
      when(() => location.current())
          .thenAnswer((_) async => const DevicePosition(here));
      await nearMe();
      expect(map(tester).here, here);
      expect(map(tester).area.contains(here), isTrue);
    });

    testWidgets('지도를 쓸 수 없으면 알리고 목록을 그대로 쓴다', (tester) async {
      maps.available = false;
      final l10n = await open(tester, '/hospitals');
      await showMap(tester, l10n);
      await tester.pumpAndSettle();
      expect(find.text(l10n.hospital_mapUnavailable), findsOneWidget);
      expect(find.byType(FakeHospitalMap), findsNothing);
      expect(find.text(_withPhone.name), findsOneWidget);

      // 보는 중에 사용량을 넘겨도 같다.
      maps.available = true;
      await showMap(tester, l10n);
      await tester.pumpAndSettle();
      expect(find.byType(FakeHospitalMap), findsOneWidget);
      expect(find.text(l10n.hospital_mapUnavailable), findsNothing);
      maps.refuse();
      await tester.pumpAndSettle();
      expect(find.text(l10n.hospital_mapUnavailable), findsOneWidget);
      expect(find.text(_withPhone.name), findsOneWidget);
    });

    testWidgets('응급이면 먼저 전화하라고 알리고 전화해 볼 병원을 찍는다', (tester) async {
      final l10n = await open(tester, '/hospitals?emergency=true');
      expect(maps.starts, 0); // 급할 때는 목록부터 연다
      await showMap(tester, l10n);
      await tester.pumpAndSettle();
      expect(find.text(l10n.hospital_emergencyNoneBody), findsOneWidget);
      expect(map(tester).pins.single.kind, HospitalPinKind.callFirst);
      expect(find.text(l10n.hospital_mapPinCall), findsOneWidget);
      expect(find.text(l10n.emergency_callBefore), findsNothing);
      map(tester).onSelected('phone');
      await tester.pumpAndSettle();
      expect(find.text(l10n.emergency_callBefore), findsOneWidget);
    });

    testWidgets('확인된 야간 병원이 있으면 핀을 골라도 먼저 전화하라고 알린다', (tester) async {
      when(() => hospitals.fetchAll()).thenAnswer(
        (_) async => HospitalDirectory(hospitals: [_night(_withPhone.location)]),
      );
      final l10n = await open(tester, '/hospitals?emergency=true');
      await showMap(tester, l10n);
      await tester.pumpAndSettle();
      expect(find.text(l10n.emergency_callBefore), findsOneWidget);
      map(tester).onSelected('night');
      await tester.pumpAndSettle();
      expect(find.text('밤 병원'), findsOneWidget);
      expect(find.text(l10n.emergency_callBefore), findsOneWidget);
    });

    testWidgets('확인된 야간 병원의 위치를 모르면 주변에 없다고 하지 않고 목록으로 안내한다', (tester) async {
      when(() => location.isAllowed()).thenAnswer((_) async => true);
      when(() => hospitals.fetchAll()).thenAnswer(
        (_) async => HospitalDirectory(hospitals: [_night(null)]),
      );
      final l10n = await open(tester, '/hospitals?emergency=true');
      await showMap(tester, l10n);
      await tester.pumpAndSettle();
      expect(map(tester).pins, isEmpty);
      expect(find.text(l10n.hospital_nearbyEmptyTitle), findsNothing);
      expect(find.text(l10n.hospital_mapUnlocated(1)), findsOneWidget);
    });

    testWidgets('화면 읽기는 지도 속 대신 목록으로 안내한다', (tester) async {
      final semantics = tester.ensureSemantics();
      final l10n = await open(tester, '/hospitals');
      await showMap(tester, l10n);
      await tester.pumpAndSettle();
      expect(find.bySemanticsLabel(l10n.hospital_mapReader), findsOneWidget);
      expect(find.bySemanticsLabel('핀 phone'), findsNothing);
      semantics.dispose();
    });
  });
}
