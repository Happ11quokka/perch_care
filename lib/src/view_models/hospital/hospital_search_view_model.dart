import 'dart:async';

import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../models/hospital.dart';
import '../../providers/repository_providers.dart';
import '../../providers/today_provider.dart';
import '../../repositories/hospital_repository.dart';
import '../../repositories/location_repository.dart';
import '../../services/api/api_client.dart';

/// 목록 한 줄. 병원이나 기기의 위치를 모르면 [meters]는 null이다.
typedef HospitalResult = ({Hospital hospital, double? meters});

enum HospitalReportOutcome { sent, dailyLimit, failed }

@immutable
class HospitalSearchState {
  const HospitalSearchState({
    required this.directory,
    this.position,
    this.nearby = false,
    this.region,
    this.locating = false,
    this.locationProblem,
  });

  /// "내 주변"으로 보는 직선거리.
  static const nearbyMeters = 50000.0;

  final HospitalDirectory directory;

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

  /// 지금 조건에 맞는 병원. 목록과 지도가 함께 쓴다. 거리를 알면 가까운 순이고, 거리를
  /// 모르는 병원은 뒤에 온다. 내 주변에서는 가까운 지역의 병원만 뒤에 붙인다.
  List<HospitalResult> get results {
    final nearRegions = nearby ? _nearRegions : const <HospitalRegion>[];
    final located = <HospitalResult>[];
    final others = <HospitalResult>[];
    for (final hospital in directory.hospitals) {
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
      directory.hospitals.where((h) => h.location == null).length -
      results.where((r) => r.hospital.location == null).length;

  /// 병원이 있는 지역과 병원 수. 위치를 알면 가까운 지역부터다.
  List<({HospitalRegion region, int count})> get regions {
    final regions = [
      for (final region in HospitalRegion.values)
        (
          region: region,
          count: directory.hospitals.where((h) => h.region == region).length,
        ),
    ]..removeWhere((r) => r.count == 0);
    if (position case final position?) {
      double away(HospitalRegion r) => position.point.metersTo(r.center);
      regions.sort((a, b) => away(a.region).compareTo(away(b.region)));
    }
    return regions;
  }

  HospitalSearchState _copyWith({
    HospitalDirectory? directory,
    DevicePosition? position,
    bool? nearby,
    HospitalRegion? Function()? region,
    bool? locating,
    LocationProblem? Function()? locationProblem,
  }) =>
      HospitalSearchState(
        directory: directory ?? this.directory,
        position: position ?? this.position,
        nearby: nearby ?? this.nearby,
        region: region == null ? this.region : region(),
        locating: locating ?? this.locating,
        locationProblem:
            locationProblem == null ? this.locationProblem : locationProblem(),
      );
}

/// 병원 찾기. 목록과 상세가 함께 쓰고, 지도(#40)와 응급 필터(#41)도 이 상태를 쓴다.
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

  @override
  Future<HospitalSearchState> build() async {
    _disposed = false;
    final lifecycle = AppLifecycleListener(onResume: _resumed);
    ref.onDispose(() {
      _disposed = true;
      _expiry?.cancel();
      lifecycle.dispose();
    });
    final directory = await _repo.fetchAll();
    if (!_disposed) {
      _scheduleRefresh(directory);
      // 전에 허용했으면 묻지 않고 가까운 곳부터 보여 준다.
      Timer.run(_showNearbyIfAllowed);
    }
    return HospitalSearchState(directory: directory);
  }

  /// 가까운 병원을 찾는다. 필요하면 위치 권한을 묻는다.
  Future<void> showNearby() async {
    final before = _disposed ? null : state.valueOrNull;
    if (before == null || before.locating) return;
    final turn = ++_turn;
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
    final stillWanted = turn == _turn;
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
    HospitalDirectory? directory;
    try {
      directory = await _repo.fetchAll();
    } catch (_) {
      // 아래에서 상태를 다시 내보내 지난 진료 상태가 '시간 확인 필요'로 바뀌게 한다.
    }
    final current = state.valueOrNull;
    if (_disposed || current == null) return false;
    state = AsyncData(current._copyWith(directory: directory));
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
    } on ApiException catch (e) {
      return e.statusCode == 429
          ? HospitalReportOutcome.dailyLimit
          : HospitalReportOutcome.failed;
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
