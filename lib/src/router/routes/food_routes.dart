import 'package:go_router/go_router.dart';
import '../../screens/food/food_record_screen.dart';
import '../route_names.dart';

/// 사료 기록.
final List<RouteBase> foodRoutes = [
  GoRoute(
    path: 'food/record',
    name: RouteNames.foodRecord,
    builder: (context, state) => const FoodRecordScreen(),
  ),
];
