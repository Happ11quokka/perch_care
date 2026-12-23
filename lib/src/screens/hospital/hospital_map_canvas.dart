import 'dart:ui' as ui;

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_naver_map/flutter_naver_map.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_svg/flutter_svg.dart';

import '../../models/hospital.dart';
import '../../theme/colors.dart';
import '../../theme/durations.dart';
import '../../view_models/hospital/hospital_pin_groups.dart';
import '../../view_models/hospital/hospital_search_view_model.dart';

/// 지도 그림을 만드는 곳. SDK가 없는 테스트에서는 바꿔 끼운다.
final hospitalMapCanvasProvider = Provider<
    Widget Function({
      required List<HospitalPin> pins,
      required String? selectedId,
      required GeoPoint? here,
      required GeoBounds area,
      required Object areaKey,
      required ValueChanged<String?> onSelected,
      required VoidCallback onLoaded,
    })>((ref) => HospitalMapCanvas.new);

/// 핀의 뜻은 색만이 아니라 안의 그림으로도 구분한다: 확인됨은 점, 확인이 필요하면 물음표,
/// 먼저 전화해 볼 곳은 전화기. 고른 핀은 크고 주황이다 (Figma "MapPin").
extension HospitalPinAsset on HospitalPinKind {
  String asset({required bool selected}) {
    final name = switch (this) {
      HospitalPinKind.confirmed => 'pin',
      HospitalPinKind.needsCheck => 'pin_check',
      HospitalPinKind.callFirst => 'pin_call',
    };
    return 'assets/images/map/$name${selected ? '_selected' : ''}.svg';
  }
}

/// 네이버 지도에 병원과 내 위치를 그린다. `MapRepository.start` 뒤에만 쓴다.
///
/// 내 위치는 휴대폰 안의 지도 그림에 점으로만 넘긴다. SDK의 위치 찾기(내 위치 버튼, 위치
/// 추적)는 켜지 않는다. 네이버 로고는 약관에 따라 가리지 않고, 누르면 법적 공지가 열린다.
class HospitalMapCanvas extends StatefulWidget {
  const HospitalMapCanvas({
    super.key,
    required this.pins,
    required this.selectedId,
    required this.here,
    required this.area,
    required this.areaKey,
    required this.onSelected,
    required this.onLoaded,
  });

  final List<HospitalPin> pins;
  final String? selectedId;
  final GeoPoint? here;

  /// [areaKey]가 바뀔 때 보여 줄 범위. 그 밖에는 사용자가 옮긴 곳을 그대로 둔다.
  final GeoBounds area;
  final Object areaKey;

  /// 핀을 누르면 병원 id, 빈 곳을 누르면 null.
  final ValueChanged<String?> onSelected;

  /// 지도가 다 나왔을 때.
  final VoidCallback onLoaded;

  @override
  State<HospitalMapCanvas> createState() => _HospitalMapCanvasState();
}

class _HospitalMapCanvasState extends State<HospitalMapCanvas> {
  static const _hereAsset = 'assets/images/map/here.svg';
  static const _clusterAsset = 'assets/images/map/cluster.svg';

  static const _pinSize = Size(28, 36);
  static const _selectedPinSize = Size(36, 46.2857);
  static const _clusterSize = Size(40, 40);

  static final _korea = _bounds(GeoBounds.korea);
  static const _koreaCamera =
      NCameraPosition(target: NLatLng(36.2, 127.9), zoom: 6);

  /// 아래부터 내 위치, 핀과 묶음(200000), 고른 핀. 내 위치가 묶음의 숫자를 가리면 안 된다.
  static const _hereZIndex = 190000;
  static const _selectedZIndex = 250000;

  NaverMapController? _controller;
  final _images = <String, NOverlayImage>{};
  NMarker? _selectedMarker;
  (HospitalPin, NLatLng)? _selected;

  /// 지금 지도에 그려 둔 핀과 묶음.
  final _drawn = <HospitalPinGroup, NMarker>{};

  /// 지도에 시키는 일은 차례대로 한다. 앞의 것이 끝나기 전에 지우고 그리면 핀이 남는다.
  Future<void> _work = Future.value();

