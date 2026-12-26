// 고른 핀을 지도에 그리고 누르는 순서. 네이버 SDK 자리에 지도에 시킨 일을 적는 가짜를 둔다.
// SDK가 실제로 어떻게 그리고 누르기를 넘기는지는 여기서 알 수 없다.
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_naver_map/flutter_naver_map.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:perch_care/src/models/hospital.dart';
import 'package:perch_care/src/screens/hospital/hospital_map_canvas.dart';
import 'package:perch_care/src/view_models/hospital/hospital_search_view_model.dart';

import '../layout/layout_harness.dart';

class _Map extends Fake implements NaverMapController {
  /// 지도에 있는 핀. 같은 ID를 더하면 SDK처럼 새것으로 바뀐다.
  final markers = <String, NMarker>{};

  /// 핀을 하나 더하거나 지울 때마다 지도에 있던 고른 핀의 수.
  final selectedCounts = <int>[];

  void _changed() => selectedCounts.add(
        markers.keys.where((id) => id.startsWith('selected')).length,
      );

  @override
  Future<void> addOverlayAll(Set<NAddableOverlay> overlays) async {
    for (final marker in overlays.cast<NMarker>()) {
      markers[marker.info.id] = marker;
    }
    _changed();
  }

  @override
  Future<void> addOverlay(NAddableOverlay overlay) => addOverlayAll({overlay});

  @override
  Future<void> deleteOverlay(NOverlayInfo info) async {
    expect(markers.remove(info.id), isNotNull);
    _changed();
  }

  @override
  Future<NCameraPosition> getCameraPosition() async =>
      const NCameraPosition(target: NLatLng(37.5, 127), zoom: 15);

  @override
  Future<bool> updateCamera(NCameraUpdate update) async => false;

  /// 병원은 모두 화면의 (200, 300)에 있다.
  @override
  Future<NPoint> latLngToScreenLocation(NLatLng latLng) async =>
      const NPoint(200, 300);
}

void main() {
  const pathProvider = MethodChannel('plugins.flutter.io/path_provider');
  const pins = <HospitalPin>[
    (
      id: 'a',
      name: '가나조류동물병원',
      latitude: 37.5,
      longitude: 127.0,
      kind: HospitalPinKind.clinic,
    ),
    (
      id: 'b',
      name: '새 병원',
      latitude: 37.6,
      longitude: 127.1,
      kind: HospitalPinKind.clinic,
    ),
  ];
  late _Map map;
  late List<String?> chosen;
  late Directory temp;

  setUpAll(() async {
    await setUpLayoutTests();
    // SDK가 그림을 저장할 폴더. 한 번 물어본 자리를 계속 쓴다.
    temp = await Directory.systemTemp.createTemp('hospital_map');
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(pathProvider, (_) async => temp.path);
  });
  tearDownAll(() => temp.delete(recursive: true));

  setUp(() {
    map = _Map();
    chosen = [];
  });

  /// 그림을 만들고 저장하는 일은 실제 시간이, 이어지는 일은 테스트의 시간이 흘러야 끝난다.
  Future<void> settle(WidgetTester tester) async {
    for (var i = 0; i < 60; i++) {
      await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 20)),
      );
      await tester.pump();
    }
  }

  Future<void> show(WidgetTester tester, String? selected) async {
    await tester.pumpWidget(
      MaterialApp(
        home: HospitalMapCanvas(
          pins: pins,
          selectedId: selected,
          here: null,
          area: GeoBounds.korea,
          areaKey: 'korea',
          onSelected: chosen.add,
          onLoaded: () {},
        ),
      ),
    );
    // 테스트를 돌리는 컴퓨터에는 지도를 그릴 플랫폼 뷰가 없다.
    tester.takeException();
    await settle(tester);
  }

  NaverMap naver(WidgetTester tester) => tester.widget(find.byType(NaverMap));

  Future<void> open(WidgetTester tester, String? selected) async {
    await show(tester, selected);
    naver(tester).onMapReady!(map);
    await settle(tester);
  }

  testWidgets('고른 핀은 핀 크기이고 이름은 따로 그린다', (tester) async {
    await open(tester, 'a');
    final selected = map.markers.keys.where((id) => id.startsWith('selected'));
    expect(map.markers[selected.single]!.size.width, 36);
    expect(map.markers['name:a']!.size.width, greaterThan(80));
  });

  testWidgets('이름을 누르면 선택이 그대로이고, 빈 곳을 누르면 풀린다', (tester) async {
    await open(tester, 'a');
    final tap = naver(tester).onMapTapped!;
    const anywhere = NLatLng(37.5, 127);
    tap(const NPoint(240, 316), anywhere);
    await settle(tester);
    expect(chosen, isEmpty);
    tap(const NPoint(240, 360), anywhere);
    await settle(tester);
    expect(chosen, [null]);
  });

  testWidgets('다른 병원을 고르는 동안에도 고른 핀이 없는 때가 없다', (tester) async {
    await open(tester, 'a');
    map.selectedCounts.clear();
    await show(tester, 'b');
    expect(map.selectedCounts, isNotEmpty);
    expect(map.selectedCounts, everyElement(greaterThan(0)));
    expect(map.selectedCounts.last, 1);

    await show(tester, null);
    expect(map.selectedCounts.last, 0);
    expect(map.markers.keys.where((id) => id.startsWith('name')), isEmpty);
  });

  testWidgets('이름을 그리지 못해도 고른 핀이 보이고, 다음에 다시 그린다', (tester) async {
    await open(tester, null);
    // 그림을 저장할 수 없다.
    final path = temp.path;
    final away = temp.renameSync('$path-away');
    // 다른 테스트가 만들어 두지 않은 글자 크기라 그림을 새로 저장한다.
    tester.platformDispatcher.textScaleFactorTestValue = 1.3;
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
    await show(tester, 'a');
    expect(map.selectedCounts.last, 1);
    expect(map.markers['name:a'], isNull);

    away.renameSync(path);
    naver(tester).onCameraIdle!();
    await settle(tester);
    expect(map.selectedCounts.last, 1);
    expect(map.markers['name:a'], isNotNull);
  });

  testWidgets('이름을 그리지 못한 뒤 앞의 선택으로 돌아가도 고른 핀이 맞다', (tester) async {
    Iterable<String> selected() =>
        map.markers.keys.where((id) => id.startsWith('selected'));
    // 다른 테스트가 만들어 두지 않은 글자 크기라 그림을 새로 저장한다.
    tester.platformDispatcher.textScaleFactorTestValue = 1.4;
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
    await open(tester, 'a');
    final path = temp.path;
    final away = temp.renameSync('$path-away');
    addTearDown(() => temp.existsSync() ? null : away.renameSync(path));

    await show(tester, 'b');
    expect(selected(), ['selected:b']);
    await show(tester, 'a');
    expect(selected(), ['selected:a']);

    await show(tester, null);
    expect(selected(), isEmpty);
    await show(tester, 'b');
    await show(tester, null);
    expect(selected(), isEmpty);
  });
}
