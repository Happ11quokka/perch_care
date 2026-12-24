import 'dart:async';

import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../models/hospital.dart';
import '../../providers/repository_providers.dart';
import '../../providers/today_provider.dart';
import '../../repositories/hospital_repository.dart';
import '../../repositories/location_repository.dart';

/// 목록 한 줄. 병원이나 기기의 위치를 모르면 [meters]는 null이다.
typedef HospitalResult = ({Hospital hospital, double? meters});

/// 지금 필요한 진료. 고르지 않으면 모든 병원을 본다.
enum HospitalNeed {
  /// 야간 조류 진료를 전화로 확인한 병원만 본다. 확인되지 않은 곳과 섞지 않는다.
  emergency,

  /// 오늘 가도 된다고 확인한 병원을 먼저, 그 뒤에 전화해 볼 병원을 본다.
  todayVisit,

  /// 전화 상담을 한다고 확인한 병원을 먼저, 그 뒤에 전화해 볼 병원을 본다.
  phoneConsult,
}

enum HospitalPinKind {
  confirmed,

  /// 확인 예정이거나 확인한 지 오래됐다.
  needsCheck,

  /// [HospitalNeed]에 맞는지 확인되지 않아 먼저 전화해 볼 병원.
  callFirst,
}

/// 지도의 핀 하나.
typedef HospitalPin = ({
  String id,
  String name,
  double latitude,
  double longitude,
  HospitalPinKind kind,
});

/// 보고 있는 목록이 얼마나 새것인지.
enum HospitalListFreshness {
  /// 방금 서버에서 받았다.
  current,

  /// 휴대폰에 있던 목록을 보여 주며 새로 받는 중이다.
  refreshing,

  /// 새로 받지 못해 전에 받은 목록이다.
  outdated,
}

enum HospitalReportOutcome { sent, dailyLimit, failed }

@immutable
class HospitalSearchState {
  const HospitalSearchState({
    required this.directory,
    required this.asOf,
    this.freshness = HospitalListFreshness.current,
    HospitalArea area = HospitalArea.korea,
    this.need,
    this.position,
    this.nearby = false,
    this.region,
    this.locating = false,
    this.locationProblem,
  }) : _area = area;

  /// "내 주변"으로 보는 직선거리.
  static const nearbyMeters = 50000.0;

  /// 가까운 곳을 볼 때 지도에 함께 들어오게 할 병원 수.
  static const _nearestOnMap = 5;

  final HospitalDirectory directory;
  final HospitalListFreshness freshness;
  final HospitalArea _area;

  /// 중국어권은 보여 줄 병원이 있을 때만 고를 수 있다.
  bool get hasChinese => _in(HospitalArea.chinese).isNotEmpty;

  /// 지금 보는 목록. 아래의 병원과 수는 모두 이 안에서만 찾고 센다.
  HospitalArea get area => hasChinese ? _area : HospitalArea.korea;

  List<Hospital> get _hospitals => _in(area).toList();

  // 서버도 확인한 곳만 보낸다. 확인하지 않은 해외 병원은 어떤 경우에도 보여 주지 않는다.
  Iterable<Hospital> _in(HospitalArea area) => directory.hospitals.where(
        (h) => h.area == area && (area == HospitalArea.korea || h.confirmed),
      );

  /// 야간 진료 확인이 아직 유효한지 따지는 시각. 목록을 새로 받거나 받으려 할 때마다,
  /// 적어도 한국 자정마다 바뀐다.
  final DateTime asOf;

  final HospitalNeed? need;

  bool get emergencyOnly => need == HospitalNeed.emergency;

  /// 화면을 닫으면 사라진다.
  final DevicePosition? position;

  /// 내 주변만 가까운 순으로 본다. [position]이 있을 때만 true다.
  final bool nearby;

  /// [nearby]가 아닐 때 고른 지역. null이면 전국.
  final HospitalRegion? region;

  /// 위치를 기다리는 중이다. 그동안에도 목록은 쓸 수 있다.
  final bool locating;

