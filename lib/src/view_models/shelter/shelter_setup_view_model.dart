import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../models/pet.dart';
import '../../models/shelter.dart';
import '../../models/weight_history.dart';
import '../../providers/repository_providers.dart';
import '../../providers/service_providers.dart';
import '../../repositories/shelter_repository.dart';
import '../../services/shelter/shelter_link.dart';
import '../pet/pet_list_view_model.dart';
import 'shelter_readings_view_model.dart';
import 'shelters_view_model.dart';

enum ShelterSetupStep {
  prepare,
  search,
  notFound,
  found,
  wifi,
  wifiPassword,
  install,
  zero,
  zeroDone,
  birds,
  done,
}

enum ShelterSetupError {
  /// 다른 계정에 등록된 쉼터
  taken,
  connect,
  wifi,
  wifiPassword,

  /// 영점을 맞추는데 안에 무언가 있다
  notEmpty,
  zero,
  birds,
}

/// 새 고르기 한 줄. [lastWeight]는 기록이 없으면 null이다.
typedef ShelterBirdOption = ({Pet pet, double? lastWeight});

@immutable
class ShelterSetupState {
  const ShelterSetupState({
    required this.usesWifi,
    this.step = ShelterSetupStep.prepare,
    this.single = false,
    this.busy = false,
    this.error,
    this.nearby = const [],
    this.networks,
    this.network,
    this.zeroGrams,
    this.birds,
    this.selectedPetIds = const {},
  });

  final bool usesWifi;
  final ShelterSetupStep step;

  /// 기기 화면에서 영점이나 새 고르기만 열었다. 앞뒤 단계가 없다.
  final bool single;

  /// 기기나 서버의 답을 기다리는 중이다.
  final bool busy;
  final ShelterSetupError? error;
  final List<NearbyShelter> nearby;

  /// 아직 찾는 중이면 null.
  final List<WifiNetwork>? networks;

  /// 비밀번호를 입력할 와이파이. 비밀번호는 상태에 두지 않는다.
  final WifiNetwork? network;
  final double? zeroGrams;

  /// 아직 읽는 중이면 null.
  final List<ShelterBirdOption>? birds;
  final Set<String> selectedPetIds;

  /// 머리에 보이는 전체 단계 수.
  int get totalSteps => usesWifi ? 6 : 5;

  /// 머리에 보이는 지금 단계. 끝난 화면과 한 단계만 연 화면에는 없다.
  int? get stepNumber {
    if (single) return null;
    final afterWifi = usesWifi ? 1 : 0;
    return switch (step) {
      ShelterSetupStep.prepare => 1,
      ShelterSetupStep.search ||
      ShelterSetupStep.notFound ||
      ShelterSetupStep.found => 2,
      ShelterSetupStep.wifi || ShelterSetupStep.wifiPassword => 3,
      ShelterSetupStep.install => 3 + afterWifi,
      ShelterSetupStep.zero || ShelterSetupStep.zeroDone => 4 + afterWifi,
      ShelterSetupStep.birds => 5 + afterWifi,
      ShelterSetupStep.done => null,
    };
  }

  ShelterSetupState copyWith({
    ShelterSetupStep? step,
    bool? single,
    bool busy = false,
    ShelterSetupError? error,
    List<NearbyShelter>? nearby,
    List<WifiNetwork>? Function()? networks,
    WifiNetwork? network,
    double? zeroGrams,
    List<ShelterBirdOption>? Function()? birds,
    Set<String>? selectedPetIds,
  }) => ShelterSetupState(
    usesWifi: usesWifi,
    step: step ?? this.step,
    single: single ?? this.single,
    busy: busy,
    error: error,
    nearby: nearby ?? this.nearby,
    networks: networks == null ? this.networks : networks(),
    network: network ?? this.network,
    zeroGrams: zeroGrams ?? this.zeroGrams,
    birds: birds == null ? this.birds : birds(),
    selectedPetIds: selectedPetIds ?? this.selectedPetIds,
  );
}

/// 쉼터 연결 흐름 (Figma D1~D8).
///
/// 상태를 바꿀 때마다 [ShelterSetupState.busy]와 [ShelterSetupState.error]는 지워진다.
class ShelterSetupViewModel extends AutoDisposeNotifier<ShelterSetupState> {
  ShelterLink get _link => ref.read(shelterLinkProvider);
  ShelterRepository get _repo => ref.read(shelterRepositoryProvider);

