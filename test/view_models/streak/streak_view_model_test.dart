// 연속 기록 ViewModel: 서버가 센 값에 아직 못 보낸 체중을 이어 붙여 바로 보여 준다.
// 전송 큐와 기기 저장은 실제 코드이고, 서버는 HTTP 요청을 받는 가짜로 대신한다.
import 'dart:convert';
import 'dart:io';

import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:perch_care/src/models/weight_record.dart';
import 'package:perch_care/src/providers/today_provider.dart';
import 'package:perch_care/src/services/api/api_client.dart';
import 'package:perch_care/src/services/api/token_service.dart';
import 'package:perch_care/src/services/pet/pet_service.dart';
import 'package:perch_care/src/services/sync/sync_service.dart';
import 'package:perch_care/src/view_models/streak/streak_view_model.dart';
import 'package:perch_care/src/view_models/weight/weight_add_view_model.dart';

class _Server {
  bool online = true;

  /// 사용자마다 `GET /users/me/streak`의 답.
  final streaks = <String, Map<String, dynamic>>{};
  int posted = 0;

  Future<http.Response> handle(http.Request request) async {
    if (!online) throw const SocketException('offline');
    final token = request.headers['Authorization']!.split(' ').last;
    final user = jsonDecode(
      utf8.decode(base64Url.decode(base64Url.normalize(token.split('.')[1]))),
    )['sub'] as String;
    if (request.url.path.endsWith('/users/me/streak')) {
      return http.Response(jsonEncode(streaks[user] ?? _streak(0)), 200);
    }
    if (request.method == 'POST') {
      posted++;
      return http.Response(request.body, 201);
    }
    return http.Response(
      jsonEncode({
        'id': request.url.pathSegments.lastWhere((s) => s.isNotEmpty),
        'user_id': user,
        'name': '콩이',
        'species': 'bird',
        'created_at': '2026-01-01T00:00:00Z',
        'updated_at': '2026-01-01T00:00:00Z',
      }),
      200,
      headers: {'content-type': 'application/json; charset=utf-8'},
    );
  }
}

String _day(DateTime d) => d.toIso8601String().split('T').first;

/// [last]에 마지막으로 기록해 [length]일째인 서버의 답.
Map<String, dynamic> _streak(
  int length, {
  DateTime? last,
  int? offset,
  int? best,
}) =>
    {
      'current': length,
      'best': best ?? length,
      'last_run': last == null
          ? null
          : {
              'length': length,
              'day': _day(last),
              'entered_at': (offset == null
                      ? last.toUtc()
                      : DateTime.utc(last.year, last.month, last.day, last.hour)
                          .subtract(Duration(minutes: offset)))
                  .toIso8601String(),
              'utc_offset_minutes': offset ?? last.timeZoneOffset.inMinutes,
            },
      'recent_days': [
        if (last != null)
          for (var i = length - 1; i >= 0; i--)
            _day(DateTime(last.year, last.month, last.day - i)),
      ],
      'last_weighed': {if (last != null) 'p1': _day(last)},
      'has_uncounted_history': false,
    };

