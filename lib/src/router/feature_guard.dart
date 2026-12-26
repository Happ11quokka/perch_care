import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../models/app_feature.dart';
import '../view_models/feature_switch/feature_switch_view_model.dart';
import 'app_tab.dart';
import 'route_helpers.dart';

/// 꺼진 기능의 화면 주소를 시작 탭으로 돌려보낸다. 하위 라우트에도 함께 적용된다.
///
/// ```dart
/// GoRoute(path: 'shelter', redirect: featureGuard(AppFeature.shelter), ...)
/// ```
GoRouterRedirect featureGuard(AppFeature feature) => (context, state) async {
      final container = ProviderScope.containerOf(context, listen: false);
      final enabled =
          await container.read(featureSwitchViewModelProvider.future);
      if (enabled.contains(feature)) return null;

      // push로 열었으면 돌려보낸 주소가 지금 탭 위에 쌓인다. 쌓인 화면을 걷어 내고
      // 시작 탭으로 옮긴다. go로 열었으면 이미 시작 탭이라 달라지는 것이 없다.
      WidgetsBinding.instance.addPostFrameCallback((_) {
        final root = rootNavigatorKey.currentContext;
        if (root != null) GoRouter.of(root).go(AppTab.start.path);
      });
      return AppTab.start.path;
    };
