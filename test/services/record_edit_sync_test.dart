// 고치고 지운 기록이 오프라인에서도 바로 보이고, 순서대로 한 번씩 서버에 닿으며, 지운 것을
// 되살리거나 더 나중 값을 덮지 않는지 확인한다. 서버는 HTTP 요청을 받는 가짜 하나로 대신한다.
import 'dart:convert';
import 'dart:io';

import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:perch_care/src/models/daily_record.dart';
import 'package:perch_care/src/models/day_record.dart';
import 'package:perch_care/src/models/meal.dart';
import 'package:perch_care/src/models/weight_record.dart';
import 'package:perch_care/src/repositories/calendar_repository.dart';
import 'package:perch_care/src/repositories/daily_record_repository.dart';
import 'package:perch_care/src/repositories/health_state_repository.dart';
import 'package:perch_care/src/repositories/meal_repository.dart';
import 'package:perch_care/src/repositories/streak_repository.dart';
import 'package:perch_care/src/repositories/weight_repository.dart';
import 'package:perch_care/src/services/api/api_client.dart';
import 'package:perch_care/src/services/api/token_service.dart';
import 'package:perch_care/src/services/pet/pet_service.dart';
import 'package:perch_care/src/services/records/month_cache.dart';
import 'package:perch_care/src/services/sync/sync_service.dart';
import 'package:perch_care/src/services/weight/weight_service.dart';

const _petId = 'pet-a';
final _today = DateTime.now();
final _day = DateTime(_today.year, _today.month, _today.day);

/// 지난달의 하루.
final _past = DateTime(_day.year, _day.month - 1, 12);

/// `user-a`의 새 하나. 측정과 끼니마다 더 나중에 고친 것만 받고, 지운 ID는 거절한다.
class _FakeServer {
  bool online = true;
  final weights = <String, Map<String, dynamic>>{};
  final meals = <String, Map<String, dynamic>>{};
  final deleted = <String>{};
  Map<String, dynamic>? note;

  /// 진료 표시. 있으면 건강 상태의 기준이 달라진다.
  final visits = <String>[];

  /// 저장, 수정, 삭제 요청: `POST w1`처럼 방법과 ID.
  final changes = <String>[];

  /// 이 경로가 들어간 요청의 답을 만든 뒤 보내기 전에 한 번 할 일.
  (String, Future<void> Function())? beforeReply;

  Future<http.Response> handle(http.Request request) async {
    if (!online) throw const SocketException('offline');
    final reply = _answer(request);
    if (beforeReply case (final path, final act)
        when request.url.path.contains(path)) {
      beforeReply = null;
      await act();
    }
    return reply;
  }

  http.Response _answer(http.Request request) {
    final token = request.headers['Authorization']!.split(' ').last;
    final user = jsonDecode(
      utf8.decode(base64Url.decode(base64Url.normalize(token.split('.')[1]))),
    )['sub'];
    final path = request.url.path;
    if (path.endsWith('/users/me/streak')) return _json(streak);
    if (user != 'user-a') return http.Response('{}', 404);
    if (path.contains('/health-state')) {
      if (request.method == 'POST') visits.add(path);
      if (request.method == 'DELETE') visits.clear();
      return _json({
        'message': 'stable',
        'records_needed': 0,
        'body_shape': {'weights_used': 0},
        'as_of': '2026-12-08',
        'immediate_alert': {
          'weight': visits.isEmpty ? 35.0 : 27.0,
          'moods': ['sick'],
        },
      });
    }
    if (path.contains('/daily-records')) {
      return _json(request.method == 'GET' ? [?note] : const {});
    }
    if (path.endsWith('/daily-totals')) return _json(dailyTotals);
    for (final (name, rows) in [
      ('weight-measurements', weights),
      ('meals', meals),
    ]) {
      if (path.contains('/$name/')) {
        return _records(request, rows, path.split('/$name/').last);
      }
    }
    return _json({
      'id': _petId,
      'user_id': user,
      'name': '보리',
      'species': 'bird',
      'created_at': '2026-01-01T00:00:00Z',
      'updated_at': '2026-01-01T00:00:00Z',
    });
  }

