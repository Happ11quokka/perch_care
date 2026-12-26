// 출시된 앱(2.1.1)이 휴대폰에 남긴 것을 업데이트한 앱이 이어받는지 확인한다.
//
// 저장된 값은 새 앱의 코드로 만들지 않고 출시된 앱이 적는 글자 그대로 둔다. 새 앱에 화면이
// 없어진 기록(물)도 서버로 가야 한다.
import 'dart:convert';
import 'dart:io';

import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:perch_care/src/providers/locale_provider.dart';
import 'package:perch_care/src/services/api/api_client.dart';
import 'package:perch_care/src/services/api/token_service.dart';
import 'package:perch_care/src/services/pet/pet_local_cache_service.dart';
import 'package:perch_care/src/services/pet/pet_service.dart';
import 'package:perch_care/src/services/sync/sync_service.dart';

typedef _Post = ({String path, Map<String, dynamic> body});

/// 받은 저장 요청을 적어 두는 서버. 새 `pet-a`의 주인은 `user-a`다.
class _Server {
  bool online = true;
  int? status;

  /// 체중 목록 조회에 대신 돌려줄 응답 코드.
  int? listStatus;
  final measurements = <Map<String, dynamic>>[];
  final posts = <_Post>[];

  void measured(String? time, double weight) => measurements.add({
        'id': 'm${measurements.length}',
        'pet_id': 'pet-a',
        'recorded_date': '2026-11-05',
        'measured_time': time,
        'weight': weight,
      });

  Future<http.Response> handle(http.Request request) async {
    if (!online) throw const SocketException('offline');
    final path = request.url.path.split('/pets/').last;
    if (request.method == 'GET' && path.contains('weight-measurements')) {
      if (listStatus != null) return http.Response('{}', listStatus!);
      final day = request.url.queryParameters['start'];
      return _json(
        measurements
            .where((m) => day == null || m['recorded_date'] == day)
            .toList(),
      );
    }
    if (request.method == 'GET') {
      return _json({
        'id': 'pet-a',
        'user_id': 'user-a',
        'name': 'pet-a',
        'species': 'bird',
        'created_at': '2026-01-01T00:00:00Z',
        'updated_at': '2026-01-01T00:00:00Z',
      });
    }
    if (status != null) return http.Response('{}', status!);
    final body = jsonDecode(request.body) as Map<String, dynamic>;
    posts.add((path: path, body: body));
    return _json({
      'id': 'r${posts.length}',
      'pet_id': 'pet-a',
      'created_at': '2026-01-01T00:00:00Z',
      'updated_at': '2026-01-01T00:00:00Z',
      ...body,
    });
  }

  http.Response _json(Object body) => http.Response(
        jsonEncode(body),
        200,
        headers: {'content-type': 'application/json'},
      );

  Map<String, dynamic> body(String path) =>
      posts.singleWhere((p) => p.path == path).body;
}

const _entries =
    '[{"foodName":"펠렛","type":"eating","grams":7.5,"recordedHour":8,"recordedMinute":5,"memo":null},'
    '{"foodName":"펠렛","type":"serving","grams":10.0,"recordedHour":8,"recordedMinute":0,"memo":null}]';

String _food([String entries = _entries, int total = 3]) =>
    '{"type":"food","petId":"pet-a","date":"2026-11-05","entityId":"default",'
    '"payload":{"totalGrams":7.5,"targetGrams":10.0,"count":2,'
    '"entriesJson":${jsonEncode(entries)}},'
    '"createdAt":"2026-11-05T08:05:11.123456","retryCount":5,"totalRetryCount":$total}';

const _water =
    '{"type":"water","petId":"pet-a","date":"2026-11-05","entityId":"default",'
    '"payload":{"totalMl":12.0,"targetMl":15.0,"count":3},'
    '"createdAt":"2026-11-05T09:00:00.000","retryCount":5,"totalRetryCount":20}';

const _weight =
    '{"type":"weight","petId":"pet-a","date":"2026-11-05","entityId":"7:42",'
    '"payload":{"localId":"local_1762296120000_0","weight":38.6,"recordedHour":7,'
    '"recordedMinute":42,"memo":"아침"},'
    '"createdAt":"2026-11-05T07:42:00.000","retryCount":1,"totalRetryCount":1}';

