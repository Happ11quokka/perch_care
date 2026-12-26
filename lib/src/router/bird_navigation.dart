import 'dart:async';

import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../view_models/pet/active_pet_view_model.dart';
import '../view_models/pet/pet_list_view_model.dart';
import '../view_models/records/records_home_view_model.dart';
import 'route_names.dart';
import 'routes/bird_routes.dart';

/// 새 프로필을 연다. 지금 화면 위에 쌓이고, 앱이 보고 있는 새는 바뀌지 않는다.
Future<void> openBirdProfile(BuildContext context, String petId) => context
    .pushNamed<void>(BirdRouteNames.profile, pathParameters: {'id': petId});

/// 새의 지난 사진 결과를 연다. [checkId]를 주면 그 결과를 펼쳐 둔다.
Future<void> openBirdPhotos(
  BuildContext context,
  String petId, {
  String? checkId,
}) => context.pushNamed<void>(
  BirdRouteNames.photos,
  pathParameters: {'id': petId},
  queryParameters: {'open': ?checkId},
);

/// 새의 정보 수정을 연다.
Future<void> openBirdEdit(BuildContext context, String petId) =>
    context.pushNamed<void>(BirdRouteNames.edit, pathParameters: {'id': petId});

/// 기록 탭으로 간다. 기록 탭은 보고 있는 새를 보여 주므로 그 새를 [petId]로 바꾼다.
void openBirdRecords(BuildContext context, String petId) {
  final container = ProviderScope.containerOf(context, listen: false);
  unawaited(
    container.read(activePetViewModelProvider.notifier).switchPet(petId),
  );
  // 목록에 없는 새면 바로 바뀌지 않는다. 다른 새의 기록을 보이지 않는다.
  if (container.read(activePetViewModelProvider).valueOrNull?.id != petId) {
    return;
  }
  context.goNamed(RouteNames.records);
}

/// 기록 탭이 열리면 새의 그래프를 펼치게 한다. [petId]가 없거나 지운 새면 보고 있는 새다.
Future<void> requestBirdGraph(ProviderContainer container, String? petId) async {
  if (!container.read(petListViewModelProvider).hasValue ||
      !container.read(activePetViewModelProvider).hasValue) {
    // 로그인한 직후라 아직 새를 읽지 않았다.
    try {
      await container.read(petListViewModelProvider.future);
      await container.read(activePetViewModelProvider.future);
    } catch (_) {
      // 읽지 못한 까닭은 기록 탭이 보여 준다.
    }
  }
  final pets = container.read(petListViewModelProvider).valueOrNull ?? const [];
  if (petId != null && pets.any((pet) => pet.id == petId)) {
    unawaited(
      container.read(activePetViewModelProvider.notifier).switchPet(petId),
    );
  }
  final shown = container.read(activePetViewModelProvider).valueOrNull?.id;
  if (shown == null) return;
  container.read(recordsRequestProvider.notifier).state =
      (petId: shown, task: RecordsTask.graph, entryPoint: 'record_tab');
}
