import 'package:go_router/go_router.dart';
import '../../screens/food/food_label_screen.dart';
import '../../screens/food/food_manual_entry_screen.dart';
import '../../screens/food/food_record_screen.dart';
import '../route_helpers.dart';
import '../route_names.dart';

/// 사료 등록. 닫힐 때 등록한 `RegisteredFood`를 돌려준다.
const String foodRegisterRoute = 'foodRegister';

/// 성분표를 찍지 않고 직접 적는 화면. 사료 등록 안에서만 연다.
const String foodManualRoute = 'foodManual';

/// 사료 등록과 하루치 기록.
final List<RouteBase> foodRoutes = [
  GoRoute(
    path: 'food/new',
    name: foodRegisterRoute,
    parentNavigatorKey: rootNavigatorKey,
    builder: (context, state) => const FoodLabelScreen(),
    routes: [
      GoRoute(
        path: 'manual',
        name: foodManualRoute,
        parentNavigatorKey: rootNavigatorKey,
        builder: (context, state) => const FoodManualEntryScreen(),
      ),
    ],
  ),
  // 개편 전 화면. 지난 사료 기록은 #17이 옮기기 전까지 여기서 본다. #44가 정리한다.
  GoRoute(
    path: 'food/record',
    name: RouteNames.foodRecord,
    builder: (context, state) => const FoodRecordScreen(),
  ),
];