  /// 위치를 얻지 못한 까닭. 지역으로 찾게 안내한다.
  final LocationProblem? locationProblem;

  /// 위치를 처음 찾는 중이거나 찾지 못해서 알려야 한다.
  bool get locationPending =>
      locating ? position == null : locationProblem != null;

  /// 지금 조건에 맞는 병원. 목록과 지도가 함께 쓴다. 거리를 알면 가까운 순이고, 거리를
  /// 모르는 병원은 뒤에 온다. 내 주변에서는 가까운 지역의 병원만 뒤에 붙인다.
  /// [need]를 골랐으면 전화로 확인된 병원뿐이다.
  List<HospitalResult> get results => _find((h) => _meets(h) == true);

  /// [need]에 맞는지. 확인하지 못했으면 null.
  bool? _meets(Hospital h) => switch (need) {
        null => true,
        // 밤 진료는 바뀌기 쉽고 틀리면 위험해서, 안 한다고 들은 곳도 전화해 볼 곳에 둔다.
        HospitalNeed.emergency => h.nightCareConfirmedAt(asOf) ? true : null,
        HospitalNeed.todayVisit => h.sameDayVisitAt(asOf),
        HospitalNeed.phoneConsult => h.phoneConsultAt(asOf),
      };

  /// [need]에 맞는다고 확인된, [area] 전체의 병원 수.
  int get confirmedTotal =>
      _hospitals.where((h) => _meets(h) == true).length;

  /// [need]에 맞는지 몰라서 먼저 전화해 볼 병원. 확인되지 않은 곳이므로 [results]와 섞지
  /// 않는다. 지금 조건에 전화번호를 아는 병원이 없으면 다른 지역까지 가까운 순으로 찾고
  /// [elsewhere]가 true다.
  ({List<HospitalResult> results, bool elsewhere}) get callFirst {
    final here = _find(_canCallFirst);
    if (here.isNotEmpty) return (results: here, elsewhere: false);
    final origin = nearby ? position!.point : region?.center;
    // 좌표를 모르면 순서를 정할 때만 지역의 가운데로 본다.
    double away(Hospital h) => switch (h.location ?? h.region?.center) {
          final to? when origin != null => origin.metersTo(to),
          _ => double.infinity,
        };
    final all = [
      for (final h in _hospitals)
        if (_canCallFirst(h)) (hospital: h, meters: metersTo(h)),
    ]..sort((a, b) {
        final order = away(a.hospital).compareTo(away(b.hospital));
        return order != 0 ? order : a.hospital.name.compareTo(b.hospital.name);
      });
    return (results: all, elsewhere: all.isNotEmpty);
  }

  /// 화면에 보일 병원. 목록과 지도가 함께 쓴다. 앞의 [confirmed]곳만 조건에 맞는 병원이고,
  /// 그 뒤는 [callFirst]라서 확인된 곳이 아니라고 밝혀야 한다. 응급은 확인된 곳이 하나라도
  /// 있으면 [callFirst]를 붙이지 않는다.
  ({List<HospitalResult> results, int confirmed, bool elsewhere}) get shown {
    final fits = results;
    if (need == null || emergencyOnly && fits.isNotEmpty) {
      return (results: fits, confirmed: fits.length, elsewhere: false);
    }
    final (results: others, :elsewhere) = callFirst;
    // 확인된 곳이 여기 있으면 다른 지역의 확인되지 않은 병원까지 붙이지 않는다.
    final more = elsewhere && fits.isNotEmpty ? const <HospitalResult>[] : others;
    return (
      results: [...fits, ...more],
      confirmed: fits.length,
      elsewhere: elsewhere && more.isNotEmpty,
    );
  }

