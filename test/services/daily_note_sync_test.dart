// 기운과 메모가 오프라인에서도 남고, 출시된 앱이 적은 항목과 더 나중 값을 덮지 않는지 확인한다.
// 서버는 HTTP 요청을 받는 가짜 하나로 대신한다.
import 'dart:convert';
import 'dart:io';

import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:perch_care/src/models/daily_record.dart';
import 'package:perch_care/src/models/day_progress.dart';
import 'package:perch_care/src/repositories/calendar_repository.dart';
import 'package:perch_care/src/repositories/daily_record_repository.dart';
import 'package:perch_care/src/services/api/api_client.dart';
import 'package:perch_care/src/services/api/token_service.dart';
import 'package:perch_care/src/services/pet/pet_service.dart';
import 'package:perch_care/src/services/sync/sync_service.dart';

const _petId = 'pet-a';
final _day = DateTime(2026, 3, 21);

/// `pet-a`의 하루 기록 하나를 가진 서버. 주인은 `user-a`다.
class _FakeServer {
  bool online = true;
  Map<String, dynamic>? row;
  final patches = <Map<String, dynamic>>[];

  /// 응답을 만든 뒤 보내기 전에 할 일.
  Future<void> Function()? beforeReply;

  Future<http.Response> handle(http.Request request) async {
    if (!online) throw const SocketException('offline');
    final token = request.headers['Authorization']!.split(' ').last;
    final user = jsonDecode(
      utf8.decode(base64Url.decode(base64Url.normalize(token.split('.')[1]))),
    )['sub'] as String;
    if (user != 'user-a') return http.Response('{}', 404);
    final path = request.url.path;

    if (request.method == 'PATCH') {
      expect(path, endsWith('/pets/$_petId/daily-records/by-date/2026-03-21'));
      final body = jsonDecode(request.body) as Map<String, dynamic>;
      patches.add(body);
      row = {
        ...emptyRow,
        ...?row,
        ...body,
        'updated_at': body['edited_at'],
      }..remove('edited_at');
      return _json(row);
    }
    if (request.method == 'POST') {
      return _json(row = {
        ...emptyRow,
        ...jsonDecode(request.body) as Map<String, dynamic>,
        'updated_at': DateTime.now().toUtc().toIso8601String(),
      });
    }
    if (path.endsWith('/pets/$_petId')) {
      return _json({
        'id': _petId,
        'user_id': user,
        'name': '보리',
        'species': 'bird',
        'created_at': '2026-01-01T00:00:00Z',
        'updated_at': '2026-01-01T00:00:00Z',
      });
    }
    final reply = path.contains('food-records')
        ? _json(const [])
        : _json(path.contains('by-date') ? row : [if (row != null) row]);
    await beforeReply?.call();
    return reply;
  }

  static const emptyRow = {
    'id': 'row',
    'pet_id': _petId,
    'recorded_date': '2026-03-21',
  };