Future<void> _login(String user) {
  final payload = base64Url.encode(utf8.encode(jsonEncode({'sub': user})));
  return TokenService.instance
      .saveTokens(accessToken: 'h.$payload.s', refreshToken: 'r');
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  final sync = SyncService.instance;
  late _Server server;
  late DateTime now;
  late ProviderContainer container;
  var ids = 0;

  setUpAll(() async {
    FlutterSecureStorage.setMockInitialValues({});
    await TokenService.instance.init();
    dotenv.testLoad(fileInput: 'API_BASE_URL=https://streak.invalid/api/v1');
    // 서비스들이 ApiClient를 처음 쓸 때 잡아 두므로 한 번만 만든다.
    http.runWithClient(
      ApiClient.initialize,
      () => MockClient((request) => server.handle(request)),
    );
  });

  setUp(() async {
    server = _Server();
    await TokenService.instance.clearTokens();
    await sync.processQueue();
    PetService.instance.invalidateCache();
    SharedPreferences.setMockInitialValues({});
    await sync.init();
    await _login('me');
    now = DateTime(2026, 12, 9, 20);
  });

  /// 앱을 켜고 서버의 답까지 받는다.
  Future<void> open() async {
    container = ProviderContainer(
      overrides: [clockProvider.overrideWithValue(() => now)],
    );
    addTearDown(container.dispose);
    container.listen(streakViewModelProvider, (_, _) {});
    await container.read(streakViewModelProvider.future);
    await pumpEventQueue();
  }

  StreakState? shown() => container.read(streakViewModelProvider).valueOrNull;

  /// [now]에 체중을 저장한다. [day]를 주면 그 날짜의 기록이다.
  Future<void> weigh({String pet = 'p1', DateTime? day}) async {
    final id = 'm${ids++}';
    await sync.enqueue(SyncItem(
      type: SyncService.weightMeasurementType,
      petId: pet,
      date: _day(day ?? now),
      entityId: id,
      payload: {
        'id': id,
        'recorded_date': _day(day ?? now),
        'measured_time': null,
        'weight': 38.9,
        'memo': null,
        'entered_at': now.toUtc().toIso8601String(),
        'utc_offset_minutes': now.timeZoneOffset.inMinutes,
      },
    ));
    await container.read(streakViewModelProvider.notifier).weightSaved();
  }

  void passTo(DateTime time) {
    now = time;
    container.read(todayProvider.notifier).refresh();
  }

  test('오프라인에서도 그날 첫 체중에 한 번만 늘고, 둘째 새에는 늘지 않는다', () async {
    server.streaks['me'] = _streak(6, last: DateTime(2026, 12, 8, 20), best: 12);
    await open();
    expect((shown()!.current, shown()!.countedToday), (6, false));

    server.online = false;
    await weigh();
    expect((shown()!.current, shown()!.justCounted), (7, true));
    expect(shown()!.countedToday, isTrue);
    expect(shown()!.best, 12);
    expect(shown()!.weighedToday('p1'), isTrue);
    expect(shown()!.weighedToday('p2'), isFalse);

    await weigh(pet: 'p2');
    expect((shown()!.current, shown()!.justCounted), (7, false));
    expect(shown()!.weighedToday('p2'), isTrue);
  });

  test('실제 저장 경로로 저장해도 바로 늘고, 도착하면 서버 값으로 맞춘다', () async {
    now = DateTime.now();
    await open();
    expect(shown()!.current, 0);
    // 서버는 다른 기기의 기록까지 알고 있다.
    server.streaks['me'] = _streak(4, last: now);

    await container.read(weightAddViewModelProvider.future);
    await container.read(weightAddViewModelProvider.notifier).saveRecord(
        WeightRecord(petId: 'p1', date: now, weight: 38.9));
    expect((shown()!.current, shown()!.justCounted), (1, true));

    await sync.processQueue();
    await pumpEventQueue();
    expect(server.posted, 1);
    expect(shown()!.current, 4);
    expect(shown()!.justCounted, isTrue, reason: '+1은 서버 답이 와도 남는다');
  });

  test('며칠 오프라인이어도 제때 기록한 날은 이어지고, 앱을 다시 켜도 남는다', () async {
    server.streaks['me'] = _streak(6, last: DateTime(2026, 12, 8, 20));
    await open();
    server.online = false;
    for (final day in [9, 10, 11]) {
      passTo(DateTime(2026, 12, day, 20));
      await weigh();
    }
    expect(shown()!.current, 9);

    container.dispose();
    await open();
    expect((shown()!.current, shown()!.best), (9, 9));
  });

  test('지난 날짜를 채워도 늘지 않는다', () async {
    server.streaks['me'] = _streak(3, last: DateTime(2026, 12, 7, 20));
    await open();
    await weigh(day: DateTime(2026, 12, 8));
    expect((shown()!.current, shown()!.justCounted), (0, false));
    expect(shown()!.countedOn(DateTime(2026, 12, 8)), isFalse);

    await weigh();
    expect((shown()!.current, shown()!.best), (1, 3));
  });

  test('오늘 재지 않은 채 자정이 지나면 끊긴다', () async {
    server.streaks['me'] = _streak(6, last: DateTime(2026, 12, 8, 20));
    await open();
    passTo(DateTime(2026, 12, 9, 23, 59));
    expect(shown()!.current, 6);

    passTo(DateTime(2026, 12, 10));
    await container.read(streakViewModelProvider.future);
    expect((shown()!.current, shown()!.best), (0, 6));
  });

  test('자정이 지나면 +1이 사라지고 새 날에 다시 늘어난다', () async {
    server.streaks['me'] = _streak(1, last: DateTime(2026, 12, 8, 20));
    await open();
    server.online = false;
    passTo(DateTime(2026, 12, 9, 23, 59));
    await weigh();
    expect((shown()!.current, shown()!.justCounted), (2, true));

    passTo(DateTime(2026, 12, 10, 0, 1));
    await container.read(streakViewModelProvider.future);
    expect((shown()!.current, shown()!.justCounted), (2, false));
    await weigh();
    expect((shown()!.current, shown()!.justCounted), (3, true));
  });

  test('비행기로 달력의 하루를 건너뛰어도 이어진다', () async {
    // 17시간 느린 곳에서 7일 저녁에 기록하고 와 보니 9일 아침이다. 아직 하루가 안 지났다.
    now = DateTime(2026, 12, 9, 8);
    server.streaks['me'] = _streak(
      5,
      last: DateTime(2026, 12, 7, 20),
      offset: now.timeZoneOffset.inMinutes - 17 * 60,
    );
    await open();
    expect(shown()!.current, 5);
    await weigh();
    expect(shown()!.current, 6);
  });

  test('이 기기에서 받은 적이 없고 오프라인이면 숫자를 지어내지 않는다', () async {
    server.online = false;
    await open();
    await weigh();
    expect(shown(), isNull);

    server.online = true;
    server.streaks['me'] = _streak(50, last: DateTime(2026, 12, 8, 20));
    await container.read(streakViewModelProvider.notifier).refresh();
    expect(shown()!.current, 51, reason: '아직 못 보낸 오늘을 더한다');
  });

  test('다른 사용자로 로그인하면 그 사람의 것만 보인다', () async {
    server.streaks['me'] = _streak(6, last: DateTime(2026, 12, 8, 20));
    await open();
    server.online = false;
    await weigh();
    expect(shown()!.current, 7);

    await TokenService.instance.clearTokens();
    await pumpEventQueue();
    expect(shown(), isNull);
    server.online = true;
    server.streaks['you'] = _streak(2, last: DateTime(2026, 12, 8, 20));
    await _login('you');
    await pumpEventQueue();
    expect((shown()!.current, shown()!.justCounted), (2, false));
  });

  group('축하 시트', () {
    Future<bool> celebratesAt(int days) async {
      server.streaks['me'] = _streak(days - 1, last: DateTime(2026, 12, 8, 20));
      await open();
      expect(shown()!.shouldCelebrate, isFalse);
      await weigh();
      expect(shown()!.current, days);
      return shown()!.shouldCelebrate;
    }

    for (final days in [7, 30, 100, 200, 1000]) {
      test('$days일이 된 순간 한 번 연다', () async {
        expect(await celebratesAt(days), isTrue);
        await weigh(pet: 'p2');
        expect(shown()!.shouldCelebrate, isTrue, reason: '아직 열지 않았다');
        container.read(streakViewModelProvider.notifier).celebrated();
        await weigh(pet: 'p3');
        expect(shown()!.shouldCelebrate, isFalse);
      });
    }

    for (final days in [2, 8, 14, 50, 107, 130]) {
      test('$days일에는 저절로 열지 않는다', () async {
        expect(await celebratesAt(days), isFalse);
      });
    }

    test('이미 7일을 채운 날 앱을 다시 켜면 열지 않는다', () async {
      server.streaks['me'] = _streak(7, last: DateTime(2026, 12, 9, 8));
      await open();
      expect((shown()!.isMilestone, shown()!.shouldCelebrate), (true, false));
    });

    test('시트를 봤으면 오늘 체중을 지우고 다시 재도, 앱을 다시 켜도 그날은 열지 않는다', () async {
      expect(await celebratesAt(7), isTrue);
      container.read(streakViewModelProvider.notifier).celebrated();
      await pumpEventQueue();
      server.online = false;
      Future<void> weighAgain() async {
        for (final item
            in sync.getPendingItems(SyncService.weightMeasurementType)) {
          await sync.removeArrived([item]);
        }
        await container.read(streakViewModelProvider.notifier).dayForgotten(
              'p1',
              DateTime(2026, 12, 9),
              someoneWeighed: false,
            );
        expect(shown()!.current, 6);
        await weigh();
        expect((shown()!.current, shown()!.justCounted), (7, true));
      }

      await weighAgain();
      expect(shown()!.shouldCelebrate, isFalse);
      container.dispose();
      await open();
      await weighAgain();
      expect(shown()!.shouldCelebrate, isFalse);
    });

    test('쉼터와 손이 함께 쓰는 +1은 하루에 한 번이고, 사람마다 따로다', () async {
      Future<bool> first() =>
          container.read(streakViewModelProvider.notifier).celebrateToday();
      await open();
      expect(await first(), isTrue);
      expect(await first(), isFalse);
      container.dispose();
      await open();
      expect(await first(), isFalse);

      passTo(DateTime(2026, 12, 10, 8));
      expect(await first(), isTrue);

      await TokenService.instance.clearTokens();
      await _login('you');
      await pumpEventQueue();
      expect(await first(), isTrue);
    });
  });
}
