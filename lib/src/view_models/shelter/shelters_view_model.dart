import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../models/app_feature.dart';
import '../../models/shelter.dart';
import '../../models/weight_history.dart';
import '../../models/weight_record.dart';
import '../../providers/repository_providers.dart';
import '../feature_switch/feature_switch_view_model.dart';
import '../records/records_home_view_model.dart';

/// 내 쉼터. 스위치가 꺼져 있으면 서버에 묻지 않고 빈 목록이다.
class SheltersViewModel extends AutoDisposeAsyncNotifier<List<Shelter>> {
  @override
  Future<List<Shelter>> build() async {
    // 스위치는 사용자가 바뀌거나 앱으로 돌아올 때 새로 읽힌다. 그때 함께 다시 받는다.
    final enabled = await ref.watch(featureSwitchViewModelProvider.future);
    if (!enabled.contains(AppFeature.shelter)) return const [];
    return ref.read(shelterRepositoryProvider).getMine();
  }
}

final sheltersViewModelProvider =
    AsyncNotifierProvider.autoDispose<SheltersViewModel, List<Shelter>>(
      SheltersViewModel.new,
    );

/// 기록 탭의 쉼터 안내 한 줄 (Figma "DeviceHint").
///
/// 물어보기, 충전, 끊김은 #43이 더한다.
sealed class ShelterHint {
  const ShelterHint();
}

/// 쉼터가 없는 사람에게 소개한다.
class ShelterIntroHint extends ShelterHint {
  const ShelterIntroHint();
}

/// 오늘 쉼터가 가장 먼저 잰 값.
class ShelterMeasuredHint extends ShelterHint {
  const ShelterMeasuredHint(this.record);

  final WeightRecord record;
}

/// 쉼터를 쓰는 새인데 오늘은 아직 재지 않았다.
class ShelterNotYetHint extends ShelterHint {
  const ShelterNotYetHint();
}

/// 지금 보는 새의 안내. 보여 줄 것이 없으면 null.
///
/// 소개는 방금 손으로 체중을 저장했을 때만([justRecorded]) 보여 준다.
final shelterHintProvider = Provider.autoDispose.family<ShelterHint?, bool>((
  ref,
  justRecorded,
) {
  if (!ref.watch(featureEnabledProvider(AppFeature.shelter))) return null;
  final shelters = ref.watch(sheltersViewModelProvider).valueOrNull;
  final home = ref.watch(recordsHomeViewModelProvider).valueOrNull;
  final pet = home?.pet;
  if (shelters == null || pet == null) return null;
  if (shelters.isEmpty) return justRecorded ? const ShelterIntroHint() : null;
  if (!shelters.any((s) => s.petIds.contains(pet.id))) return null;

  final now = DateTime.now();
  final measured = WeightHistory([
    for (final r in home!.weights.records)
      if (r.source == 'shelter') r,
  ]).on(now);
  return measured == null
      ? const ShelterNotYetHint()
      : ShelterMeasuredHint(measured);
});
