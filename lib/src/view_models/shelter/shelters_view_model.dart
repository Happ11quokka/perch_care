import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../models/app_feature.dart';
import '../../models/shelter.dart';
import '../../models/shelter_reading.dart';
import '../../models/weight_history.dart';
import '../../models/weight_record.dart';
import '../../providers/repository_providers.dart';
import '../feature_switch/feature_switch_view_model.dart';
import '../records/records_home_view_model.dart';
import 'shelter_readings_view_model.dart';

/// 내 쉼터. 스위치가 꺼져 있으면 서버에 묻지 않고 빈 목록이다.
class SheltersViewModel extends AutoDisposeAsyncNotifier<List<Shelter>> {
  @override
  Future<List<Shelter>> build() async {
    // 스위치는 사용자가 바뀌거나 앱으로 돌아올 때 새로 읽힌다. 그때 함께 다시 받는다.
    final enabled = await ref.watch(featureSwitchViewModelProvider.future);
    if (!enabled.contains(AppFeature.shelter)) return const [];
    return ref.read(shelterRepositoryProvider).getMine();
  }

  /// 실패하면 예외가 나고 전 상태가 남는다.
  Future<void> setAlerts(String shelterId, bool enabled) async {
    final changed = await ref
        .read(shelterRepositoryProvider)
        .setAlerts(shelterId, enabled);
    state = AsyncData([
      for (final shelter in state.valueOrNull ?? const <Shelter>[])
        shelter.id == shelterId ? changed : shelter,
    ]);
  }

  /// 연결을 끊는다. 실패하면 예외가 나고 전 상태가 남는다.
  Future<void> unlink(String shelterId) async {
    await ref.read(shelterRepositoryProvider).unlink(shelterId);
    ref.invalidate(shelterQuestionsProvider);
    ref.invalidate(shelterReadingsProvider);
    state = AsyncData([
      for (final shelter in state.valueOrNull ?? const <Shelter>[])
        if (shelter.id != shelterId) shelter,
    ]);
  }
}

final sheltersViewModelProvider =
    AsyncNotifierProvider.autoDispose<SheltersViewModel, List<Shelter>>(
      SheltersViewModel.new,
    );

/// 기록 탭의 쉼터 안내 한 줄 (Figma "DeviceHint").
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

/// 어느 새인지 물어본다. 묶음이 여럿이면 가장 최근 것이다.
class ShelterQuestionHint extends ShelterHint {
  const ShelterQuestionHint(this.question);

  final ShelterQuestion question;
}

class ShelterLowBatteryHint extends ShelterHint {
  const ShelterLowBatteryHint(this.shelter);

  final Shelter shelter;
}

class ShelterDisconnectedHint extends ShelterHint {
  const ShelterDisconnectedHint(this.shelter);

  final Shelter shelter;
}

/// 지금 보는 새의 안내. 보호자가 할 일이 있는 것을 먼저 보여 준다. 보여 줄 것이
/// 없으면 null.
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
  final used = shelters.where((s) => s.petIds.contains(pet.id));
  if (used.isEmpty) return null;

  final question = ref
      .watch(shelterQuestionsProvider)
      .valueOrNull
      ?.where((q) => used.any((s) => s.id == q.shelterId))
      .firstOrNull;
  if (question != null) return ShelterQuestionHint(question);
  // 끊긴 기기가 마지막에 알린 배터리는 지금 값이 아니다.
  final disconnected = used.where((s) => !s.connected).firstOrNull;
  if (disconnected != null) return ShelterDisconnectedHint(disconnected);
  final low = used.where((s) => s.lowBattery).firstOrNull;
  if (low != null) return ShelterLowBatteryHint(low);

  final now = DateTime.now();
  final measured = WeightHistory([
    for (final r in home!.weights.records)
      if (r.source == 'shelter') r,
  ]).on(now);
  return measured == null
      ? const ShelterNotYetHint()
      : ShelterMeasuredHint(measured);
});