  http.Response _json(Object? body) => http.Response(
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

DailyNote _note({Mood? mood, String? notes, DateTime? at}) => DailyNote(
      petId: _petId,
      date: _day,
      editedAt: at ?? DateTime.now(),
      mood: mood,
      notes: notes,
    );

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  final sync = SyncService.instance;
  late final DailyRecordRepository daily;
  late _FakeServer server;

  setUpAll(() async {
    FlutterSecureStorage.setMockInitialValues({});
    await TokenService.instance.init();
    dotenv.testLoad(fileInput: 'API_BASE_URL=https://notes.invalid/api/v1');
    http.runWithClient(
      ApiClient.initialize,
      () => MockClient((request) => server.handle(request)),
    );
    daily = DailyRecordRepositoryImpl();
  });

  setUp(() async {
    await _logout();
    await sync.processQueue(); // 앞 테스트가 보내던 것이 끝나기를 기다린다
    SharedPreferences.setMockInitialValues({});
    await sync.init();
    server = _FakeServer();
    await _login('user-a');
  });

  Future<(String?, String?)> local() async {
    final note = (await daily.fetchLocal(_petId, _day)).note;
    return (note?.mood, note?.notes);
  }

  test('오프라인에서 적은 것이 앱을 다시 켜도 남고, 연결되면 바꾼 항목만 간다', () async {
    server
      ..online = false
      ..row = {..._FakeServer.emptyRow, 'activity_level': 4, 'notes': '옛 메모'};
    await daily.saveNote(_note(mood: Mood.bad));
    await sync.processQueue();
    await sync.init();
    expect(await local(), ('bad', null));

    server.online = true;
    await sync.processQueue();
    await sync.processQueue();
    expect(sync.pendingCount, 0);
    expect(server.patches.single.keys, unorderedEquals(['mood', 'edited_at']));
    expect(server.row, containsPair('activity_level', 4));
    expect((await daily.getByDate(_petId, _day))!.notes, '옛 메모');
    expect(await local(), ('bad', '옛 메모'));
  });

  test('못 보낸 것도 하루 기록과 캘린더에 보이고, 더 나중 값은 덮지 않는다', () async {
    server.online = false;
    await daily.saveNote(
        _note(mood: Mood.sick, notes: '먼저 적은 것', at: DateTime.utc(2026, 3, 21, 1)));
    await sync.processQueue();
    // 다른 기기에서 나중에 기운만 저장했다.
    server.row = {
      ..._FakeServer.emptyRow,
      'mood': 'good',
      'updated_at': '2026-03-21T05:00:00Z',
    };
    server.online = true;

    final month = await CalendarRepositoryImpl()
        .fetchMonth(petId: _petId, month: _day);
    expect((month[_day]!.mood, month[_day]!.memo), (Mood.good, '먼저 적은 것'));
    final record = (await daily.getByDate(_petId, _day))!;
    expect((record.mood, record.notes), ('good', '먼저 적은 것'));
    expect((await daily.getByMonth(_petId, 2026, 3)).single.mood, 'good');
  });

  test('받는 동안 저장한 것이 옛 답에 덮이지 않는다', () async {
    server.beforeReply = () async {
      server.beforeReply = null;
      await daily.saveNote(_note(mood: Mood.great));
      await sync.processQueue();
    };
    expect((await daily.getByDate(_petId, _day))!.mood, 'great');
    expect(await local(), ('great', null));
  });

  test('다른 계정으로는 보내지 않는다', () async {
    server.online = false;
    await daily.saveNote(_note(notes: '메모'));
    await sync.processQueue();
    await _logout();
    server.online = true;
    await _login('user-b');
    await sync.processQueue();
    expect(server.patches, isEmpty);

    await _logout();
    await _login('user-a');
    await sync.processQueue();
    expect(server.patches.single['notes'], '메모');
  });

  test('옛 화면에서 하루 전체를 바꾸면 앞서 적어 둔 것은 보내지 않는다', () async {
    server.online = false;
    await daily.saveNote(_note(mood: Mood.bad, notes: '옛것'));
    await sync.processQueue();
    server.online = true;
    await daily.save(
        DailyRecord(petId: _petId, recordedDate: _day, mood: 'good'));
    await sync.processQueue();

    expect(server.patches, isEmpty);
    expect(await local(), ('good', null));
  });

  test('건너뛴 단계는 그날만 남고, 지난 날을 적어도 오늘 것이 바뀌지 않는다', () async {
    server.online = false;
    await daily.skipStep(_petId, _day, RecordStep.food);
    await daily.saveNote(DailyNote(
      petId: _petId,
      date: DateTime(2026, 3, 20),
      editedAt: DateTime.now(),
      notes: '어제',
    ));
    expect((await daily.fetchLocal(_petId, _day)).skipped, {RecordStep.food});
    expect(await local(), (null, null));
    final tomorrow = await daily.fetchLocal(_petId, DateTime(2026, 3, 22));
    expect(tomorrow.note, isNull);
    expect(tomorrow.skipped, isEmpty);
  });
}
