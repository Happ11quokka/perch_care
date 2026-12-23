import 'package:flutter/widgets.dart';
import 'package:go_router/go_router.dart';

import '../services/analytics/button_tap.dart';
import 'route_names.dart';

/// 병원 방문 요약을 연다. 지금 화면 위에 쌓이고 닫으면 돌아온다.
///
/// [petId]를 알면 그 새만 보여 준다. 없으면 활성 새로 열고, 여러 마리면 화면에서
/// 고른다.
Future<void> openVisitSummary(BuildContext context, {String? petId}) {
  logButtonTap(context, 'vet_summary_open');
  return context.pushNamed<void>(
    RouteNames.vetSummary,
    queryParameters: {'petId': ?petId},
  );
}
