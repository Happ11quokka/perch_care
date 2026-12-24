import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:perch_care/src/models/hospital.dart';
import 'package:perch_care/src/providers/repository_providers.dart';
import 'package:perch_care/src/repositories/location_repository.dart';
import 'package:perch_care/src/repositories/map_repository.dart';
import 'package:perch_care/src/view_models/hospital/hospital_map_view_model.dart';
import 'package:perch_care/src/view_models/hospital/hospital_search_view_model.dart';

class _Maps implements MapRepository {
  int starts = 0;
  Object? error;
  Completer<void>? hold;
  VoidCallback? refuse;

  @override
  Future<void> start({required VoidCallback onRefused}) async {
    starts++;
    refuse = onRefused;
    await hold?.future;
    if (error case final error?) throw error;
  }
}

final _now = DateTime.utc(2027, 1, 4, 1);

Hospital _hospital(
  String id, {
  GeoPoint? at,
  HospitalRegion region = HospitalRegion.seoul,
  String? phone,
  DateTime? confirmedUntil,
  bool night = false,
}) =>
    Hospital(
      id: id,
      name: id,
      region: region,
      location: at,
      phone: phone,
      confirmed: confirmedUntil != null,
      verifiedUntil: confirmedUntil,
      nightBirdCare: night ? true : null,
      nightBirdCareValidUntil: night ? confirmedUntil : null,
    );

HospitalSearchState _state(
  List<Hospital> hospitals, {
  bool emergencyOnly = false,
  DevicePosition? position,
  bool nearby = false,
  HospitalRegion? region,
}) =>
    HospitalSearchState(
      directory: HospitalDirectory(hospitals: hospitals),
      asOf: _now,
      need: emergencyOnly ? HospitalNeed.emergency : null,
      position: position,
      nearby: nearby,
      region: region,
    );

const _cityHall = GeoPoint(37.5665, 126.9780);