  /// [shown] 가운데 좌표를 아는 병원.
  List<HospitalPin> get pins {
    final (:results, :confirmed, elsewhere: _) = shown;
    return [
      for (final (i, (:hospital, meters: _)) in results.indexed)
        if (hospital.location case final at?)
          (
            id: hospital.id,
            name: hospital.name,
            latitude: at.latitude,
            longitude: at.longitude,
            kind: i >= confirmed
                ? HospitalPinKind.callFirst
                : hospital.confirmed && !hospital.confirmationOutdatedAt(asOf)
                    ? HospitalPinKind.confirmed
                    : HospitalPinKind.needsCheck,
          ),
    ];
  }

  /// [shown] 가운데 좌표를 몰라 지도에 없는 병원 수.
  int get shownWithoutPlace =>
      shown.results.where((r) => r.hospital.location == null).length;

  /// 지도에 그릴 내 위치. 지도는 한국뿐이라 밖이면 null이다.
  GeoPoint? get here => switch (position?.point) {
        final point? when GeoBounds.korea.contains(point) => point,
        _ => null,
      };

  /// 조건을 바꿨을 때 지도가 보여 줄 범위. 내 주변이면 나와 가까운 병원, 아니면 고른 지역의
  /// 병원이 모두 들어간다.
  GeoBounds get mapArea {
    final (:results, confirmed: _, :elsewhere) = shown;
    final places = [for (final r in results) ?r.hospital.location];
    final origin = nearby ? here : null;
    final points = [
      ?origin,
      ...nearby || elsewhere ? places.take(_nearestOnMap) : places,
    ];
    if (points.isNotEmpty) {
      return GeoBounds.around(points, minSpan: places.isEmpty ? 0.3 : 0.03);
    }
    return region == null || nearby
        ? GeoBounds.korea
        : GeoBounds.around([region!.center], minSpan: 0.8);
  }

  bool _canCallFirst(Hospital h) => h.phone != null && _meets(h) == null;

  List<HospitalResult> _find(bool Function(Hospital) test) {
    final nearRegions = nearby ? _nearRegions : const <HospitalRegion>[];
    final located = <HospitalResult>[];
    final others = <HospitalResult>[];
    for (final hospital in _hospitals) {
      if (!test(hospital)) continue;
      if (!nearby && region != null && hospital.region != region) continue;
      final result = (hospital: hospital, meters: metersTo(hospital));
      if (result.meters == null) {
        if (!nearby || nearRegions.contains(hospital.region)) {
          others.add(result);
        }
      } else if (!nearby || result.meters! <= nearbyMeters) {
        located.add(result);
      }
    }
    located.sort((a, b) => a.meters!.compareTo(b.meters!));
    return [
      ...located,
      if (nearby)
        for (final region in nearRegions)
          ...others.where((r) => r.hospital.region == region)
      else
        ...others,
    ];
  }

  double? metersTo(Hospital hospital) {
    final from = position, to = hospital.location;
    return from == null || to == null ? null : from.point.metersTo(to);
  }

  /// 가장 가까운 지역과 그 둘레. 가까운 순.
  List<HospitalRegion> get _nearRegions => [
        for (final (index, (:region, count: _)) in regions.indexed)
          if (index == 0 ||
              position!.point.metersTo(region.center) <= nearbyMeters)
            region,
      ];

  /// 좌표를 모르고 [results]에도 없는 병원 수.
  int get hiddenUnlocatedCount =>
      _hospitals.where((h) => h.location == null).length -
      results.where((r) => r.hospital.location == null).length;

  /// 고르면 보게 될 병원 수. 응급이면 확인된 곳, 확인된 곳이 전국에 없으면 먼저 전화해 볼
  /// 곳을 센다.
  int countIn(HospitalRegion? region) {
    final confirmedOnly = emergencyOnly && confirmedTotal > 0;
    return _hospitals
        .where((h) => region == null || h.region == region)
        .where(
          (h) => _meets(h) == true || !confirmedOnly && _canCallFirst(h),
        )
        .length;
  }

  /// 병원이 있는 지역과 [countIn]. 위치를 알면 가까운 지역부터다.
  List<({HospitalRegion region, int count})> get regions {
    final hospitals = _hospitals;
    final regions = [
      for (final region in HospitalRegion.values)
        if (hospitals.any((h) => h.region == region))
          (region: region, count: countIn(region)),
    ];
    if (position case final position?) {
      double away(HospitalRegion r) => position.point.metersTo(r.center);
      regions.sort((a, b) => away(a.region).compareTo(away(b.region)));
    }
    return regions;
  }