  http.Response _records(
    http.Request request,
    Map<String, Map<String, dynamic>> rows,
    String pathId,
  ) {
    if (request.method == 'GET') {
      final range = request.url.queryParameters;
      return _json([
        for (final row in rows.values)
          if (range['start'] == null ||
              _isWithin(row['recorded_date'] as String, range))
            row,
      ]);
    }
    final body = request.body.isEmpty
        ? const <String, dynamic>{}
        : jsonDecode(request.body) as Map<String, dynamic>;
    final id = pathId.isEmpty ? body['id'] as String : pathId;
    changes.add('${request.method} $id');
    final row = rows[id];
    if (request.method == 'DELETE') {
      final at = request.url.queryParameters['deleted_at']!;
      if (row == null || !_isAfter(row['updated_at'], at)) {
        rows.remove(id);
        deleted.add(id);
      }
      return http.Response('', 204);
    }
    if (deleted.contains(id)) return http.Response('{}', 410);
    if (row == null && request.method == 'PATCH') {
      return http.Response('{}', 404);
    }
    final at = body['edited_at'] ?? body['entered_at'];
    if (row == null || !_isAfter(row['updated_at'], at)) {
      rows[id] = {
        'source': 'manual',
        'type': 'eating',
        ...?row,
        ...body,
        'pet_id': _petId,
        'updated_at': at,
      };
    }
    return _json(rows[id]!);
  }

  /// 끼니를 더한 하루 합계. 준 양만 적은 날은 null이다.
  List<Map<String, dynamic>> get dailyTotals {
    final days = <String, double?>{...servedOnly};
    for (final meal in meals.values) {
      final day = meal['recorded_date'] as String;
      days[day] = (days[day] ?? 0) + (meal['grams'] as num);
    }
    return [
      for (final MapEntry(key: day, value: grams) in days.entries)
        {'recorded_date': day, 'eaten_grams': grams},
    ];
  }

  Map<String, double?> servedOnly = {};

  Map<String, dynamic> streak = {
    'best': 5,
    'has_uncounted_history': false,
    'last_run': {
      'length': 5,
      'day': SyncService.dateKey(_day),
      'entered_at': _today.toUtc().toIso8601String(),
      'utc_offset_minutes': _today.timeZoneOffset.inMinutes,
    },
    'recent_days': [SyncService.dateKey(_day)],
    'last_weighed': {_petId: SyncService.dateKey(_day)},
  };

  static bool _isWithin(String day, Map<String, String> range) =>
      day.compareTo(range['start']!) >= 0 &&
      day.compareTo((range['end'] ?? '9999')) <= 0;

  static bool _isAfter(Object? a, Object? b) =>
      DateTime.parse(a! as String).isAfter(DateTime.parse(b! as String));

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

WeightRecord _weight(double weight, {DateTime? date, int hour = 0}) =>
    WeightRecord(
      petId: _petId,
      date: date ?? _day,
      weight: weight,
      recordedHour: hour,
      recordedMinute: 0,
    );

Meal _meal(double grams, {DateTime? date}) => Meal(
      petId: _petId,
      date: date ?? _day,
      foodName: '펠릿',
      grams: grams,
    );

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  final sync = SyncService.instance;
  late final WeightRepository weights;
  late final MealRepository meals;
  late final DailyRecordRepository daily;
  late _FakeServer server;

  setUpAll(() async {
    FlutterSecureStorage.setMockInitialValues({});
    await TokenService.instance.init();
    dotenv.testLoad(fileInput: 'API_BASE_URL=https://edits.invalid/api/v1');
    http.runWithClient(
      ApiClient.initialize,
      () => MockClient((request) => server.handle(request)),
    );
    weights = WeightRepositoryImpl();
    meals = MealRepositoryImpl();
    daily = DailyRecordRepositoryImpl();
  });

  setUp(() async {
    await _logout();
    await sync.processQueue(); // 앞 테스트가 보내던 것이 끝나기를 기다린다
    SharedPreferences.setMockInitialValues({});
    WeightService.instance.clearAllRecords();
    MonthCache.instance.clear();
    await sync.init();
    server = _FakeServer();
    await _login('user-a');
  });

  Future<List<double>> shown() async => [
        for (final r in await weights.fetchLocal(petId: _petId)) r.weight,
      ];
  Future<List<double>> fetched() async => [
        for (final r in await weights.fetchAll(petId: _petId)) r.weight,
      ];