  NearbyShelter? _device;
  Shelter? _shelter;

  /// 뒤로 가거나 화면을 닫으면 오르고, 그 전에 시작한 일의 결과는 버린다.
  int _turn = 0;

  @override
  ShelterSetupState build() {
    ref.onDispose(() {
      _turn++;
      final device = _device;
      if (device != null) unawaited(device.close().catchError((_) {}));
    });
    return ShelterSetupState(usesWifi: _link.usesWifi);
  }

  /// [work]를 기다린다. 그사이 화면이 바뀌었으면 null이고 상태를 건드리면 안 된다.
  /// 실패하면 [onError]로 까닭을 정한다. 예외는 남기지 않는다(비밀번호가 섞일 수 있다).
  Future<(T,)?> _await<T>(
    Future<T> Function() work,
    ShelterSetupError Function(Object error) onError,
  ) async {
    final turn = ++_turn;
    try {
      final value = await work();
      return turn == _turn ? (value,) : null;
    } catch (e) {
      if (turn == _turn) state = state.copyWith(error: onError(e));
      return null;
    }
  }

  // ── 연결한 쉼터에서 한 단계만 (D10) ─────────────────────────────────────

  Future<void> openBirds(Shelter shelter) {
    _shelter = shelter;
    state = state.copyWith(single: true);
    return loadBirds();
  }

  Future<void> openZero(Shelter shelter) {
    _shelter = shelter;
    state = state.copyWith(single: true);
    return setZero();
  }

  /// 영점을 맞출 기기. 한 단계만 열었으면 가까이에서 그 쉼터를 찾는다.
  Future<NearbyShelter> _nearby() async => _device ??= (await _link.scan())
      .firstWhere((device) => device.serial == _shelter!.serial);

  // ── 찾기 (D1~D3) ───────────────────────────────────────────────────

  Future<void> search() async {
    state = state.copyWith(step: ShelterSetupStep.search, nearby: const []);
    final turn = ++_turn;
    var found = const <NearbyShelter>[];
    try {
      found = await _link.scan();
    } catch (_) {
      // 못 찾은 것과 할 일이 같다.
    }
    if (turn != _turn) return;
    state = state.copyWith(
      step: found.isEmpty ? ShelterSetupStep.notFound : ShelterSetupStep.found,
      nearby: found,
    );
  }

  void giveUpSearch() {
    _turn++;
    state = state.copyWith(step: ShelterSetupStep.notFound);
  }

  /// 고른 쉼터를 내 계정에 등록한다.
  Future<void> connect(NearbyShelter device) async {
    if (state.busy) return;
    state = state.copyWith(busy: true);
    _device = device;
    final result = await _await(
      () => _repo.register(device),
      (e) => e is ShelterTakenException
          ? ShelterSetupError.taken
          : ShelterSetupError.connect,
    );
    if (result == null) return;
    _shelter = result.$1;
    ref.invalidate(sheltersViewModelProvider);
    if (state.usesWifi) {
      await loadNetworks();
    } else {
      state = state.copyWith(step: ShelterSetupStep.install);
    }
  }

  // ── 와이파이 (D4). 쓰지 않는 방식으로 정해지면 이 절과 wifi_steps.dart를 지운다 ──────

  Future<void> loadNetworks() async {
    state = state.copyWith(step: ShelterSetupStep.wifi, networks: () => null);
    final result = await _await(
      _device!.scanWifi,
      (_) => ShelterSetupError.wifi,
    );
    if (result != null) state = state.copyWith(networks: () => result.$1);
  }

  void chooseNetwork(WifiNetwork network) {
    if (!network.supported) return;
    state = state.copyWith(
      step: ShelterSetupStep.wifiPassword,
      network: network,
    );
  }

  /// [password]는 기기에 바로 넘기고 상태, 기록, 서버 어디에도 남기지 않는다.
  Future<void> joinWifi(String password) async {
    if (state.busy) return;
    state = state.copyWith(busy: true);
    final result = await _await(
      () => _device!.joinWifi(state.network!.name, password),
      (e) => e is WifiPasswordException
          ? ShelterSetupError.wifiPassword
          : ShelterSetupError.wifi,
    );
    if (result != null) {
      state = state.copyWith(step: ShelterSetupStep.install);
    }
  }

  // ── 설치와 영점 (D5~D6) ──────────────────────────────────────────────

