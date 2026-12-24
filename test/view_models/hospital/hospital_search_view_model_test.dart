import 'dart:async';

import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:perch_care/src/models/hospital.dart';
import 'package:perch_care/src/providers/repository_providers.dart';
import 'package:perch_care/src/providers/today_provider.dart';
import 'package:perch_care/src/repositories/hospital_repository.dart';
import 'package:perch_care/src/repositories/location_repository.dart';
import 'package:perch_care/src/services/api/api_client.dart';
import 'package:perch_care/src/view_models/hospital/hospital_search_view_model.dart';

class _MockHospitals extends Mock implements HospitalRepository {}

class _MockApi extends Mock implements ApiClient {}

class _MockLocation extends Mock implements LocationRepository {}

const _cityHall = DevicePosition(GeoPoint(37.5665, 126.9780));

/// 서버 응답의 병원 하나.
Map<String, dynamic> _json(
  String name, {
  String? region = 'seoul',
  (double, double)? at,
  Map<String, dynamic> status = const {'state': 'unknown'},
  String? phone,
  Map<String, dynamic> night = const {
    'night_bird_care': 'unknown',
    'verification_status': 'pending',
  },
  bool open24h = false,
}) =>
    {
      'id': name,
      'name': name,
      'region': region,
      'address': null,
      'address_complete': false,
      'latitude': at?.$1,
      'longitude': at?.$2,
      'phone': phone,
      'open_24h': open24h,
      ...night,
      'status': status,
    };

