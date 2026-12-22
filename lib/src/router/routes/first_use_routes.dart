import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../models/pet.dart';
import '../../screens/first_use/first_use_screen.dart';
import '../../screens/first_use/shelter_question_screen.dart';
import '../../view_models/first_use/first_use_view_model.dart';
import '../app_tab.dart';
import '../route_helpers.dart';

/// 첫 사용 흐름 중 새를 등록하기 전까지. 어느 단계를 보여 줄지는 화면이 정한다.
const firstUsePath = '/first-use';

/// 첫 새를 등록한 뒤의 쉼터 질문. `extra`로 등록한 [Pet]을 받는다.
const firstUseShelterPath = '/first-use/shelter';

/// 탭 바깥이라 하단 탭바가 없다. 로그인한 사용자만 연다.
final List<RouteBase> firstUseRoutes = [
  GoRoute(
    path: firstUsePath,
    // 할 단계가 없는 사용자는 들어오지 못한다.
    redirect: (context, state) {
      final step = ProviderScope.containerOf(context, listen: false)
          .read(firstUseViewModelProvider);
      return step?.isBeforeBird ?? false ? null : AppTab.start.path;
    },
    pageBuilder: (context, state) =>
        fadePage(context, state, const FirstUseScreen()),
  ),
  GoRoute(
    path: firstUseShelterPath,
    redirect: (context, state) =>
        state.extra is Pet ? null : AppTab.records.path,
    builder: (context, state) =>
        ShelterQuestionScreen(bird: state.extra as Pet),
  ),
];
