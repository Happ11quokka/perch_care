import 'package:go_router/go_router.dart';
import '../../screens/food/food_label_screen.dart';
import '../../screens/food/food_manual_entry_screen.dart';
import '../route_helpers.dart';

/// 사료 등록. 닫힐 때 등록한 `RegisteredFood`를 돌려준다.
const String foodRegisterRoute = 'foodRegister';

/// 성분표를 찍지 않고 직접 적는 화면. 사료 등록 안에서만 연다.
const String foodManualRoute = 'foodManual';

/// 사료 등록.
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
];