  group('체중', () {
    test('보내기 전에 고친 측정은 입력한 순간을 지키고 한 번에 간다', () async {
      server.online = false;
      final first = await weights.saveRecord(_weight(38.9, hour: 7));
      final second = await weights.saveRecord(_weight(38.6, hour: 8));
      final entered = sync
          .getPendingItems(SyncService.weightMeasurementType)
          .first
          .payload['entered_at'];
      final edited = await weights.editRecord(first,
          weight: 39.4, time: (hour: 9, minute: 5));
      await weights.editRecord(edited, weight: 39.5, time: null);
      expect(await shown(), unorderedEquals([39.5, 38.6]));

      server.online = true;
      await sync.processQueue();
      // 먼저 적은 것이 먼저 간다.
      expect(server.changes, ['POST ${first.id}', 'POST ${second.id}']);
      expect(server.weights[first.id], containsPair('weight', 39.5));
      expect(server.weights[first.id], containsPair('measured_time', null));
      expect(server.weights[first.id], containsPair('entered_at', entered));
      expect(await fetched(), unorderedEquals([39.5, 38.6]));
    });

    test('보낸 측정을 오프라인에서 고치고 지우면 마지막 것만 간다', () async {
      final kept = await weights.saveRecord(_weight(38.9, hour: 7));
      final gone = await weights.saveRecord(_weight(38.6, hour: 8));
      await sync.processQueue();
      server
        ..changes.clear()
        ..online = false;

      final once = await weights.editRecord(kept, weight: 40, time: kept.time);
      await weights.editRecord(once, weight: 41, time: kept.time);
      final wrong = await weights.editRecord(gone, weight: 50, time: gone.time);
      await weights.deleteRecord(wrong);
      await sync.processQueue();
      expect(await shown(), [41]);
      await expectLater(weights.fetchAll(petId: _petId), throwsException);

      // 앱을 다시 켜도 남아 있다.
      await sync.init();
      server.online = true;
      // 큐를 비우기 전에 서버 목록을 받아도 고친 대로다.
      expect(await fetched(), [41]);
      await sync.processQueue();
      expect(server.changes, ['PATCH ${kept.id}', 'DELETE ${gone.id}']);
      expect(await fetched(), [41]);
      expect(sync.pendingCount, 0);
    });

    test('저장을 보내는 중에 지우면 삭제가 뒤따라간다', () async {
      late WeightRecord saved;
      server.beforeReply = (
        'weight-measurements',
        () => weights.deleteRecord(saved),
      );
      saved = await weights.saveRecord(_weight(38.9));
      await sync.processQueue();
      expect(server.changes, ['POST ${saved.id}', 'DELETE ${saved.id}']);
      expect(server.weights, isEmpty);
      expect(await fetched(), isEmpty);
    });

    test('목록을 받는 동안 고치고 지워 전송까지 끝난 것이 옛 답에 덮이지 않는다', () async {
      final kept = await weights.saveRecord(_weight(38.9, hour: 7));
      final gone = await weights.saveRecord(_weight(38.6, hour: 8));
      await sync.processQueue();
      server.beforeReply = (
        'weight-measurements',
        () async {
          await weights.editRecord(kept, weight: 40, time: kept.time);
          await weights.deleteRecord(gone);
          await sync.processQueue();
        },
      );
      expect(await fetched(), [40]);
      expect(sync.pendingCount, 0);
    });

    test('다른 기기에서 지운 측정을 고치면 되살리지 않고 나머지를 보낸다', () async {
      final gone = await weights.saveRecord(_weight(38.9, hour: 7));
      await sync.processQueue();
      server
        ..deleted.add(gone.id!)
        ..weights.clear()
        ..online = false;
      await weights.editRecord(gone, weight: 40, time: gone.time);
      final next = await weights.saveRecord(_weight(41, hour: 8));
      server.online = true;
      await sync.processQueue();
      expect(server.weights.keys, [next.id]);
      expect(sync.pendingCount, 0);
      expect(sync.deadLetterItems, isEmpty);
      expect(await fetched(), [41]);
    });

    test('기기 시계가 느려도 보고 고친 값이 이긴다', () async {
      final ahead = _today.toUtc().add(const Duration(hours: 3));
      server.weights['w1'] = {
        'id': 'w1',
        'pet_id': _petId,
        'recorded_date': SyncService.dateKey(_day),
        'measured_time': null,
        'weight': 38.9,
        'source': 'manual',
        'created_at': ahead.toIso8601String(),
        'updated_at': ahead.toIso8601String(),
      };
      final seen = (await weights.fetchAll(petId: _petId)).single;
      await weights.editRecord(seen, weight: 40, time: null);
      await sync.processQueue();
      expect(server.weights['w1'], containsPair('weight', 40));
    });

    test('다른 계정으로는 보내지 않는다', () async {
      final saved = await weights.saveRecord(_weight(38.9));
      await sync.processQueue();
      server
        ..changes.clear()
        ..online = false;
      await weights.deleteRecord(saved);
      await sync.processQueue();
      await _logout();
      server.online = true;
      await _login('user-b');
      await sync.processQueue();
      expect(server.changes, isEmpty);

      await _logout();
      await _login('user-a');
      await sync.processQueue();
      expect(server.changes, ['DELETE ${saved.id}']);
    });
  });