  HospitalSearchState _copyWith({
    HospitalDirectory? directory,
    HospitalListFreshness? freshness,
    DateTime? asOf,
    HospitalArea? area,
    HospitalNeed? Function()? need,
    DevicePosition? position,
    bool? nearby,
    HospitalRegion? Function()? region,
    bool? locating,
    LocationProblem? Function()? locationProblem,
  }) =>
      HospitalSearchState(
        directory: directory ?? this.directory,
        freshness: freshness ?? this.freshness,
        asOf: asOf ?? this.asOf,
        area: area ?? _area,
        need: need == null ? this.need : need(),
        position: position ?? this.position,
        nearby: nearby ?? this.nearby,
        region: region == null ? this.region : region(),
        locating: locating ?? this.locating,
        locationProblem:
            locationProblem == null ? this.locationProblem : locationProblem(),
      );
}

/// 병원 찾기. 목록과 상세가 함께 쓰고, 지도도 이 상태를 쓴다.
class HospitalSearchViewModel
    extends AutoDisposeAsyncNotifier<HospitalSearchState> {
  HospitalRepository get _repo => ref.read(hospitalRepositoryProvider);
  LocationRepository get _location => ref.read(locationRepositoryProvider);
  DateTime get _now => ref.read(clockProvider)();

  bool _disposed = false;
  Timer? _expiry;

  /// 위치를 새로 찾거나 지역을 고르면 오른다. 그 전에 찾던 위치가 늦게 와도 고른 지역을
  /// 바꾸지 않는다.
  int _turn = 0;

  /// 가까운 곳을 마지막으로 부탁한 차례.
  int _nearbyTurn = 0;

  /// 목록을 받기 전에 정할 수 있어 상태와 따로 둔다.
  HospitalNeed? _need;

  @override
  Future<HospitalSearchState> build() async {
    _disposed = false;
    final lifecycle = AppLifecycleListener(onResume: _resumed);
    ref.onDispose(() {
      _disposed = true;
      _expiry?.cancel();
      lifecycle.dispose();
    });
    // 급한 사람이 기다리지 않게 휴대폰에 있는 목록부터 보여 주고 새로 받는다.
    final saved = await _repo.lastKnown();
    final directory = saved ?? await _repo.fetchAll();
    if (!_disposed) {
      if (saved == null) {
        _scheduleRefresh(directory);
      } else {
        Timer.run(refresh);
      }
      // 전에 허용했으면 묻지 않고 가까운 곳부터 보여 준다.
      Timer.run(_showNearbyIfAllowed);
    }
    return HospitalSearchState(
      directory: directory,
      asOf: _now,
      freshness: saved == null
          ? HospitalListFreshness.current
          : HospitalListFreshness.refreshing,
      need: _need,
    );
  }

  /// 지금 필요한 진료에 맞는 병원을 보거나, null이면 모두 본다. 고른 지역과 위치는 그대로다.
  void showNeed(HospitalNeed? need) {
    _need = need;
    final current = state.valueOrNull;
    if (current == null) return;
    // 오늘 갈 수 있는지는 시각에 따라 달라진다.
    state = AsyncData(current._copyWith(need: () => need, asOf: _now));
  }

  /// 가까운 병원을 찾는다. 필요하면 위치 권한을 묻는다.
  Future<void> showNearby() async {
    final before = _disposed ? null : state.valueOrNull;
    if (before == null) return;
    _nearbyTurn = ++_turn;
    if (before.locating) return; // 찾던 위치가 오면 그것으로 보여 준다.
    state = AsyncData(before._copyWith(
      locating: true,
      locationProblem: () => null,
    ));

    DevicePosition? position;
    LocationProblem? problem;
    try {
      position = await _location.current();
    } on LocationException catch (e) {
      problem = e.problem;
    }

    final current = _disposed ? null : state.valueOrNull;
    if (current == null) return;
    // 기다리는 동안 지역을 골랐으면 거리만 더하고 그 지역을 계속 보여 준다.
    final stillWanted = _nearbyTurn == _turn;
    state = AsyncData(current._copyWith(
      locating: false,
      position: position,
      nearby: position != null && stillWanted ? true : null,
      locationProblem: () => stillWanted ? problem : null,
    ));
  }

  Future<void> _showNearbyIfAllowed() async {
    final turn = _turn;
    if (await _location.isAllowed() && turn == _turn) await showNearby();
  }

  /// 한국과 중국어권을 오간다. 고른 진료는 그대로 두고 지역은 처음부터 고른다.
  void selectArea(HospitalArea area) {
    final current = state.valueOrNull;
    if (current == null || current.area == area) return;
    _turn++;
    state = AsyncData(current._copyWith(
      area: area,
      nearby: false,
      region: () => null,
      locationProblem: () => null,
    ));
  }

  void selectRegion(HospitalRegion? region) {
    final current = state.valueOrNull;
    if (current == null) return;
    _turn++;
    state = AsyncData(current._copyWith(
      nearby: false,
      region: () => region,
      locationProblem: () => null,
    ));
  }

  Future<void> openLocationSettings() async {
    final problem = state.valueOrNull?.locationProblem;
    if (problem != null) await _location.openSettings(problem);
  }

  /// 목록을 다시 받는다. 실패하면 false이고 보던 목록은 남는다.
  Future<bool> refresh() async {
    if (_disposed) return false;
    HospitalDirectory? directory;
    try {
      directory = await _repo.fetchAll();
    } catch (_) {
      // 아래에서 상태를 다시 내보내 지난 진료 상태가 '시간 확인 필요'로 바뀌게 한다.
    }
    final current = state.valueOrNull;
    if (_disposed || current == null) return false;
    state = AsyncData(current._copyWith(
      directory: directory,
      asOf: _now,
      freshness: directory == null
          ? HospitalListFreshness.outdated
          : HospitalListFreshness.current,
    ));
    _scheduleRefresh(directory ?? current.directory);
    return directory != null;
  }

  Future<HospitalReportOutcome> report({
    required String hospitalId,
    required HospitalReportKind kind,
    String? detail,
  }) async {
    try {
      await _repo.report(hospitalId: hospitalId, kind: kind, detail: detail);
      return HospitalReportOutcome.sent;
    } on ReportLimitReached {
      return HospitalReportOutcome.dailyLimit;
    } catch (_) {
      return HospitalReportOutcome.failed;
    }
  }

  void _resumed() {
    final current = state.valueOrNull;
    if (current == null) return;
    if (_expiresAt(current.directory) case final at? when !_now.isBefore(at)) {
      unawaited(refresh());
    }
    // 휴대폰 설정에서 위치를 켜고 돌아왔을 수 있다.
    if (current.locationProblem != null) unawaited(_showNearbyIfAllowed());
  }

  DateTime? _expiresAt(HospitalDirectory directory) {
    final times = [
      for (final h in directory.hospitals) ?h.status.validUntil,
    ];
    return times.isEmpty
        ? null
        : times.reduce((a, b) => a.isBefore(b) ? a : b);
  }

  /// 진료 상태가 바뀐 직후에 다시 받는다. 받지 못했으면 1분 뒤에 다시 해 본다.
  void _scheduleRefresh(HospitalDirectory directory) {
    _expiry?.cancel();
    final at = _expiresAt(directory);
    if (at == null) return;
    final left = at.difference(_now);
    _expiry = Timer(
      left > Duration.zero
          ? left + const Duration(seconds: 5)
          : const Duration(minutes: 1),
      refresh,
    );
  }
}

final hospitalSearchViewModelProvider = AsyncNotifierProvider.autoDispose<
    HospitalSearchViewModel, HospitalSearchState>(HospitalSearchViewModel.new);
