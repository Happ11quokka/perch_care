import 'package:flutter/widgets.dart';
import 'package:go_router/go_router.dart';

import '../../models/pet.dart';
import 'bird_routes.dart';

/// Lopi 쉼터. 아직 화면이 없다.
final List<RouteBase> shelterRoutes = [];

/// 첫 새를 등록한 뒤 쉼터가 있다고 답했다. 연결을 마치거나 그만두면 첫 체중으로 간다.
///
/// 자리: 쉼터 연결 화면 D1(#42). 지금은 바로 첫 체중으로 간다. 쉼터 기능이 꺼져 있으면
/// 부르지 않는다.
void connectFirstShelter(BuildContext context, Pet bird) =>
    openFirstWeight(context, bird);
