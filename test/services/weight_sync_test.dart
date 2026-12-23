// 체중 기록이 서버에 빠짐없이 한 번씩, 기록한 사용자의 계정으로만 가는지 확인한다.
// 서버는 HTTP 요청을 받는 가짜 하나로 대신한다.
import 'dart:convert';
import 'dart:io';

import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:perch_care/src/models/weight_record.dart';
import 'package:perch_care/src/repositories/weight_repository.dart';
import 'package:perch_care/src/services/api/api_client.dart';
import 'package:perch_care/src/services/api/token_service.dart';
import 'package:perch_care/src/services/pet/pet_service.dart';
import 'package:perch_care/src/services/sync/sync_service.dart';
import 'package:perch_care/src/services/weight/weight_service.dart';

/// 새의 주인만 읽고 쓸 수 있고, 같은 ID의 측정은 한 번만 저장하는 서버.
class _FakeServer {
  bool online = true;

  /// 저장은 했지만 응답이 오는 길에 끊긴다.
  bool loseResponses = false;

  /// 체중 저장 요청에 대신 돌려줄 응답 코드.
  int? weightStatus;

  final owners = {'pet-a': 'user-a', 'pet-b': 'user-b'};
  final measurements = <String, Map<String, dynamic>>{};
  final oldApiPosts = <Map<String, dynamic>>[];
  final postedBy = <String>[];

  Future<http.Response> handle(http.Request request) async {
    if (!online) throw const SocketException('offline');
    final token = request.headers['Authorization']!.split(' ').last;
    final user = jsonDecode(
      utf8.decode(base64Url.decode(base64Url.normalize(token.split('.')[1]))),
    )['sub'] as String;
    final parts = request.url.pathSegments.skipWhile((s) => s != 'pets');
    final petId = parts.elementAt(1);
    if (owners[petId] != user) return http.Response('{"detail":"none"}', 404);

    final rest = parts.skip(2).where((s) => s.isNotEmpty).join('/');
    if (request.method == 'GET' && rest.isEmpty) {
      return _json({
        'id': petId,
        'user_id': user,
        'name': petId,
        'species': 'bird',
        'created_at': '2026-01-01T00:00:00Z',
        'updated_at': '2026-01-01T00:00:00Z',
      });
    }
    if (request.method == 'GET') {
      return _json([
        for (final m in measurements.values)
          if (m['pet_id'] == petId) m,
      ]);
    }

    if (weightStatus != null) return http.Response('{}', weightStatus!);
    final body = jsonDecode(request.body) as Map<String, dynamic>;
    postedBy.add(user);
    if (rest == 'weights') {
      oldApiPosts.add(body);
    } else {
      measurements.putIfAbsent(
        body['id'] as String,
        () => {
          'id': body['id'],
          'pet_id': petId,
          'recorded_date': body['recorded_date'],
          'measured_time': body['measured_time'],
          'weight': body['weight'],
          'memo': body['memo'],
          'source': 'manual',
          'created_at': '2026-03-21T00:00:00Z',
        },
      );
    }
    if (loseResponses) throw const SocketException('lost');
    return _json(body);
  }

  http.Response _json(Object body) => http.Response(jsonEncode(body), 200);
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
  WeightService.instance.clearAllRecords();
  await TokenService.instance.clearTokens();
}

WeightRecord _weight(double grams, {String petId = 'pet-a', int hour = 9}) =>
    WeightRecord(
      petId: petId,
      date: DateTime(2026, 3, 21),
      weight: grams,
      recordedHour: hour,
      recordedMinute: 5,
    );

