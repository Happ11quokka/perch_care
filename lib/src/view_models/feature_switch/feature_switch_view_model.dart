import 'dart:async';

import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../models/app_feature.dart';
import '../../providers/repository_providers.dart';
import '../base/async_view_model.dart';

/// 켜진 기능의 집합.
///
/// 저장된 마지막 값을 바로 내주고, 서버 값은 뒤에서 받아 바꾼다. 앱으로 돌아올 때마다
/// 다시 받는다. 받지 못하면 갖고 있던 값을 그대로 쓴다.
class FeatureSwitchViewModel extends AsyncViewModel<Set<AppFeature>> {
  @override
  Future<Set<AppFeature>> build() async {
    final repo = ref.read(featureSwitchRepositoryProvider);

    // 사용자가 바뀌면 이 build는 끝난다. 늦게 온 이전 사용자의 응답은 버린다.
    var active = true;
    Future<void> refresh() async {
      try {
        final fresh = await repo.fetch();
        if (active) state = AsyncData(fresh);
      } catch (e) {
        debugPrint('[FeatureSwitch] refresh failed: $e');
      }
    }

    final userChanges = repo.userChanges..addListener(ref.invalidateSelf);
    final lifecycle = AppLifecycleListener(onResume: refresh);
    ref.onDispose(() {
      active = false;
      userChanges.removeListener(ref.invalidateSelf);
      lifecycle.dispose();
    });

    var lastKnown = const <AppFeature>{};
    try {
      lastKnown = await repo.lastKnown();
    } catch (e) {
      debugPrint('[FeatureSwitch] cache read failed: $e');
    }
    // 저장된 값이 먼저 상태가 된 뒤에 서버 값이 덮도록 다음 이벤트에서 시작한다.
    if (active) Timer.run(refresh);
    return lastKnown;
  }
}

final featureSwitchViewModelProvider =
    AsyncNotifierProvider<FeatureSwitchViewModel, Set<AppFeature>>(
  FeatureSwitchViewModel.new,
);

/// 진입점에서 쓴다: `if (ref.watch(featureEnabledProvider(AppFeature.shelter))) ...`
///
/// 값을 읽는 동안은 꺼짐이다(사용자가 바뀐 직후 이전 사용자의 값을 쓰지 않는다).
final featureEnabledProvider = Provider.family<bool, AppFeature>((ref, feature) {
  final switches = ref.watch(featureSwitchViewModelProvider);
  return !switches.isLoading && (switches.valueOrNull?.contains(feature) ?? false);
});