  Future<void> setZero() async {
    state = state.copyWith(step: ShelterSetupStep.zero, busy: true);
    final result = await _await(
      () async => (await _nearby()).setZero(),
      (e) => e is ShelterNotEmptyException
          ? ShelterSetupError.notEmpty
          : ShelterSetupError.zero,
    );
    if (result != null) {
      state = state.copyWith(
        step: ShelterSetupStep.zeroDone,
        zeroGrams: result.$1,
      );
    }
  }

  // ── 새 고르기 (D7) ───────────────────────────────────────────────────

  Future<void> loadBirds() async {
    // 뒤로 갔다 다시 오면 방금 고른 것을 지킨다.
    final before =
        state.birds == null ? _shelter!.petIds.toSet() : state.selectedPetIds;
    state = state.copyWith(step: ShelterSetupStep.birds, birds: () => null);
    final result = await _await(() async {
      final pets = await ref.read(petListViewModelProvider.future);
      return Future.wait([
        for (final pet in pets)
          _lastWeight(pet.id).then((w) => (pet: pet, lastWeight: w)),
      ]);
    }, (_) => ShelterSetupError.birds);
    if (result == null) return;
    final birds = result.$1;
    final ids = {for (final bird in birds) bird.pet.id};
    // 다시 연결하는 쉼터면 쓰던 새를, 한 마리뿐이면 그 새를 미리 골라 둔다.
    final chosen = before.intersection(ids);
    state = state.copyWith(
      birds: () => birds,
      selectedPetIds: chosen.isEmpty && ids.length == 1 ? ids : chosen,
    );
  }

  Future<double?> _lastWeight(String petId) async {
    final weights = ref.read(weightRepositoryProvider);
    try {
      var records = await weights.fetchLocal(petId: petId);
      if (records.isEmpty) records = await weights.fetchAll(petId: petId);
      final history = WeightHistory(records);
      final now = DateTime.now();
      return (history.on(now) ?? history.before(now))?.weight;
    } catch (_) {
      return null;
    }
  }

  void toggleBird(String petId) {
    if (state.busy) return;
    final selected = {...state.selectedPetIds};
    if (!selected.remove(petId)) selected.add(petId);
    state = state.copyWith(selectedPetIds: selected);
  }

  /// 저장했으면 true. 한 단계만 열었으면 부른 쪽이 화면을 닫는다.
  Future<bool> saveBirds() async {
    if (state.busy || state.selectedPetIds.isEmpty) return false;
    state = state.copyWith(busy: true);
    final result = await _await(
      () => _repo.setBirds(_shelter!.id, state.selectedPetIds.toList()),
      (_) => ShelterSetupError.birds,
    );
    if (result == null) return false;
    _shelter = result.$1;
    ref.invalidate(sheltersViewModelProvider);
    ref.invalidate(shelterQuestionsProvider);
    state = state.copyWith(step: state.single ? null : ShelterSetupStep.done);
    return true;
  }

  /// 앞 단계로 간다. 첫 단계나 마지막 화면이면 false이고, 부른 쪽이 화면을 닫는다.
  bool back() {
    // 서버에 저장하는 중이면 결과를 버리지 않게 기다린다.
    final saving =
        state.busy &&
        (state.step == ShelterSetupStep.found ||
            state.step == ShelterSetupStep.birds);
    if (saving) return true;
    if (state.single) return false;
    final previous = switch (state.step) {
      ShelterSetupStep.prepare || ShelterSetupStep.done => null,
      ShelterSetupStep.search ||
      ShelterSetupStep.notFound ||
      ShelterSetupStep.found => ShelterSetupStep.prepare,
      ShelterSetupStep.wifi => ShelterSetupStep.found,
      ShelterSetupStep.wifiPassword => ShelterSetupStep.wifi,
      ShelterSetupStep.install =>
        state.usesWifi ? ShelterSetupStep.wifi : ShelterSetupStep.found,
      ShelterSetupStep.zero ||
      ShelterSetupStep.zeroDone => ShelterSetupStep.install,
      ShelterSetupStep.birds => ShelterSetupStep.zeroDone,
    };
    if (previous == null) return false;
    _turn++;
    state = state.copyWith(step: previous);
    return true;
  }
}

final shelterSetupViewModelProvider =
    NotifierProvider.autoDispose<ShelterSetupViewModel, ShelterSetupState>(
      ShelterSetupViewModel.new,
    );