/// 이전 버전 앱이 기기에 남긴 큐 항목. 누구의 것인지 적혀 있지 않다.
String _oldItem(String petId, double grams) => jsonEncode({
      'type': 'weight',
      'petId': petId,
      'date': '2026-03-20',
      'entityId': '8:30',
      'payload': {
        'localId': 'local_1_1',
        'weight': grams,
        'recordedHour': 8,
        'recordedMinute': 30,
      },
      'createdAt': '2026-03-20T08:30:00.000',
    });

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  final sync = SyncService.instance;
  late final WeightRepository repo;
  late _FakeServer server;

  setUpAll(() async {
    FlutterSecureStorage.setMockInitialValues({});
    await TokenService.instance.init();
    dotenv.testLoad(fileInput: 'API_BASE_URL=https://weights.invalid/api/v1');
    // 서비스들이 ApiClient를 처음 쓸 때 잡아 두므로 한 번만 만들고, 요청은 그때의
    // [server]로 보낸다.
    http.runWithClient(
      ApiClient.initialize,
      () => MockClient((request) => server.handle(request)),
    );
    repo = WeightRepositoryImpl();
  });

  Future<void> start({List<String> queue = const []}) async {
    await _logout();
    await sync.processQueue(); // 앞 테스트가 보내던 것이 끝나기를 기다린다
    SharedPreferences.setMockInitialValues({'sync_queue': queue});
    await sync.init();
    server = _FakeServer();
  }

  test('오프라인에서 저장한 측정은 연결된 뒤 빠짐없이 한 번씩 간다', () async {
    await start();
    await _login('user-a');
    server.online = false;
    final first = await repo.saveRecord(_weight(38.6));
    final second = await repo.saveRecord(_weight(38.9, hour: 20));
    await sync.processQueue();
    expect(sync.pendingCount, 2);

    server.online = true;
    await sync.processQueue();
    await sync.processQueue();

    expect(sync.pendingCount, 0);
    expect(server.measurements.keys, [first.id, second.id]);
    expect(server.postedBy, hasLength(2));
    expect(server.measurements[first.id]!['measured_time'], '09:05:00');
  });

  test('응답을 못 받아 다시 보내도 같은 ID라서 한 번만 남는다', () async {
    await start();
    await _login('user-a');
    server.loseResponses = true;
    await repo.saveRecord(_weight(38.6));
    await sync.processQueue();
    expect(sync.pendingCount, 1);

    server.loseResponses = false;
    await sync.processQueue();

    expect(server.postedBy.length, greaterThan(1));
    expect(server.measurements, hasLength(1));
    expect(sync.pendingCount, 0);
  });

  test('연결이 오래 끊겨 있어도 버리지 않는다', () async {
    await start();
    await _login('user-a');
    server.online = false;
    await repo.saveRecord(_weight(38.6));
    for (var i = 0; i < 30; i++) {
      await sync.processQueue();
    }
    await sync.init(); // 앱을 다시 켠다

    server.online = true;
    await sync.processQueue();
    expect(server.measurements, hasLength(1));
  });

  test('로그아웃해도 남고, 다른 계정으로는 보내지 않는다', () async {
    await start();
    await _login('user-a');
    server.online = false;
    final saved = await repo.saveRecord(_weight(38.6));
    await sync.processQueue();
    await _logout();
    server.online = true;

    await _login('user-b');
    await sync.processQueue();
    expect(server.postedBy, isEmpty);
    expect(sync.pendingCount, 0, reason: '다른 사용자의 기록은 세지 않는다');

    await _logout();
    await _login('user-a');
    await sync.processQueue();
    expect(server.measurements.keys, [saved.id]);
    expect(server.postedBy, ['user-a']);
  });

  test('주인을 모르는 옛 항목은 새의 주인이 로그인했을 때 기존 API로 간다', () async {
    await start(queue: [_oldItem('pet-a', 37.2)]);

    await _login('user-b');
    await sync.processQueue();
    expect(server.oldApiPosts, isEmpty);

    await _logout();
    await _login('user-a');
    await sync.processQueue();
    expect(server.oldApiPosts.single, {
      'recorded_date': '2026-03-20',
      'weight': 37.2,
      'recorded_hour': 8,
      'recorded_minute': 30,
    });
    expect(server.postedBy, ['user-a']);
    expect(sync.pendingCount, 0);
  });

  test('응답만 못 받은 옛 항목은 서버 목록에서 확인하면 다시 보내지 않는다', () async {
    await start(queue: [_oldItem('pet-a', 37.2), _oldItem('pet-a', 40.0)
        .replaceFirst('8:30', '9:30')
        .replaceFirst('"recordedHour":8', '"recordedHour":9')]);
    await _login('user-a');
    server.weightStatus = 503;
    server.measurements['m1'] = {
      'id': 'm1',
      'pet_id': 'pet-a',
      'recorded_date': '2026-03-20',
      'measured_time': '08:30:00',
      'weight': 37.2,
    };
    await repo.fetchAll(petId: 'pet-a');
    expect(sync.getPendingItems('weight'), hasLength(1));

    server.weightStatus = null;
    await sync.processQueue();
    expect(server.oldApiPosts.single['weight'], 40.0);
  });

  test('서버가 받지 않는 항목이 있어도 다음 항목은 간다', () async {
    await start(queue: ['{"type":"weight","petId":"pet-a","date":"2026-03-20",'
        '"payload":{"weight":"깨짐"},"createdAt":"2026-03-20T08:30:00.000"}']);
    await _login('user-a');
    final saved = await repo.saveRecord(_weight(38.6));
    await sync.processQueue();

    expect(server.measurements.keys, [saved.id]);
    expect(sync.pendingCount, 0);
  });

  test('서버 오류가 난 측정도 남아 있다가 간다', () async {
    await start();
    await _login('user-a');
    server.weightStatus = 500;
    await repo.saveRecord(_weight(38.6));
    await sync.processQueue();
    expect(sync.pendingCount, 1);

    server.weightStatus = null;
    await sync.processQueue();
    expect(server.measurements, hasLength(1));
  });

  test('서버 기록을 받아도 아직 못 보낸 측정은 화면에서 사라지지 않는다', () async {
    await start();
    await _login('user-a');
    server.weightStatus = 503;
    final saved = await repo.saveRecord(_weight(38.6));
    await sync.processQueue();

    final records = await repo.fetchAll(petId: 'pet-a');
    expect(records.map((r) => r.id), [saved.id]);
    expect(records.single.recordedHour, 9);

    server.weightStatus = null;
    await sync.processQueue();
    expect(await repo.fetchAll(petId: 'pet-a'), hasLength(1));
  });

  test('탈퇴하면 그 사용자의 못 보낸 기록만 지운다', () async {
    await start();
    await _login('user-b');
    server.online = false;
    await repo.saveRecord(_weight(90, petId: 'pet-b'));
    await sync.processQueue();
    await _logout();
    await _login('user-a');
    await repo.saveRecord(_weight(38.6));
    await sync.processQueue();

    await sync.discardUser('user-a', petIds: {'pet-a'});
    expect(sync.pendingCount, 0);

    await _logout();
    await _login('user-b');
    expect(sync.pendingCount, 1);
  });
}
