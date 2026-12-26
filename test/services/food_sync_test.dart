// 사료 등록과 기록이 오프라인에서도 남고, 서버에 한 번씩 기록한 사용자의 계정으로만 가는지
// 확인한다. 서버는 HTTP 요청을 받는 가짜 하나로 대신한다.
import 'dart:convert';
import 'dart:io';

import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:perch_care/src/models/meal.dart';
import 'package:perch_care/src/models/registered_food.dart';
import 'package:perch_care/src/repositories/calendar_repository.dart';
import 'package:perch_care/src/repositories/meal_repository.dart';
import 'package:perch_care/src/repositories/registered_food_repository.dart';
import 'package:perch_care/src/services/api/api_client.dart';
import 'package:perch_care/src/services/api/token_service.dart';
import 'package:perch_care/src/services/pet/pet_service.dart';
import 'package:perch_care/src/services/sync/sync_service.dart';

/// 사용자마다 사료를, 새마다 끼니를 ID로 한 번씩만 저장하는 서버.
class _FakeServer {
  bool online = true;

  final owners = {'pet-a': 'user-a', 'pet-b': 'user-b'};
  final foods = <String, Map<String, dynamic>>{};
  final deletedFoods = <String>{};
  final meals = <String, Map<String, dynamic>>{};

  /// 보내면 늘 503이 오는 끼니.
  final broken = <String>{};

  /// 응답을 만든 뒤 보내기 전에 할 일.
  Future<void> Function()? beforeReply;

  Future<http.Response> handle(http.Request request) async {
    if (!online) throw const SocketException('offline');
    final token = request.headers['Authorization']!.split(' ').last;
    final user = jsonDecode(
      utf8.decode(base64Url.decode(base64Url.normalize(token.split('.')[1]))),
    )['sub'] as String;
    final parts = request.url.pathSegments.where((s) => s.isNotEmpty).toList();
    final body = request.body.isEmpty
        ? const <String, dynamic>{}
        : jsonDecode(request.body) as Map<String, dynamic>;

    if (parts.contains('registered-foods')) {
      switch (request.method) {
        case 'POST':
          foods.putIfAbsent(body['id'] as String, () => {...body, 'user': user});
          return _json(body);
        case 'DELETE':
          final id = parts.last;
          if (foods[id]?['user'] != user || !deletedFoods.add(id)) {
            return http.Response('{}', 404);
          }
          return http.Response('', 204);
        default:
          final reply = _json([
            for (final food in foods.values)
              if (food['user'] == user && !deletedFoods.contains(food['id']))
                food,
          ]);
          await beforeReply?.call();
          return reply;
      }
    }

    final petId = parts[parts.indexOf('pets') + 1];
    if (owners[petId] != user) return http.Response('{}', 404);
    if (parts.contains('daily-records')) return _json(const []);
    if (parts.last != 'meals') {
      return _json({
        'id': petId,
        'user_id': user,
        'name': petId,
        'species': 'bird',
        'created_at': '2026-01-01T00:00:00Z',
        'updated_at': '2026-01-01T00:00:00Z',
      });
    }
    if (request.method == 'POST') {
      if (broken.contains(body['id'])) return http.Response('{}', 503);
      meals.putIfAbsent(body['id'] as String, () => {...body, 'pet': petId});
      return _json(body);
    }
    final reply = _json([
      for (final meal in meals.values)
        if (meal['pet'] == petId)
          {...meal, 'type': 'eating', 'updated_at': meal['edited_at']},
    ]);
    await beforeReply?.call();
    return reply;
  }

  http.Response _json(Object body) => http.Response(
        jsonEncode(body),
        200,
        headers: {'content-type': 'application/json; charset=utf-8'},
      );
}

Future<void> _login(String user) {
  final payload = base64Url.encode(utf8.encode(jsonEncode({'sub': user})));
  return TokenService.instance.saveTokens(
    accessToken: 'h.$payload.s',
    refreshToken: 'r',
  );
}

Future<void> _logout() async {
  PetService.instance.invalidateCache();
  await TokenService.instance.clearTokens();
}

const FoodDraft _pellet = (
  name: '소형 펠릿',
  kind: FoodKind.pellet,
  nutrients: {Nutrient.protein: NutrientAmount(18, NutrientBound.min)},
);