void main() {
  group('지도 열기', () {
    late _Maps maps;
    late ProviderContainer container;

    setUp(() {
      maps = _Maps();
      container = ProviderContainer(
        overrides: [mapRepositoryProvider.overrideWithValue(maps)],
      );
      addTearDown(container.dispose);
      container.listen(hospitalMapViewModelProvider, (_, _) {});
    });

    HospitalMapStatus status() => container.read(hospitalMapViewModelProvider);
    HospitalMapViewModel viewModel() =>
        container.read(hospitalMapViewModelProvider.notifier);

    test('지도를 열기 전에는 네이버에 아무것도 보내지 않는다', () async {
      await pumpEventQueue();
      expect(status(), HospitalMapStatus.closed);
      expect(maps.starts, 0);

      await viewModel().open();
      expect(status(), HospitalMapStatus.shown);
      expect(maps.starts, 1);
    });

    test('시작하지 못하면 목록으로 돌아가고, 다시 누르면 다시 해 본다', () async {
      maps.error = const MapUnavailableException();
      await viewModel().open();
      expect(status(), HospitalMapStatus.unavailable);

      maps.error = null;
      await viewModel().open();
      expect(status(), HospitalMapStatus.shown);
    });

    test('보는 중에 네이버가 거절하면 목록으로 돌아간다', () async {
      await viewModel().open();
      viewModel().loaded();
      maps.refuse!();
      expect(status(), HospitalMapStatus.unavailable);
    });

    test('목록으로 돌아간 뒤에 온 답은 화면을 바꾸지 않는다', () async {
      maps.hold = Completer();
      final opening = viewModel().open();
      expect(status(), HospitalMapStatus.opening);
      viewModel().close();
      maps.hold!.complete();
      await opening;
      maps.refuse!();
      expect(status(), HospitalMapStatus.closed);
    });

    test('화면을 닫은 뒤에 거절이 와도 괜찮다', () async {
      await viewModel().open();
      container.dispose();
      maps.refuse!();
    });

    testWidgets('오래 안 나오면 알리고, 나오면 거둔다', (tester) async {
      await viewModel().open();
      await tester.pump(const Duration(seconds: 9));
      expect(status(), HospitalMapStatus.shown);
      await tester.pump(const Duration(seconds: 2));
      expect(status(), HospitalMapStatus.slow);
      viewModel().loaded();
      expect(status(), HospitalMapStatus.shown);
      await tester.pump(const Duration(minutes: 1));
      expect(status(), HospitalMapStatus.shown);
    });
  });

  group('지도에 찍을 병원', () {
    final until = DateTime(2027, 6, 30);
    final confirmed =
        _hospital('확인됨', at: const GeoPoint(37.50, 127.00), confirmedUntil: until);
    final outdated = _hospital(
      '오래됨',
      at: const GeoPoint(37.51, 127.01),
      confirmedUntil: DateTime(2026, 6, 30),
    );
    final pending =
        _hospital('확인 예정', at: const GeoPoint(37.52, 127.02), phone: '02-1');
    final noPlace = _hospital('좌표 없음', phone: '02-2');

    test('목록과 같은 병원에서 좌표를 아는 곳만 찍고, 나머지는 센다', () {
      final state = _state([confirmed, outdated, pending, noPlace]);
      expect(state.results, hasLength(4));
      expect(
        {for (final p in state.pins) p.id: p.kind},
        {
          '확인됨': HospitalPinKind.confirmed,
          '오래됨': HospitalPinKind.needsCheck,
          '확인 예정': HospitalPinKind.needsCheck,
        },
      );
      expect(state.shownWithoutPlace, 1);
    });

    test('응급에 확인된 곳이 없으면 먼저 전화해 볼 병원을 따로 표시한다', () {
      final state =
          _state([confirmed, pending, noPlace], emergencyOnly: true);
      expect(state.shown.confirmed, 0);
      expect(
        {for (final p in state.pins) p.id: p.kind},
        {'확인 예정': HospitalPinKind.callFirst},
      );
      expect(state.shownWithoutPlace, 1);
    });

    test('응급에 확인된 곳이 있으면 그곳만 찍는다', () {
      final night = _hospital(
        '야간',
        at: const GeoPoint(37.5, 127),
        confirmedUntil: until,
        night: true,
      );
      final state = _state([night, pending], emergencyOnly: true);
      expect(state.pins.single.kind, HospitalPinKind.confirmed);
      expect(state.pins.single.id, '야간');
    });
  });

  group('지도가 보여 주는 곳', () {
    final seoul = _hospital('서울', at: const GeoPoint(37.55, 126.95));
    final busan = _hospital(
      '부산',
      at: const GeoPoint(35.18, 129.07),
      region: HospitalRegion.busan,
    );

    test('내 주변이면 나와 가까운 병원이 함께 보인다', () {
      final area = _state(
        [seoul, busan],
        position: const DevicePosition(_cityHall),
        nearby: true,
      ).mapArea;
      expect(area.contains(_cityHall), isTrue);
      expect(area.contains(seoul.location!), isTrue);
      expect(area.contains(busan.location!), isFalse);
    });

    test('위치를 거부하면 고른 지역을 보여 준다', () {
      final area =
          _state([seoul, busan], region: HospitalRegion.busan).mapArea;
      expect(area.contains(busan.location!), isTrue);
      expect(area.contains(seoul.location!), isFalse);
    });

    test('고른 지역에 좌표를 아는 병원이 없어도 그 지역을 보여 준다', () {
      final area = _state([
        _hospital('제주', region: HospitalRegion.jeju),
        seoul,
      ], region: HospitalRegion.jeju)
          .mapArea;
      expect(area.contains(HospitalRegion.jeju.center), isTrue);
      expect(area.contains(seoul.location!), isFalse);
    });

    test('전국이면 모든 병원이, 하나도 없으면 한국 전체가 보인다', () {
      final all = _state([seoul, busan]).mapArea;
      expect(all.contains(seoul.location!), isTrue);
      expect(all.contains(busan.location!), isTrue);
      expect(_state([]).mapArea, GeoBounds.korea);
    });

    test('한국 밖에서는 내 위치를 지도에 넘기지 않는다', () {
      const paris = DevicePosition(GeoPoint(48.85, 2.35));
      final away = _state([seoul], position: paris, nearby: true);
      expect(away.here, isNull);
      expect(away.mapArea, GeoBounds.korea);

      final home =
          _state([seoul], position: const DevicePosition(_cityHall));
      expect(home.here, _cityHall);
    });
  });
}