/// 더 오래된 판은 entityId와 totalRetryCount를 적지 않았다.
const _oldestWeight =
    '{"type":"weight","petId":"pet-a","date":"2026-10-01","payload":{"weight":38.1},'
    '"createdAt":"2026-10-01T07:00:00.000","retryCount":0}';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  final sync = SyncService.instance;
  late _Server server;

  setUpAll(() async {
    FlutterSecureStorage.setMockInitialValues({
      'access_token':
          'h.${base64Url.encode(utf8.encode('{"sub":"user-a"}'))}.s',
      'refresh_token': 'r',
    });
    dotenv.testLoad(fileInput: 'API_BASE_URL=https://released.invalid/api/v1');
    http.runWithClient(
      ApiClient.initialize,
      () => MockClient((request) => server.handle(request)),
    );
    await TokenService.instance.init();
  });

  /// 출시된 앱이 남긴 [stored]로 업데이트한 앱을 켠다. 스플래시와 같은 순서다.
  Future<void> launch([Map<String, Object>? stored]) async {
    if (stored != null) {
      SharedPreferences.setMockInitialValues(stored);
      server = _Server();
    }
    PetService.instance.invalidateCache();
    await sync.init();
    await sync.processQueue();
    await sync.syncLocalRecordsIfNeeded('pet-a');
  }

  test('로그인한 채로 이어진다', () {
    expect(TokenService.instance.isLoggedIn, isTrue);
    expect(TokenService.instance.userId, 'user-a');
  });

  test('화면이 없어진 물까지 못 보낸 기록이 모두 서버로 간다', () async {
    await launch({
      'sync_queue': [_food(), _water, _weight, _oldestWeight],
      'sync_initial_done_pet-a': true,
      'sync_default_migrated': true,
    });

    expect(server.posts.map((p) => p.path), [
      'pet-a/food-records/',
      'pet-a/water-records/',
      'pet-a/weights/',
      'pet-a/weights/',
    ]);
    expect(server.body('pet-a/food-records/'), {
      'recorded_date': '2026-11-05',
      'total_grams': 7.5,
      'target_grams': 10.0,
      'count': 2,
      'entries_json': _entries,
    });
    expect(server.body('pet-a/water-records/'), {
      'recorded_date': '2026-11-05',
      'total_ml': 12.0,
      'target_ml': 15.0,
      'count': 3,
    });
    expect(server.posts[2].body, {
      'recorded_date': '2026-11-05',
      'weight': 38.6,
      'recorded_hour': 7,
      'recorded_minute': 42,
      'memo': '아침',
    });
    expect(server.posts[3].body, {'recorded_date': '2026-10-01', 'weight': 38.1});
    expect(sync.pendingCount, 0);

    await launch();
    expect(server.posts, hasLength(4), reason: '다시 켜도 한 번만 보낸다');
  });

  test('업데이트한 뒤에도 연결이 없으면 남아 있다가 간다', () async {
    SharedPreferences.setMockInitialValues({
      'sync_queue': [_food(_entries, 19), _water],
      'sync_initial_done_pet-a': true,
    });
    server = _Server()..online = false;
    for (var i = 0; i < 3; i++) {
      await launch();
    }
    expect(server.posts, isEmpty);
    expect(sync.getPendingItems('food'), hasLength(1));
    expect(sync.getPendingItems('water'), hasLength(1));

    server.online = true;
    await launch();
    expect(server.posts, hasLength(2));
    expect(sync.pendingCount, 0);
  });

  test('연결이 안 돼 보관함으로 옮겨졌던 기록도 보낸다', () async {
    await launch({
      'sync_dead_letter': [_food(), _water, _weight],
      'sync_initial_done_pet-a': true,
      'food_pet-a_2026-11-5': _entries,
      'water_pet-a_2026-11-5': '{"totalMl":12.0,"count":3}',
    });
    expect(server.posts, hasLength(3));
    expect(sync.deadLetterItems, isEmpty);
  });

  test('보관함으로 옮긴 뒤에 다시 적은 날은 옛 값으로 덮지 않는다', () async {
    await launch({
      'sync_dead_letter': [_food(), _water, _weight],
      'sync_queue': [_weight.replaceFirst('38.6', '39.0')],
      'sync_initial_done_pet-a': true,
      'food_pet-a_2026-11-5':
          '[{"foodName":"펠렛","type":"eating","grams":9.0}]',
      'water_pet-a_2026-11-5': '{"totalMl":14.0,"count":4}',
    });
    expect(server.posts.map((p) => p.body['weight']), [39.0]);

    server.measured('07:42:00', 39.0);
    await launch();
    expect(
      server.posts,
      hasLength(1),
      reason: '큐가 빈 다음 실행에서도 옛 값을 보내지 않는다',
    );
    expect(sync.deadLetterItems.map((i) => i.type), isNot(contains('weight')));
  });

  group('보관함의 체중은 서버의 그날 측정을 확인하고 보낸다', () {
    Map<String, Object> stored() => {
      'sync_dead_letter': [_weight],
      'sync_initial_done_pet-a': true,
    };

    test('같은 시각의 측정이 있으면 버린다', () async {
      SharedPreferences.setMockInitialValues(stored());
      server = _Server()..measured('07:42:00', 39.0);
      await launch();
      expect(server.posts, isEmpty);
      expect(sync.pendingCount, 0);
      expect(sync.deadLetterItems, isEmpty);
    });

    test('다른 시각의 측정만 있으면 보낸다', () async {
      SharedPreferences.setMockInitialValues(stored());
      server = _Server()..measured('20:05:00', 39.0);
      await launch();
      expect(server.posts.single.body['weight'], 38.6);
    });

    test('확인할 수 없으면 다음에 켤 때 다시 확인한다', () async {
      SharedPreferences.setMockInitialValues(stored());
      server = _Server()..listStatus = 500;
      await launch();
      expect(server.posts, isEmpty);
      expect(sync.pendingCount, 1);

      server
        ..listStatus = null
        ..measured('07:42:00', 39.0);
      await launch();
      expect(server.posts, isEmpty);
      expect(sync.pendingCount, 0);
    });
  });

  test('서버가 거절한 기록은 켤 때마다 다시 보내지 않는다', () async {
    SharedPreferences.setMockInitialValues({
      'sync_dead_letter': [_weight],
      'sync_initial_done_pet-a': true,
    });
    server = _Server()..status = 422;
    await launch();
    expect(sync.deadLetterItems, hasLength(1));

    server.status = null;
    await launch();
    expect(server.posts, isEmpty);
    expect(sync.deadLetterItems, hasLength(1));
  });

  test('한 번도 올린 적 없는 휴대폰의 사료와 물을 올린다', () async {
    await launch({
      'food_pet-a_2026-1-5': _entries,
      // 종류를 적지 않던 때의 사료.
      'food_default_2025-12-31': '[{"foodName":"씨앗","grams":4.0}]',
      'food_names_pet-a': ['펠렛'],
      'food_other-bird_2026-1-5': _entries,
      'water_pet-a_2026-1-5': '{"totalMl":20.0,"count":2}',
    });
    final days = {
      for (final p in server.posts) '${p.path} ${p.body['recorded_date']}',
    };
    expect(days, {
      'pet-a/food-records/ 2026-01-05',
      'pet-a/food-records/ 2025-12-31',
      'pet-a/water-records/ 2026-01-05',
    });
    expect(server.body('pet-a/water-records/')['total_ml'], 20.0);

    await launch();
    expect(server.posts, hasLength(3));
  });

  test('고른 언어와 보던 새가 그대로다', () async {
    SharedPreferences.setMockInitialValues({
      'app_locale': 'zh',
      'local_active_pet_id': 'pet-b',
      'local_pet_profiles':
          '[{"id":"pet-a","name":"콩이","species":"bird"},'
          '{"id":"pet-b","name":"보리","gender":"male","birthDate":"2024-05-01"}]',
    });
    await LocaleProvider.instance.initialize();
    expect(LocaleProvider.instance.displayedLanguageCode, 'zh');
    final active = await PetLocalCacheService.instance.getActivePet();
    expect((active?.id, active?.name), ('pet-b', '보리'));
  });
}
