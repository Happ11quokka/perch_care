import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../app_tab.dart';
import '../bird_navigation.dart';

/// 새의 그래프를 여는 주소. 주간 요약 알림이 쓴다. [birdId]가 없으면 보고 있는 새다.
String birdGraphPath([String? birdId]) => Uri(
  path: '${AppTab.records.path}/graph',
  queryParameters: birdId == null ? null : {'bird': birdId},
).toString();

/// 그래프는 기록 탭의 날짜 상세 안에 있어 화면이 따로 없다. 기록 탭으로 보내고 거기서
/// 펼친다.
final List<RouteBase> graphRoutes = [
  GoRoute(
    path: 'graph',
    redirect: (context, state) {
      unawaited(requestBirdGraph(
        ProviderScope.containerOf(context, listen: false),
        state.uri.queryParameters['bird'],
      ));
      return AppTab.records.path;
    },
  ),
];
