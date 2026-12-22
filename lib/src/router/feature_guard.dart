import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../models/app_feature.dart';
import '../view_models/feature_switch/feature_switch_view_model.dart';
import 'route_paths.dart';

/// 꺼진 기능의 화면 주소를 홈으로 돌려보낸다. 하위 라우트에도 함께 적용된다.
///
/// ```dart
/// GoRoute(path: 'shelter', redirect: featureGuard(AppFeature.shelter), ...)
/// ```
GoRouterRedirect featureGuard(AppFeature feature) => (context, state) async {
      final container = ProviderScope.containerOf(context, listen: false);
      final enabled =
          await container.read(featureSwitchViewModelProvider.future);
      return enabled.contains(feature) ? null : RoutePaths.home;
    };
