import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../models/app_feature.dart';
import '../../models/shelter_reading.dart';
import '../../providers/repository_providers.dart';
import '../angbaksa/bird_today_view_model.dart';
import '../feature_switch/feature_switch_view_model.dart';
import '../health_state/health_state_view_model.dart';
import '../records/records_home_view_model.dart';
import '../streak/streak_view_model.dart';
import '../weight/weight_detail_view_model.dart';
import 'shelters_view_model.dart';

/// 어느 새인지 물어볼 측정. 스위치가 꺼져 있으면 서버에 묻지 않고 빈 목록이다.
final shelterQuestionsProvider =
    FutureProvider.autoDispose<List<ShelterQuestion>>((ref) async {
      final enabled = await ref.watch(featureSwitchViewModelProvider.future);
      if (!enabled.contains(AppFeature.shelter)) return const [];
      return ref.read(shelterRepositoryProvider).getQuestions();
    });

/// 내 쉼터가 잰 값. 뺀 측정도 들어 있다. 지금 연결된 쉼터의 것만 온다.
final shelterReadingsProvider =
    FutureProvider.autoDispose<List<ShelterReading>>((ref) async {
      final enabled = await ref.watch(featureSwitchViewModelProvider.future);
      if (!enabled.contains(AppFeature.shelter)) return const [];
      return ref.read(shelterRepositoryProvider).getReadings();
    });

/// 쉼터 측정의 새를 정하고, 옮기고, 빼고, 다시 넣는다.
///
/// 온라인에서만 된다. 실패하면 예외가 나고 아무것도 바뀌지 않는다. 그사이 다른 기기에서
/// 먼저 바꿔 그대로 둔 측정이 있으면 false다.
class ShelterReadingsViewModel extends Notifier<void> {
  @override
  void build() {}

  /// [petId]가 null이면 어느 새도 아니다.
  Future<bool> answer(List<String> readingIds, String? petId) =>
      _setBird(readingIds, from: null, to: petId);

  Future<bool> move(String readingId, {required String from, required String to}) =>
      _setBird([readingId], from: from, to: to);

  Future<bool> exclude(ShelterReading reading) =>
      _setBird([reading.id], from: reading.petId, to: null);

  Future<void> restore(ShelterReading reading) async {
    await ref.read(shelterRepositoryProvider).restoreReading(reading.id);
    await _refresh({?reading.petId});
  }

  Future<bool> _setBird(
    List<String> ids, {
    required String? from,
    required String? to,
  }) async {
    final applied = await ref
        .read(shelterRepositoryProvider)
        .setReadingBird(ids, from: from, to: to);
    await _refresh({?from, ?to});
    return applied;
  }

  /// 서버가 대표값을 다시 골랐다. 두 새의 체중을 모두 받아 두어야 어느 새를 보든 맞다.
  Future<void> _refresh(Set<String> petIds) async {
    final weights = ref.read(weightRepositoryProvider);
    await Future.wait([
      for (final petId in petIds)
        weights.fetchAll(petId: petId).then<void>(
          (_) {},
          // 이미 바뀐 뒤라 실패라고 하지 않는다. 다음에 새로 고칠 때 맞는다.
          onError: (Object e) {
            if (kDebugMode) debugPrint('[Shelter] refresh failed: $e');
          },
        ),
    ]);
    ref.invalidate(recordsHomeViewModelProvider);
    ref.invalidate(weightDetailViewModelProvider);
    ref.invalidate(birdTodayViewModelProvider);
    ref.invalidate(sheltersViewModelProvider);
    ref.invalidate(shelterQuestionsProvider);
    ref.invalidate(shelterReadingsProvider);
    unawaited(ref.read(healthStateViewModelProvider.notifier).recordsChanged());
    unawaited(ref.read(streakViewModelProvider.notifier).refresh());
  }
}

final shelterReadingsViewModelProvider =
    NotifierProvider<ShelterReadingsViewModel, void>(
      ShelterReadingsViewModel.new,
    );