  group('사료와 메모', () {
    late final CalendarRepository calendar;
    setUpAll(() => calendar = CalendarRepositoryImpl());
    Future<DayRecord?> day(DateTime day) async =>
        (await calendar.fetchMonth(petId: _petId, month: day))[day];
    DayRecord? cached(DateTime day) =>
        calendar.cachedMonth(petId: _petId, month: day)?[day];

    test('보낸 끼니와 못 보낸 끼니를 고치고 지운다', () async {
      final sent = await meals.save(_meal(6));
      final gone = await meals.save(_meal(9));
      await sync.processQueue();
      server
        ..changes.clear()
        ..online = false;
      final unsent = await meals.save(_meal(2));
      Future<Meal> edit(Meal meal, double grams) =>
          meals.edit(meal, foodId: null, foodName: '씨앗', grams: grams);
      await edit(sent, 7);
      await edit(unsent, 3);
      await meals.delete(gone);
      expect(
        [for (final m in await meals.fetchLocal(petId: _petId)) m.grams],
        [7, 3],
      );

      server.online = true;
      await sync.processQueue();
      expect(server.changes,
          ['POST ${unsent.id}', 'PATCH ${sent.id}', 'DELETE ${gone.id}']);
      expect(server.meals[sent.id], containsPair('food_name', '씨앗'));
      final now = await meals.fetchRecent(petId: _petId);
      expect([for (final m in now) m.grams], [7, 3]);
    });

    test('전체 그래프의 하루 합계에도 못 보낸 추가, 수정, 삭제가 들어간다', () async {
      final calendar = CalendarRepositoryImpl();
      Future<Map<DateTime, double?>> totals() =>
          calendar.fetchFoodTotals(petId: _petId);
      final old = DateTime(_day.year - 1, 3, 2);
      server.servedOnly = {SyncService.dateKey(old): null};
      final kept = await meals.save(_meal(5, date: _past));
      final gone = await meals.save(_meal(7));
      await sync.processQueue();
      expect(await totals(), {old: null, _past: 5, _day: 7});

      // 두 달을 받아 둔 뒤 오프라인에서 바꾼다.
      for (final day in {_past, _day}) {
        await calendar.fetchMonth(
          petId: _petId,
          month: DateTime(day.year, day.month),
        );
      }
      server.online = false;
      await meals.edit(kept, foodId: null, foodName: '펠릿', grams: 6);
      await meals.delete(gone);
      await meals.save(_meal(1, date: _past));
      expect(await totals(), {old: null, _past: 7});

      server.online = true;
      expect(await totals(), {old: null, _past: 7});
      await sync.processQueue();
      expect(await totals(), {old: null, _past: 7});
    });

    test('받은 적이 없으면 하루 합계를 줄 수 없다고 알린다', () async {
      server.online = false;
      await meals.save(_meal(5));
      await expectLater(
        CalendarRepositoryImpl().fetchFoodTotals(petId: _petId),
        throwsException,
      );
    });

    test('받아 둔 달의 지난 날은 오프라인에서도 바로 바뀐다', () async {
      final meal = await meals.save(_meal(6, date: _past));
      await sync.processQueue();
      server.note = {
        'id': 'n',
        'pet_id': _petId,
        'recorded_date': SyncService.dateKey(_past),
        'mood': 'good',
        'notes': '잘 놀았어요',
        'activity_level': 3,
        'updated_at': '2026-01-01T00:00:00Z',
      };
      expect((await day(_past))!.meals.single.grams, 6);

      server.online = false;
      await meals.edit(meal, foodId: null, foodName: '펠릿', grams: 8);
      await daily.saveNote(DailyNote(
        petId: _petId,
        date: _past,
        editedAt: DateTime.now(),
        clearMood: true,
        notes: '덜 먹었어요',
      ));
      var now = cached(_past)!;
      expect((now.foodGrams, now.mood, now.memo, now.activityLevel),
          (8.0, null, '덜 먹었어요', 3));
      await expectLater(day(_past), throwsA(anything));
      expect(cached(_past)!.memo, '덜 먹었어요');

      // 서버가 아직 모르는 동안 새로 받아도 되돌아가지 않는다.
      server.online = true;
      now = (await day(_past))!;
      expect((now.foodGrams, now.mood, now.memo), (8.0, null, '덜 먹었어요'));

      await meals.delete(cached(_past)!.meals.single);
      expect(cached(_past)!.meals, isEmpty);
    });

    test('지운 기운은 더 앞서 적은 것이 늦게 와도 비어 있다', () {
      DailyNote note(int hour, {Mood? mood, bool clear = false}) => DailyNote(
            petId: _petId,
            date: _day,
            editedAt: DateTime.utc(2026, 12, 9, hour),
            mood: mood,
            clearMood: clear,
          );
      final cleared = DailyRecord.adding(note(1, mood: Mood.good))
          .withNote(note(5, clear: true));
      expect(cleared.withNote(note(3, mood: Mood.great)).mood, isNull);
      expect(cleared.withNote(note(6, mood: Mood.bad)).mood, 'bad');
      // 기기에 저장했다 읽어도 같다.
      expect(
        DailyRecord.fromJson(cleared.toJson())
            .withNote(note(3, mood: Mood.great))
            .mood,
        isNull,
      );
      expect(note(5, clear: true).toPayload(), containsPair('mood', null));
    });
  });