  static NLatLngBounds _bounds(GeoBounds b) => NLatLngBounds(
        southWest: NLatLng(b.southWest.latitude, b.southWest.longitude),
        northEast: NLatLng(b.northEast.latitude, b.northEast.longitude),
      );

  void _ready(NaverMapController controller) {
    final ratio = MediaQuery.devicePixelRatioOf(context);
    _controller = controller;
    _do((map) async {
      for (final asset in [
        _hereAsset,
        _clusterAsset,
        for (final kind in HospitalPinKind.values) ...[
          kind.asset(selected: false),
          kind.asset(selected: true),
        ],
      ]) {
        _images[asset] = await _image(asset, ratio);
      }
    });
    _do((map) => _showArea(map, animated: false));
    _do(_drawPins);
    _do(_drawSelected);
    _do(_drawHere);
  }

  void _do(Future<void> Function(NaverMapController map) task) {
    final map = _controller;
    if (map == null) return; // 준비되면 _ready가 지금 것을 모두 그린다.
    _work = _work.then((_) async {
      if (!mounted) return;
      try {
        await task(map);
      } catch (e) {
        debugPrint('[HospitalMap] ${e.runtimeType}');
      }
    });
  }

  @override
  void didUpdateWidget(HospitalMapCanvas old) {
    super.didUpdateWidget(old);
    final pinsChanged = !listEquals(old.pins, widget.pins);
    if (pinsChanged) _do(_drawPins);
    if (pinsChanged || old.selectedId != widget.selectedId) _do(_drawSelected);
    if (old.here != widget.here) _do(_drawHere);
    if (old.areaKey != widget.areaKey) _do(_showArea);
  }

  static Future<NOverlayImage> _image(String asset, double ratio) async {
    final info = await vg.loadPicture(SvgAssetLoader(asset), null);
    final recorder = ui.PictureRecorder();
    Canvas(recorder)
      ..scale(ratio)
      ..drawPicture(info.picture);
    final picture = recorder.endRecording();
    final image = await picture.toImage(
      (info.size.width * ratio).ceil(),
      (info.size.height * ratio).ceil(),
    );
    final bytes = await image.toByteData(format: ui.ImageByteFormat.png);
    info.picture.dispose();
    picture.dispose();
    image.dispose();
    return NOverlayImage.fromByteArray(
      bytes!.buffer.asUint8List(),
      cacheKey: '$asset@$ratio',
    );
  }

  static NLatLng _at(GeoPoint point) =>
      NLatLng(point.latitude, point.longitude);

  NLatLng _position(HospitalPin pin) => NLatLng(pin.latitude, pin.longitude);

  /// 달라진 것만 지우고 그려서, 지도를 옮길 때 그대로인 핀이 깜빡이지 않는다.
  Future<void> _drawPins(NaverMapController map) async {
    final zoom = (await map.getCameraPosition()).zoom;
    final groups = {
      for (final group in groupPins(widget.pins, zoom))
        _drawn.keys
                .where((old) =>
                    listEquals(old.pins, group.pins) &&
                    _at(old.center) == _at(group.center))
                .firstOrNull ??
            group,
    };
    for (final gone in _drawn.keys.toSet().difference(groups)) {
      await map.deleteOverlay(_drawn.remove(gone)!.info);
    }
    final added = {
      for (final group in groups)
        if (!_drawn.containsKey(group)) group: _marker(group),
    };
    if (added.isEmpty) return;
    _drawn.addAll(added);
    await map.addOverlayAll(added.values.toSet());
  }

  NMarker _marker(HospitalPinGroup group) {
    final pin = group.pins.first;
    final center = _at(group.center);
    if (group.pins.length == 1) {
      return NMarker(
        id: 'pin:${pin.id}',
        position: center,
        icon: _images[pin.kind.asset(selected: false)],
        size: _pinSize,
      )..setOnTapListener((_) => widget.onSelected(pin.id));
    }
    return NMarker(
      id: 'group:${pin.id}',
      position: center,
      icon: _images[_clusterAsset],
      size: _clusterSize,
      anchor: NPoint.relativeCenter,
      captionAligns: const [NAlign.center],
      caption: NOverlayCaption(
        text: '${group.pins.length}',
        textSize: 14,
        color: AppColors.onBrandPrimary,
        haloColor: Colors.transparent,
      ),
    )..setOnTapListener((_) => _do(
          (map) => _move(
            map,
            NCameraUpdate.withParams(target: center, zoomBy: 2),
          ),
        ));
  }

