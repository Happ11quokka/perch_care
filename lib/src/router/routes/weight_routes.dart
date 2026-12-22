import 'package:go_router/go_router.dart';

import '../../screens/weight/weight_add_screen.dart';
import '../../screens/weight/weight_detail_screen.dart';
import '../../screens/weight/weight_record_screen.dart';
import '../route_names.dart';

/// 체중 기록과 지난 기록.
final List<RouteBase> weightRoutes = [
  GoRoute(
    path: 'weight-detail',
    name: RouteNames.weightDetail,
    builder: (context, state) => WeightDetailScreen(
      initialDate: DateTime.tryParse(state.uri.queryParameters['date'] ?? ''),
    ),
    routes: [
      GoRoute(
        path: 'record',
        name: RouteNames.weightRecord,
        builder: (context, state) => const WeightRecordScreen(),
      ),
      GoRoute(
        path: 'add/today',
        name: RouteNames.weightAddToday,
        builder: (context, state) => WeightAddScreen(date: DateTime.now()),
      ),
      GoRoute(
        path: 'add/:date',
        name: RouteNames.weightAdd,
        builder: (context, state) {
          final dateStr = state.pathParameters['date'];
          DateTime date;
          try {
            date = DateTime.parse(dateStr ?? '');
          } catch (_) {
            date = DateTime.now();
          }
          return WeightAddScreen(date: date);
        },
      ),
    ],
  ),
];