final _list = [
  _json('가 부산', region: 'busan', at: (35.18, 129.07)),
  _json('나 서울 좌표 없음'),
  _json('다 서울 먼 곳', at: (37.49, 127.12)),
  _json('라 서울 가까운 곳', at: (37.55, 126.95)),
  _json('마 대구 좌표 없음', region: 'daegu'),
  _json('바 지역 모름', region: null),
];

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late _MockHospitals hospitals;
  late _MockLocation location;
  late ProviderContainer container;
  late DateTime now;

  HospitalDirectory directory(List<Map<String, dynamic>> list) =>
      HospitalDirectory.fromJson(
        {'hospitals': list, 'attributions': const []},
        receivedAt: now,
      );

  setUpAll(() {
    registerFallbackValue(HospitalReportKind.phone);
    registerFallbackValue(LocationProblem.off);
  });

  setUp(() {
    now = DateTime.utc(2027, 1, 4, 1); // 한국 월요일 오전 10시
    hospitals = _MockHospitals();
    location = _MockLocation();
    when(() => hospitals.fetchAll()).thenAnswer((_) async => directory(_list));
    when(() => hospitals.lastKnown()).thenAnswer((_) async => null);
    when(() => location.isAllowed()).thenAnswer((_) async => false);
    when(() => location.current()).thenAnswer((_) async => _cityHall);
    container = ProviderContainer(overrides: [
      hospitalRepositoryProvider.overrideWithValue(hospitals),
      locationRepositoryProvider.overrideWithValue(location),
      clockProvider.overrideWithValue(() => now),
    ]);
    addTearDown(container.dispose);
  });

  HospitalSearchState state() =>
      container.read(hospitalSearchViewModelProvider).requireValue;
  HospitalSearchViewModel viewModel() =>
      container.read(hospitalSearchViewModelProvider.notifier);
  List<String> names() => [for (final r in state().results) r.hospital.name];

  /// 화면을 열고, 저절로 위치를 찾는 일까지 끝나기를 기다린다.
  Future<void> open() async {
    container.listen(hospitalSearchViewModelProvider, (_, _) {});
    await container.read(hospitalSearchViewModelProvider.future);
    await pumpEventQueue();
  }

  group('위치', () {
    test('화면을 열 때는 묻지 않고 전국 목록을 이름순으로 보여 준다', () async {
      await open();
      verifyNever(() => location.current());
      expect(names(), [for (final h in _list) h['name']]);
      expect(state().results.map((r) => r.meters), everyElement(isNull));
    });

    test('전에 허용했으면 바로 가까운 순으로 보여 준다', () async {
      when(() => location.isAllowed()).thenAnswer((_) async => true);
      await open();
      expect(state().nearby, isTrue);
      expect(names().first, '라 서울 가까운 곳');
    });

    test('내 주변은 가까운 순이고, 좌표를 모르면 가까운 지역만 뒤에 붙인다', () async {
      await open();
      await viewModel().showNearby();
      // 부산은 50km 밖이다.
      expect(names(), ['라 서울 가까운 곳', '다 서울 먼 곳', '나 서울 좌표 없음']);
      expect(state().results.last.meters, isNull);
      expect(state().results.first.meters, closeTo(3080, 50));
      expect(state().hiddenUnlocatedCount, 2);
      expect(state().regions.first.region, HospitalRegion.seoul);
    });

    test('주변에 병원이 없으면 먼 병원으로 채우지 않는다', () async {
      when(() => location.current()).thenAnswer(
        (_) async => const DevicePosition(GeoPoint(35.87, 128.60)), // 대구
      );
      await open();
      await viewModel().showNearby();
      expect(state().nearby, isTrue);
      // 대구 병원은 좌표를 모르니 거리 없이 보여 준다.
      expect(names(), ['마 대구 좌표 없음']);
      expect(state().results.single.meters, isNull);
    });

    for (final problem in LocationProblem.values) {
      test('위치를 못 얻으면(${problem.name}) 까닭을 알리고 지역으로 찾는다', () async {
        when(() => location.current()).thenThrow(LocationException(problem));
        await open();
        await viewModel().showNearby();
        expect(state().locationProblem, problem);
        expect(state().locating, isFalse);
        expect(state().nearby, isFalse);
        expect(names(), hasLength(_list.length));

        viewModel().selectRegion(HospitalRegion.seoul);
        expect(state().locationProblem, isNull);
        expect(names(), ['나 서울 좌표 없음', '다 서울 먼 곳', '라 서울 가까운 곳']);
      });
    }

    test('지역을 골랐다가 다시 내 주변을 누르면 찾던 위치로 보여 준다', () async {
      final slow = Completer<DevicePosition>();
      when(() => location.current()).thenAnswer((_) => slow.future);
      await open();
      final searching = viewModel().showNearby();
      viewModel().selectRegion(HospitalRegion.busan);
      await viewModel().showNearby();
      slow.complete(_cityHall);
      await searching;
      expect((state().nearby, state().locating), (true, false));
      verify(() => location.current()).called(1);
    });

    test('늦게 온 위치가 그사이 고른 지역을 바꾸지 않는다', () async {
      final slow = Completer<DevicePosition>();
      when(() => location.current()).thenAnswer((_) => slow.future);
      await open();
      final searching = viewModel().showNearby();
      expect(state().locating, isTrue);
      viewModel().selectRegion(HospitalRegion.seoul);
      slow.complete(_cityHall);
      await searching;
      expect((state().nearby, state().region), (false, HospitalRegion.seoul));
      // 거리를 알게 된 병원이 가까운 순으로 앞에 오고, 모르는 곳은 뒤에 남는다.
      expect(names(), ['라 서울 가까운 곳', '다 서울 먼 곳', '나 서울 좌표 없음']);
      expect(state().results.last.meters, isNull);
    });

    test('휴대폰 설정에서 위치를 켜고 돌아오면 다시 누르지 않아도 찾는다', () async {
      when(() => location.current())
          .thenThrow(const LocationException(LocationProblem.off));
      await open();
      await viewModel().showNearby();

      when(() => location.isAllowed()).thenAnswer((_) async => true);
      when(() => location.current()).thenAnswer((_) async => _cityHall);
      final binding = TestWidgetsFlutterBinding.instance;
      for (final s in [
        AppLifecycleState.inactive,
        AppLifecycleState.hidden,
        AppLifecycleState.paused,
        AppLifecycleState.hidden,
        AppLifecycleState.inactive,
        AppLifecycleState.resumed,
      ]) {
        binding.handleAppLifecycleStateChanged(s);
      }
      await pumpEventQueue();
      expect(state().nearby, isTrue);
      expect(state().locationProblem, isNull);
    });
  });

  group('진료 상태', () {
    final open9to13 = {
      'state': 'open',
      'basis': 'hospital',
      'today': {
        'closed': false,
        'open': '09:00',
        'close': '18:00',
        'breaks': [
          {'start': '13:00', 'end': '14:00'},
        ],
      },
      'today_holiday': null,
      'next_change_at': '2027-01-04T13:00:00+09:00',
      'next_open_at': null,
    };

    HospitalOpenState shown() =>
        state().results.single.hospital.status.at(now).state;

    testWidgets('상태가 바뀔 때 다시 받고, 받지 못하면 진료 중이라고 하지 않는다', (tester) async {
      when(() => hospitals.fetchAll())
          .thenAnswer((_) async => directory([_json('가', status: open9to13)]));
      container.listen(hospitalSearchViewModelProvider, (_, _) {});
      await tester.pump();
      expect(shown(), HospitalOpenState.open);

      when(() => hospitals.fetchAll()).thenThrow(Exception('offline'));
      now = DateTime.utc(2027, 1, 4, 4, 0, 5); // 한국 오후 1시 5초
      await tester.pump(const Duration(hours: 3, seconds: 5));
      expect(shown(), HospitalOpenState.unknown);

      when(() => hospitals.fetchAll()).thenAnswer((_) async => directory([
            _json('가', status: {
              ...open9to13,
              'state': 'break',
              'next_change_at': '2027-01-04T14:00:00+09:00',
              'next_open_at': '2027-01-04T14:00:00+09:00',
            }),
          ]));
      await tester.pump(const Duration(minutes: 1));
      expect(shown(), HospitalOpenState.onBreak);
      container.dispose();
    });

    test('오늘 시간은 한국 자정이 지나면 쓰지 않는다', () async {
      final status = HospitalStatus.fromJson(
        {...open9to13, 'state': 'closed', 'next_change_at': '2027-01-06T09:00:00+09:00'},
        receivedAt: DateTime.utc(2027, 1, 4, 10),
      );
      final midnight = DateTime.utc(2027, 1, 4, 15);
      expect(
        status.at(midnight.subtract(const Duration(seconds: 1))).state,
        HospitalOpenState.closed,
      );
      expect(status.at(midnight).state, HospitalOpenState.unknown);
    });
  });

  group('응급', () {
    Map<String, dynamic> confirmed(String until) => {
          'night_bird_care': 'yes',
          'night_bird_care_verified_on': '2026-07-08',
          'night_bird_care_valid_until': until,
          'verification_status': 'confirmed',
          'verified_on': '2026-07-08',
          'verified_until': until,
        };
    List<String> callFirst() =>
        [for (final r in state().callFirst.results) r.hospital.name];

    Future<void> openWith(List<Map<String, dynamic>> list) async {
      when(() => hospitals.fetchAll()).thenAnswer((_) async => directory(list));
      await open();
      viewModel().showNeed(HospitalNeed.emergency);
    }

    test('확인된 곳이 없으면 비어 있고, 24시 병원도 전화해 볼 곳으로만 나온다', () async {
      await openWith([
        _json('24시 병원', phone: '02-1', open24h: true),
        _json('번호 모름', open24h: true),
        _json('부산', region: 'busan', phone: '051-1'),
      ]);
      expect(names(), isEmpty);
      expect(state().confirmedTotal, 0);
      expect(callFirst(), ['24시 병원', '부산']);
      expect(state().callFirst.elsewhere, isFalse);

      viewModel().showNeed(null);
      expect(names(), hasLength(3));
    });

    test('확인된 곳만 나오고, 확인되지 않은 곳으로 채우지 않는다', () async {
      await openWith([
        _json('확인', phone: '02-1', night: confirmed('2027-01-04')),
        _json('24시 병원', phone: '02-2', open24h: true),
        _json('부산', region: 'busan', phone: '051-1'),
      ]);
      expect(names(), ['확인']);
      expect(callFirst(), isNot(contains('확인')));

      viewModel().selectRegion(HospitalRegion.busan);
      expect(names(), isEmpty);
      expect(state().confirmedTotal, 1);
      expect(callFirst(), ['부산']);
    });

    testWidgets('화면을 켜 둔 채 자정이 지나 확인이 오래되면 받지 못해도 빠진다', (tester) async {
      when(() => hospitals.fetchAll()).thenAnswer((_) async => directory([
            _json('확인', phone: '02-1', night: confirmed('2027-01-04')),
          ]));
      container.listen(hospitalSearchViewModelProvider, (_, _) {});
      viewModel().showNeed(HospitalNeed.emergency); // 목록이 오기 전에도 켤 수 있다
      await tester.pump();
      expect(names(), ['확인']);

      when(() => hospitals.fetchAll()).thenThrow(Exception('offline'));
      now = DateTime.utc(2027, 1, 4, 15, 0, 5); // 한국 1월 5일 0시 5초
      await tester.pump(const Duration(hours: 14, seconds: 5));
      expect(names(), isEmpty);
      expect(state().confirmedTotal, 0);
      expect(callFirst(), ['확인']);
      expect(state().freshness, HospitalListFreshness.outdated);
      container.dispose();
    });

    test('지역에 전화할 곳이 없으면 가까운 다른 지역부터 보여 준다', () async {
      await openWith([
        _json('서울', at: (37.55, 126.95), phone: '02-1'),
        _json('울산 번호 모름', region: 'ulsan'),
        _json('부산 좌표 모름', region: 'busan', phone: '051-1'),
      ]);
      viewModel().selectRegion(HospitalRegion.ulsan);
      expect(state().callFirst.elsewhere, isTrue);
      expect(callFirst(), ['부산 좌표 모름', '서울']);
    });

    test('위치를 찾는 동안에도 전화할 곳을 보고 지역을 고를 수 있다', () async {
      when(() => location.isAllowed()).thenAnswer((_) async => true);
      when(() => location.current())
          .thenAnswer((_) => Completer<DevicePosition>().future);
      await openWith([
        _json('서울', phone: '02-1'),
        _json('부산', region: 'busan', phone: '051-1'),
      ]);
      expect(state().locating, isTrue);
      expect(callFirst(), ['서울', '부산']);
      viewModel().selectRegion(HospitalRegion.busan);
      expect(callFirst(), ['부산']);
    });

    test('밤에 안 본다고 들은 병원도 급할 때 전화해 볼 곳에는 남는다', () async {
      await openWith([
        _json('밤에 안 봄', phone: '02-1', night: {
          ...confirmed('2027-06-30'),
          'night_bird_care': 'no',
        }),
      ]);
      expect(callFirst(), ['밤에 안 봄']);
    });

    test('병원 확인이 오래되면 한국 자정부터 확인된 시간으로 보여 주지 않는다', () {
      final [old, pending] = directory([
        _json('가', night: {...confirmed('2027-01-04'), 'night_bird_care': 'no'},
            status: {
              'state': 'open',
              'basis': 'bird',
              'next_change_at': '2027-01-06T18:00:00+09:00',
            }),
        _json('나'),
      ]).hospitals;
      final midnight = DateTime.utc(2027, 1, 4, 15);
      final before = midnight.subtract(const Duration(seconds: 1));
      expect(old.confirmationOutdatedAt(before), isFalse);
      expect(old.birdStatusAt(before).state, HospitalOpenState.open);
      expect(old.confirmationOutdatedAt(midnight), isTrue);
      expect(old.birdStatusAt(midnight).state, HospitalOpenState.unknown);
      // 확인한 적이 없는 병원은 오래된 것이 아니라 '확인 예정'이다.
      expect(pending.confirmationOutdatedAt(midnight), isFalse);
    });

    test('밤에 새를 본다고 확인한 병원은 병원 전체 시간으로 진료 중이라고 하지 않는다', () {
      HospitalOpenState shown(String basis, String until) => directory([
            _json('가', night: confirmed(until), status: {
              'state': 'open',
              'basis': basis,
              'next_change_at': '2027-01-04T18:00:00+09:00',
            }),
          ]).hospitals.single.birdStatusAt(now).state;
      expect(shown('hospital', '2027-01-04'), HospitalOpenState.unknown);
      expect(shown('bird', '2027-01-04'), HospitalOpenState.open);
    });
  });

  group('인터넷이 없을 때', () {
    late _MockApi api;

    setUp(() {
      SharedPreferences.setMockInitialValues({});
      api = _MockApi();
      final repository = HospitalRepositoryImpl(api: api);
      container = ProviderContainer(overrides: [
        hospitalRepositoryProvider.overrideWithValue(repository),
        locationRepositoryProvider.overrideWithValue(location),
      ]);
      addTearDown(container.dispose);
    });

    test('미리 받아 둔 목록을 기다리지 않고 보여 주고, 전에 받은 것이라고 밝힌다', () async {
      when(() => api.get('/hospitals/', queryParams: {'overseas': 'true'})).thenAnswer(
        (_) async => {'hospitals': _list, 'attributions': const []},
      );
      final repository = container.read(hospitalRepositoryProvider);
      await repository.prepareForOffline();
      await repository.prepareForOffline(); // 하루 안에는 다시 받지 않는다
      verify(() => api.get('/hospitals/', queryParams: {'overseas': 'true'})).called(1);

      final slow = Completer<Object>();
      when(() => api.get('/hospitals/', queryParams: {'overseas': 'true'})).thenAnswer((_) => slow.future);
      await open();
      expect(names(), hasLength(_list.length));
      expect(state().freshness, HospitalListFreshness.refreshing);

      slow.completeError(Exception('offline'));
      await pumpEventQueue();
      expect(names(), hasLength(_list.length));
      expect(state().freshness, HospitalListFreshness.outdated);

      when(() => api.get('/hospitals/', queryParams: {'overseas': 'true'})).thenAnswer(
        (_) async => {'hospitals': [_list.first], 'attributions': const []},
      );
      expect(await viewModel().refresh(), isTrue);
      expect(names(), hasLength(1));
      expect(state().freshness, HospitalListFreshness.current);
    });

    test('받아 둔 목록이 없으면 불러오지 못했다고 알린다', () async {
      when(() => api.get('/hospitals/', queryParams: {'overseas': 'true'})).thenThrow(Exception('offline'));
      container.listen(hospitalSearchViewModelProvider, (_, _) {});
      await pumpEventQueue();
      expect(container.read(hospitalSearchViewModelProvider).hasError, isTrue);
    });
  });

  group('중국어권', () {
    const yes = {
      'night_bird_care': 'unknown',
      'verification_status': 'confirmed',
      'verified_on': '2026-12-20',
      'verified_until': '2027-06-18',
    };

    test('확인된 병원이 없으면 고를 수 없고, 확인되지 않은 병원은 오더라도 숨긴다', () async {
      when(() => hospitals.fetchAll()).thenAnswer((_) async => directory([
            ..._list,
            _json('청두 확인 예정', region: 'chengdu', phone: '+86-28-1'),
          ]));
      await open();
      expect(state().hasChinese, isFalse);
      viewModel().selectArea(HospitalArea.chinese);
      expect(state().area, HospitalArea.korea);
      expect(names(), hasLength(_list.length));
    });

    test('한국과 섞지 않고, 확인된 병원이 있는 도시만 센다', () async {
      when(() => hospitals.fetchAll()).thenAnswer((_) async => directory([
            ..._list,
            _json('청두', region: 'chengdu', phone: '+86-28-1', night: yes),
            _json('홍콩', region: 'hongkong', phone: '+852-1', night: yes),
            _json('베이징 확인 예정', region: 'beijing', phone: '+86-10-1'),
          ]));
      await open();
      await viewModel().showNearby();
      expect(names(), isNot(contains('청두')));
      expect(state().countIn(null), _list.length);

      viewModel().selectArea(HospitalArea.chinese);
      expect(state().nearby, isFalse);
      expect(names(), ['청두', '홍콩']);
      expect(
        {for (final r in state().regions) r.region: r.count},
        {HospitalRegion.chengdu: 1, HospitalRegion.hongkong: 1},
      );

      // 전화해 볼 병원도 한국에서 찾지 않는다.
      viewModel().selectRegion(HospitalRegion.chengdu);
      viewModel().showNeed(HospitalNeed.emergency);
      expect([for (final r in state().shown.results) r.hospital.name], ['청두']);
      expect(state().shown.confirmed, 0);

      viewModel().selectArea(HospitalArea.korea);
      expect((state().region, state().need), (null, HospitalNeed.emergency));
    });

    test('보던 병원이 모두 빠지면 한국 목록으로 돌아온다', () async {
      when(() => hospitals.fetchAll()).thenAnswer((_) async =>
          directory([..._list, _json('청두', region: 'chengdu', night: yes)]));
      await open();
      viewModel().selectArea(HospitalArea.chinese);
      when(() => hospitals.fetchAll())
          .thenAnswer((_) async => directory(_list));
      await viewModel().refresh();
      expect(state().area, HospitalArea.korea);
      expect(names(), hasLength(_list.length));
    });

    test('날짜는 그곳 시각으로 바뀐다', () {
      final chengdu = directory([
        _json('청두', region: 'chengdu', night: yes),
      ]).hospitals.single;
      // 중국의 자정은 한국보다 한 시간 늦다.
      expect(chengdu.status.validUntil, DateTime.utc(2027, 1, 4, 16));
      final lastHour = DateTime.utc(2027, 6, 18, 15, 30);
      expect(chengdu.confirmationOutdatedAt(lastHour), isFalse);
      expect(
        chengdu.confirmationOutdatedAt(DateTime.utc(2027, 6, 18, 16)),
        isTrue,
      );
    });
  });

  group('오늘 방문과 전화 상담', () {
    Map<String, dynamic> called(String policy, String consult,
            {String until = '2027-06-30'}) =>
        {
          'night_bird_care': 'unknown',
          'verification_status': 'confirmed',
          'verified_on': '2027-01-02',
          'verified_until': until,
          'visit_policy': policy,
          'phone_consult': consult,
        };
    // 한국 월요일 오전 10시
    const open9to18 = {
      'state': 'open',
      'today': {'open': '09:00', 'close': '18:00', 'breaks': <Object>[]},
    };
    const opensAt14 = {
      'state': 'closed',
      'today': {'open': '14:00', 'close': '18:00', 'breaks': <Object>[]},
      'next_open_at': '2027-01-04T14:00:00+09:00',
    };
    const overForToday = {
      'state': 'closed',
      'today': {'open': '06:00', 'close': '09:00', 'breaks': <Object>[]},
      'next_open_at': '2027-01-05T06:00:00+09:00',
    };
    const closedToday = {'state': 'closed', 'today': {'closed': true}};
    List<String> shown() =>
        [for (final r in state().shown.results) r.hospital.name];

    Future<void> openWith(
      List<Map<String, dynamic>> list,
      HospitalNeed need,
    ) async {
      when(() => hospitals.fetchAll()).thenAnswer((_) async => directory(list));
      await open();
      viewModel().showNeed(need);
    }

    test('오늘 가도 된다고 확인된 곳이 먼저이고, 모르는 곳은 전화해 볼 곳으로 뒤에 온다', () async {
      await openWith([
        _json('확인 예정', phone: '02-1', status: open9to18),
        _json('예약 없이', phone: '02-2', status: open9to18, night: called('walk_in', 'no')),
        _json('오후에 엶', phone: '02-3', status: opensAt14, night: called('same_day_call', 'no')),
        _json('시간 모름', phone: '02-4', night: called('walk_in', 'no')),
        _json('오래전 확인', phone: '02-5', status: open9to18,
            night: called('walk_in', 'yes', until: '2027-01-03')),
        _json('예약해야', phone: '02-6', status: open9to18, night: called('reservation', 'no')),
        _json('오늘 끝남', phone: '02-7', status: overForToday, night: called('walk_in', 'no')),
        _json('오늘 휴진', phone: '02-8', status: closedToday),
        _json('번호 모름'),
      ], HospitalNeed.todayVisit);
      expect(state().shown.confirmed, 2);
      expect(shown(), ['예약 없이', '오후에 엶', '확인 예정', '시간 모름', '오래전 확인']);
      expect(state().countIn(null), 5);

      viewModel().showNeed(null);
      expect(shown(), hasLength(9));
    });

    test('전화 상담을 안 한다고 확인된 곳은 전화해 볼 곳에도 없다', () async {
      await openWith([
        _json('모름', phone: '02-1'),
        _json('상담함', phone: '02-2', night: called('unknown', 'yes')),
        _json('상담 안 함', phone: '02-3', night: called('unknown', 'no')),
      ], HospitalNeed.phoneConsult);
      expect(shown(), ['상담함', '모름']);
      expect(state().shown.confirmed, 1);
    });

    test('확인된 곳이 있으면 다른 지역의 확인되지 않은 병원으로 채우지 않는다', () async {
      await openWith([
        _json('상담함', phone: '02-2', night: called('unknown', 'yes')),
        _json('부산', region: 'busan', phone: '051-1'),
        _json('울산', region: 'ulsan'),
      ], HospitalNeed.phoneConsult);
      viewModel().selectRegion(HospitalRegion.seoul);
      expect(shown(), ['상담함']);

      viewModel().selectRegion(HospitalRegion.ulsan);
      expect(shown(), ['부산']);
      expect(state().shown.elsewhere, isTrue);
    });
  });

  test('새로 받지 못하면 알리고 보던 목록은 남긴다', () async {
    await open();
    when(() => hospitals.fetchAll()).thenThrow(Exception('offline'));
    expect(await viewModel().refresh(), isFalse);
    expect(names(), hasLength(_list.length));
  });

  test('신고의 하루 한도와 실패를 구분해 알린다', () async {
    await open();
    Future<HospitalReportOutcome> report() => viewModel().report(
          hospitalId: 'h1',
          kind: HospitalReportKind.phone,
          detail: '없는 번호',
        );
    when(() => hospitals.report(
          hospitalId: 'h1',
          kind: HospitalReportKind.phone,
          detail: '없는 번호',
        )).thenAnswer((_) async {});
    expect(await report(), HospitalReportOutcome.sent);

    void fail(Object error) => when(() => hospitals.report(
          hospitalId: any(named: 'hospitalId'),
          kind: any(named: 'kind'),
          detail: any(named: 'detail'),
        )).thenThrow(error);
    fail(ReportLimitReached());
    expect(await report(), HospitalReportOutcome.dailyLimit);
    fail(TimeoutException(''));
    expect(await report(), HospitalReportOutcome.failed);
  });
}
