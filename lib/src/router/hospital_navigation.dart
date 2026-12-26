import 'package:flutter/widgets.dart';
import 'package:go_router/go_router.dart';

import '../services/analytics/button_tap.dart';
import 'routes/hospital_routes.dart';

/// 병원 찾기를 지금 화면 위에 연다. 어느 탭에서 불러도 되고 닫으면 돌아온다.
///
/// [emergency]면 응급 필터를 켜고 연다. "위급해요" 버튼은 이것 대신
/// `showEmergencySheet`를 부른다.
Future<void> openHospitalSearch(
  BuildContext context, {
  bool emergency = false,
}) {
  logButtonTap(context, 'hospital_find');
  return context.pushNamed<void>(
    hospitalSearchRouteName,
    queryParameters: {if (emergency) 'emergency': 'true'},
  );
}

Future<void> openHospitalDetail(BuildContext context, String hospitalId) =>
    context.pushNamed<void>(
      hospitalDetailRouteName,
      pathParameters: {'hospitalId': hospitalId},
    );
