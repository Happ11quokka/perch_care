import 'package:go_router/go_router.dart';
import '../../screens/food/food_manual_entry_screen.dart';
import '../../screens/food/food_record_screen.dart';
import '../route_helpers.dart';
import '../route_names.dart';

/// 사료 등록. 닫힐 때 등록한 `RegisteredFood`를 돌려준다.
const String foodRegisterRoute = 'foodRegister';

/// 사료 등록과 하루치 기록.
final List<RouteBase> foodRoutes = [
  // 자리: 성분표 찍기 안내(FD1, #13)가 이 이름을 받고 직접 입력은 그 아래로 간다.
  GoRoute(
    path: 'food/new',
    name: foodRegisterRoute,
    parentNavigatorKey: rootNavigatorKey,
    builder: (context, state) => const FoodManualEntryScreen(),
  ),
  // 개편 전 화면. 지난 사료 기록은 #17이 옮기기 전까지 여기서 본다. #44가 정리한다.
  GoRoute(
    path: 'food/record',
    name: RouteNames.foodRecord,
    builder: (context, state) => const FoodRecordScreen(),
  ),
];