Meal _meal(
  RegisteredFood food,
  double grams, {
  String petId = 'pet-a',
  int daysAgo = 0,
}) {
  final now = DateTime.now();
  return Meal(
    petId: petId,
    date: DateTime(now.year, now.month, now.day - daysAgo),
    hour: 20,
    minute: 5,
    foodId: food.id,
    foodName: food.name,
    grams: grams,
  );
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  final sync = SyncService.instance;
  late final RegisteredFoodRepository foods;
  late final MealRepository meals;
  late _FakeServer server;

  setUpAll(() async {
    FlutterSecureStorage.setMockInitialValues({});
    await TokenService.instance.init();
    dotenv.testLoad(fileInput: 'API_BASE_URL=https://foods.invalid/api/v1');
    http.runWithClient(
      ApiClient.initialize,
      () => MockClient((request) => server.handle(request)),
    );
    foods = RegisteredFoodRepositoryImpl();
    meals = MealRepositoryImpl();
  });

  setUp(() async {
    await _logout();
    await sync.processQueue(); // 앞 테스트가 보내던 것이 끝나기를 기다린다
    SharedPreferences.setMockInitialValues({});
    await sync.init();
    server = _FakeServer();
    await _login('user-a');
  });

  test('오프라인에서 등록한 사료로 바로 기록하고, 연결되면 한 번씩 간다', () async {
    server.online = false;
    final food = await foods.register(_pellet);
    final meal = await meals.save(_meal(food, 6));
    await sync.processQueue();

    // 앱을 다시 켜도 기기에 남아 있다.
    await sync.init();
    expect((await foods.fetchLocal()).single.nutrients[Nutrient.protein]!.bound,
        NutrientBound.min);
    expect((await meals.fetchLocal(petId: 'pet-a')).single.grams, 6);
    expect(sync.pendingCount, 2);

    final arrived = sync.recordsArrived.value;
    server.online = true;
    await sync.processQueue();
    await sync.processQueue();
    expect(sync.pendingCount, 0);
    // 건강 상태가 이 알림을 듣고 다시 읽는다.
    expect(sync.recordsArrived.value, greaterThan(arrived));
    expect(server.foods.keys, [food.id]);
    expect(server.meals.keys, [meal.id]);
    expect(server.meals[meal.id], containsPair('recorded_time', '20:05:00'));
    expect(server.meals[meal.id], containsPair('food_id', food.id));
    // 서버 목록으로 바꿔도 두 번 보이지 않는다.
    expect(await foods.fetchAll(), hasLength(1));
    expect(await meals.fetchRecent(petId: 'pet-a'), hasLength(1));
  });

  test('한 기록만 계속 막히면 다른 날의 기록부터 보내고, 풀리면 마저 보낸다', () async {
    server.online = false;
    final food = await foods.register(_pellet);
    final stuck = await meals.save(_meal(food, 6));
    final sameDay = await meals.save(_meal(food, 7));
    final otherDay = await meals.save(_meal(food, 8, daysAgo: 1));

    server
      ..online = true
      ..broken.add(stuck.id!);
    await sync.processQueue();
    expect(server.meals, isEmpty);
    await sync.processQueue();
    await sync.processQueue();
    // 같은 새의 같은 날은 순서를 지켜야 하므로 함께 기다린다.
    expect(server.meals.keys, [otherDay.id]);
    expect(sync.pendingCount, 2);

    server.broken.clear();
    await sync.processQueue();
    expect(server.meals.keys, [otherDay.id, stuck.id, sameDay.id]);
    expect(sync.pendingCount, 0);
  });

  test('사료를 지워도 지난 기록의 이름과 양이 남는다', () async {
    final food = await foods.register(_pellet);
    await meals.save(_meal(food, 6));
    await sync.processQueue();

    await foods.delete(food.id);
    await sync.processQueue();
    expect(server.deletedFoods, {food.id});
    expect(await foods.fetchAll(), isEmpty);
    final kept = (await meals.fetchRecent(petId: 'pet-a')).single;
    expect((kept.foodName, kept.grams), ('소형 펠릿', 6.0));
  });

  test('등록을 보내기 전에 지운 사료는 서버에 생기지 않는다', () async {
    server.online = false;
    final food = await foods.register(_pellet);
    await sync.processQueue();
    await foods.delete(food.id);
    server.online = true;
    await sync.processQueue();

    expect(server.foods, isEmpty);
    expect(sync.pendingCount, 0);
    expect(sync.deadLetterItems, isEmpty);
  });

  test('목록을 받는 동안 더하거나 지운 것이 옛 답에 덮이지 않는다', () async {
    final old = await foods.register(_pellet);
    await sync.processQueue();
    late RegisteredFood added;
    late Meal meal;
    server.beforeReply = () async {
      server.beforeReply = null;
      await foods.delete(old.id);
      added = await foods.register(_pellet);
      await sync.processQueue();
    };
    expect((await foods.fetchAll()).map((f) => f.id), [added.id]);

    server.beforeReply = () async {
      server.beforeReply = null;
      meal = await meals.save(_meal(added, 3));
      await sync.processQueue();
    };
    expect((await meals.fetchRecent(petId: 'pet-a')).map((m) => m.id),
        [meal.id]);
  });

  test('로그인이 풀린 동안 등록한 것도 그 사람의 계정으로만 간다', () async {
    final before = await foods.register(_pellet);
    await sync.processQueue();
    await TokenService.instance.expire();
    final food = await foods.register(_pellet);
    expect(
      (await foods.fetchLocal()).map((f) => f.id),
      unorderedEquals([before.id, food.id]),
    );
    await meals.save(_meal(food, 6));
    expect(sync.pendingCount, greaterThan(0));

    await _login('user-b');
    await sync.processQueue();
    expect(sync.pendingCount, 0);
    expect(await foods.fetchLocal(), isEmpty);
    expect(server.foods.keys, [before.id]);

    await _logout();
    await _login('user-a');
    await sync.processQueue();
    expect(server.foods[food.id]!['user'], 'user-a');
    expect(server.meals, hasLength(1));
  });

  test('누구의 것인지 모르는 사료는 보내지 않는다', () async {
    await _logout();
    await foods.register(_pellet);
    await _login('user-b');
    await sync.processQueue();
    expect(server.foods, isEmpty);
  });

  test('다른 계정에서는 보이지도 보내지지도 않는다', () async {
    server.online = false;
    final food = await foods.register(_pellet);
    await meals.save(_meal(food, 6));
    await sync.processQueue();
    await _logout();

    server.online = true;
    await _login('user-b');
    await sync.processQueue();
    expect(await foods.fetchLocal(), isEmpty);
    expect(await foods.fetchAll(), isEmpty);
    expect(server.foods, isEmpty);
    expect(server.meals, isEmpty);

    await _logout();
    await _login('user-a');
    await sync.processQueue();
    expect(server.foods[food.id]!['user'], 'user-a');
    expect(server.meals, hasLength(1));
  });

  test('아직 못 보낸 끼니도 캘린더에 한 번만 센다', () async {
    final calendar = CalendarRepositoryImpl();
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    Future<double?> eaten() async =>
        (await calendar.fetchMonth(petId: 'pet-a', month: now))[today]
            ?.foodGrams;

    final food = await foods.register(_pellet);
    await sync.processQueue();
    expect(await eaten(), isNull);

    // 0g(안 먹음)도 기록이다.
    await meals.save(_meal(food, 0));
    await sync.processQueue();
    expect(await eaten(), 0);
    await meals.save(_meal(food, 6));
    await sync.processQueue();
    expect(await eaten(), 6);

    server.online = false;
    await meals.save(_meal(food, 2));
    await sync.processQueue();
    expect(sync.pendingCount, 1);
    server.online = true;
    // 큐를 비우기 전에 달을 받는다. 서버의 6g에 못 보낸 2g을 더한다.
    expect(await eaten(), 8);

    await sync.processQueue();
    expect(sync.pendingCount, 0);
    expect(await eaten(), 8);
  });

  test('달을 받는 동안 도착한 끼니를 두 번 세지 않는다', () async {
    final food = await foods.register(_pellet);
    await sync.processQueue();
    server.online = false;
    final meal = await meals.save(_meal(food, 2));
    await sync.processQueue();
    server.online = true;

    // 큐를 읽은 뒤, 서버가 하루치를 셈하기 전에 도착했다.
    server.meals[meal.id!] = {...meal.toJson(), 'pet': 'pet-a'};
    final now = DateTime.now();
    final days = await CalendarRepositoryImpl()
        .fetchMonth(petId: 'pet-a', month: now);
    expect(days[DateTime(now.year, now.month, now.day)]!.foodGrams, 2);
  });
}
