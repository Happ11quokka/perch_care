import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../providers/repository_providers.dart';
import '../../repositories/map_repository.dart';

enum HospitalMapStatus {
  /// 목록을 보고 있다.
  closed,
  opening,
  shown,

  /// 지도를 열었지만 아직 다 나오지 않았다. 인터넷이 느리거나 끊겼다.
  slow,

  /// 지도를 쓸 수 없어 목록으로 돌아왔다.
  unavailable;

  bool get onMap => switch (this) {
        opening || shown || slow => true,
        closed || unavailable => false,
      };
}

/// 병원을 지도로 볼지 목록으로 볼지. 사용자가 지도를 열기 전에는 지도 회사와 통신하지 않는다.
class HospitalMapViewModel extends AutoDisposeNotifier<HospitalMapStatus> {
  static const _patience = Duration(seconds: 10);

  /// 지도를 열거나 닫을 때마다 오른다. 그 전에 부탁한 일의 답은 버린다.
  int _turn = 0;
  Timer? _waiting;

  @override
  HospitalMapStatus build() {
    ref.onDispose(() {
      _turn++;
      _waiting?.cancel();
    });
    return HospitalMapStatus.closed;
  }

  Future<void> open() async {
    if (state.onMap) return;
    final turn = ++_turn;
    state = HospitalMapStatus.opening;
    void refused() {
      if (turn == _turn) _leave(HospitalMapStatus.unavailable);
    }

    try {
      await ref.read(mapRepositoryProvider).start(onRefused: refused);
    } on MapUnavailableException {
      return refused();
    }
    if (turn != _turn) return;
    state = HospitalMapStatus.shown;
    _waiting = Timer(_patience, () => state = HospitalMapStatus.slow);
  }

  void close() => _leave(HospitalMapStatus.closed);

  /// 지도가 다 나왔다.
  void loaded() {
    _waiting?.cancel();
    if (state == HospitalMapStatus.slow) state = HospitalMapStatus.shown;
  }

  void _leave(HospitalMapStatus next) {
    _turn++;
    _waiting?.cancel();
    state = next;
  }
}

final hospitalMapViewModelProvider =
    NotifierProvider.autoDispose<HospitalMapViewModel, HospitalMapStatus>(
  HospitalMapViewModel.new,
);