  /// 묶음 속에 있어도 보이게 고른 핀은 따로 그린다. 자리는 [_drawPins]가 그 병원을 둔 곳이다.
  Future<void> _drawSelected(NaverMapController map) async {
    final chosen =
        widget.pins.where((p) => p.id == widget.selectedId).firstOrNull;
    final alone = _drawn.keys
        .where((g) => g.pins.length == 1 && g.pins.first == chosen)
        .firstOrNull;
    final selected = chosen == null
        ? null
        : (chosen, alone == null ? _position(chosen) : _at(alone.center));
    if (selected == _selected) return;
    _selected = selected;
    if (_selectedMarker case final marker?) {
      _selectedMarker = null;
      await map.deleteOverlay(marker.info);
    }
    if (selected == null) return;
    final (pin, position) = selected;
    final marker = NMarker(
      id: 'selected',
      position: position,
      icon: _images[pin.kind.asset(selected: true)],
      size: _selectedPinSize,
      caption: NOverlayCaption(text: pin.name, color: AppColors.textPrimary),
      isHideCollidedSymbols: true,
    )
      ..setGlobalZIndex(_selectedZIndex)
      // 누른 것이 아래의 지도로 넘어가 선택이 풀리지 않게 한다.
      ..setOnTapListener((_) {});
    _selectedMarker = marker;
    await map.addOverlay(marker);
  }

  Future<void> _drawHere(NaverMapController map) async {
    final here = widget.here;
    final overlay = map.getLocationOverlay();
    if (here == null) return overlay.setIsVisible(false);
    overlay
      ..setIcon(_images[_hereAsset]!)
      ..setIconSize(const Size(14, 14))
      ..setCircleRadius(0)
      ..setGlobalZIndex(_hereZIndex)
      ..setPosition(NLatLng(here.latitude, here.longitude))
      ..setIsVisible(true);
  }

  Future<void> _showArea(NaverMapController map, {bool animated = true}) async {
    // 핀은 좌표 위로 솟아 있어 위쪽을 더 비운다.
    await _move(
      map,
      NCameraUpdate.fitBounds(
        _bounds(widget.area),
        padding: const EdgeInsets.fromLTRB(32, 56, 32, 32),
      ),
      animated: animated,
    );
  }

  Future<void> _move(
    NaverMapController map,
    NCameraUpdate update, {
    bool animated = true,
  }) async {
    final duration = AppDurations.of(context, AppDurations.sheet);
    animated && duration > Duration.zero
        ? update.setAnimation(duration: duration)
        : update.setAnimation(
            animation: NCameraAnimation.none,
            duration: Duration.zero,
          );
    await map.updateCamera(update);
  }

  @override
  Widget build(BuildContext context) {
    return NaverMap(
      options: NaverMapViewOptions(
        initialCameraPosition: _koreaCamera,
        extent: _korea,
        minZoom: 5,
        // 지도의 글자는 앱의 언어를 따른다.
        locale: switch (Localizations.localeOf(context).languageCode) {
          'zh' => const NLocale('zh', 'CN'),
          final code => NLocale(code),
        },
        // 돌리거나 기울이지 않아서 나침반이 필요 없다.
        rotationGesturesEnable: false,
        tiltGesturesEnable: false,
        indoorLevelPickerEnable: false,
        // 지도의 글자를 눌러도 빈 곳을 누른 것처럼 선택을 푼다.
        consumeSymbolTapEvents: false,
      ),
      onMapReady: _ready,
      onMapLoaded: widget.onLoaded,
      // 확대하거나 축소하면 묶음이 달라진다.
      onCameraIdle: () {
        _do(_drawPins);
        _do(_drawSelected);
      },
      onMapTapped: (_, _) => widget.onSelected(null),
    );
  }
}
