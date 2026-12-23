import 'dart:async';

import 'package:flutter/widgets.dart';

import 'analytics_service.dart';

/// 버튼을 누른 것을 남긴다. 화면 이름은 [context]가 놓인 라우트의 이름이다.
///
/// 목적이 같으면 개편 전 앱과 같은 [buttonId]를 쓴다. 바꾸면 전후 비교가 끊긴다.
void logButtonTap(BuildContext context, String buttonId, {bool? locked}) {
  unawaited(
    AnalyticsService.instance.logButtonTap(
      buttonId,
      screen: ModalRoute.of(context)?.settings.name ?? 'unknown',
      locked: locked,
    ),
  );
}