  group('다시 계산하는 값', () {
    test('오늘 체중을 지우면 오프라인에서도 오늘이 빠지고, 도착하면 서버 값을 따른다', () async {
      final streaks = StreakRepositoryImpl();
      await streaks.fetch();
      final saved = await weights.saveRecord(_weight(38.9));
      await sync.processQueue();
      server.online = false;
      await weights.deleteRecord(saved);
      await sync.processQueue();

      await streaks.forgetDay(_petId, _day, someoneWeighed: false);
      final local = (await streaks.local())!;
      expect(local.countedOn(_day), isFalse);
      expect(local.weighedOn(_petId, _day), isFalse);

      // 삭제가 닿기 전의 서버 답은 지운 날까지 센 것이라 쓰지 않는다.
      server.online = true;
      expect(await streaks.fetch(), isNull);
      await sync.processQueue();
      server.streak = {...server.streak, 'last_run': null, 'recent_days': []};
      expect((await streaks.fetch())!.countedOn(_day), isFalse);
    });

    test('진료 표시를 되돌리면 연결 없이 알릴 기준도 앞의 것으로 돌아간다', () async {
      final health = HealthStateRepositoryImpl();
      await health.fetch(_petId);
      Future<double?> limit() async =>
          (await health.alertLimits(_petId))!.weight;
      final before = await limit();
      await health.markVetVisit(_petId, _day);
      expect(await limit(), isNot(before));
      await health.forgetVetVisit(_petId, _day);
      expect(await limit(), before);
      await health.markVetVisit(_petId, _day);
      await health.forgetCare(_petId, since: _day); // 끝난 상태를 거둘 때도
      expect(await limit(), before);
    });

    test('고치거나 지운 것이 서버에 닿기 전에는 건강 상태를 주지 않는다', () async {
      final health = HealthStateRepositoryImpl();
      final saved = await weights.saveRecord(_weight(38.9, date: _past));
      await sync.processQueue();
      expect(await health.fetch(_petId), isNotNull);
      final limits = (await health.alertLimits(_petId))!;
      expect((limits.weight, limits.moods.single), (35, 'sick'));

      server.online = false;
      await weights.editRecord(saved, weight: 30, time: null);
      await sync.processQueue();
      server.online = true;
      expect(await health.fetch(_petId), isNull);
      await sync.processQueue();
      expect(await health.fetch(_petId), isNotNull);
    });
  });
}
