import 'package:flutter/widgets.dart';
import 'package:go_router/go_router.dart';

import 'routes/hospital_routes.dart';

/// 병원 찾기를 지금 화면 위에 연다. 어느 탭에서 불러도 되고 닫으면 돌아온다.
Future<void> openHospitalSearch(BuildContext context) =>
    context.pushNamed<void>(hospitalSearchRouteName);

Future<void> openHospitalDetail(BuildContext context, String hospitalId) =>
    context.pushNamed<void>(
      hospitalDetailRouteName,
      pathParameters: {'hospitalId': hospitalId},
    );
