// 로그아웃과 탈퇴 뒤에 이 휴대폰에 남는 것. 서버는 HTTP 요청을 받는 가짜로 대신한다.
import 'dart:convert';
import 'dart:io';

import 'package:flutter/services.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

import 'package:perch_care/src/models/weight_record.dart';
import 'package:perch_care/src/repositories/auth_repository.dart';
import 'package:perch_care/src/repositories/weight_repository.dart';
import 'package:perch_care/src/services/api/api_client.dart';
import 'package:perch_care/src/services/api/token_service.dart';
import 'package:perch_care/src/services/pet/pet_local_cache_service.dart';
import 'package:perch_care/src/services/pet/pet_service.dart';
import 'package:perch_care/src/services/storage/local_image_storage_service.dart';
import 'package:perch_care/src/services/sync/sync_service.dart';

Future<void> _login(String user) {
  final payload = base64Url.encode(utf8.encode(jsonEncode({'sub': user})));
  return TokenService.instance.saveTokens(
    accessToken: 'h.$payload.s',
    refreshToken: 'r',
  );
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  final sync = SyncService.instance;
  final images = LocalImageStorageService.instance;
  final photo = Uint8List.fromList([1, 2, 3]);
  late final Directory dir;
  late final AuthRepository auth;
  late final WeightRepository weights;
  late Future<http.Response> Function(http.Request) server;

  Future<Uint8List?> photoOf(String owner, [String? type]) => images.getImage(
        ownerType: type ?? ImageOwnerType.userProfile,
        ownerId: owner,
      );

  setUpAll(() async {
    dir = await Directory.systemTemp.createTemp('account_local_data');
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(
      const MethodChannel('plugins.flutter.io/path_provider'),
      (_) async => dir.path,
    );
    // 주인을 적지 않던 옛 앱의 이미지.
    sqfliteFfiInit();
    final old = await databaseFactoryFfi.openDatabase(
      '${dir.path}/perch_care_images.db',
      options: OpenDatabaseOptions(
        version: 1,
        onCreate: (db, _) async {
          await db.execute('CREATE TABLE local_images ('
              'id INTEGER PRIMARY KEY AUTOINCREMENT, owner_type TEXT NOT NULL, '
              'owner_id TEXT NOT NULL, image_bytes BLOB NOT NULL, '
              'created_at TEXT NOT NULL)');
          await db.execute('CREATE UNIQUE INDEX idx_owner '
              'ON local_images(owner_type, owner_id)');
          await db.insert('local_images', {
            'owner_type': ImageOwnerType.petProfile,
            'owner_id': 'pet-a',
            'image_bytes': photo,
            'created_at': '2026-01-01',
          });
        },
      ),
    );
    await old.close();

    SharedPreferences.setMockInitialValues({});
    FlutterSecureStorage.setMockInitialValues({});
    await TokenService.instance.init();
    dotenv.testLoad(fileInput: 'API_BASE_URL=https://account.invalid/api/v1');
    http.runWithClient(
      ApiClient.initialize,
      () => MockClient((request) => server(request)),
    );
    await images.init();
    await sync.init();
    auth = AuthRepositoryImpl();
    weights = WeightRepositoryImpl();
  });

  tearDownAll(() => dir.delete(recursive: true));

  Future<void> signIn(String user) async {
    final sub = base64Url.encode(utf8.encode(jsonEncode({'sub': user})));
    server = (request) async => request.url.path.endsWith('/auth/login')
        ? http.Response(
            jsonEncode({'access_token': 'h.$sub.s', 'refresh_token': 'r'}),
            200,
          )
        : throw const SocketException('offline');
    await auth.signInWithEmail(email: '$user@x.y', password: 'pw');
  }

  Future<void> recordOffline(String pet) async {
    await weights.saveRecord(
      WeightRecord(petId: pet, date: DateTime(2026, 12, 1), weight: 40),
    );
    await sync.processQueue();
  }

  test('로그아웃하면 기록과 사진은 남고, 탈퇴하면 그 계정의 것만 모두 지워진다', () async {
    server = (_) async => throw const SocketException('offline');
    final prefs = await SharedPreferences.getInstance();

    await _login('user-a');
    await images.saveImage(
      ownerType: ImageOwnerType.userProfile,
      ownerId: 'user-a',
      imageBytes: photo,
    );
    await recordOffline('pet-a');
    await prefs.setString('account_user-a', '{}');
    await prefs.setString('streak_user-a', '{}');
    expect(await auth.sendUnsentRecords(), 1);

    await auth.signOut();
    expect(TokenService.instance.userId, isNull);
    expect(sync.pendingCount, 0);
    expect(prefs.getString('account_user-a'), isNull);

    // 같은 휴대폰의 다른 사용자에게는 보이지 않고, 그가 탈퇴해도 남는다.
    await _login('user-b');
    expect(sync.pendingCount, 0);
    await recordOffline('pet-b');
    await images.saveImage(
      ownerType: ImageOwnerType.userProfile,
      ownerId: 'user-b',
      imageBytes: photo,
    );
    await prefs.setString('streak_user-b', '{}');
    await prefs.setString('day_progress_pet-b', '{}');

    await expectLater(auth.deleteAccount(), throwsA(anything));
    expect(TokenService.instance.userId, 'user-b');
    expect(sync.pendingCount, 1);
    expect(await photoOf('user-b'), photo);

    final deleted = <String>[];
    server = (request) async {
      deleted.add('${request.method} ${request.url.path}');
      return http.Response('', 204);
    };
    await auth.deleteAccount();
    expect(deleted, contains('DELETE /api/v1/users/me'));
    expect(TokenService.instance.userId, isNull);
    expect(await photoOf('user-b'), isNull);
    expect(prefs.getKeys().where((k) => k.contains('user-b')), isEmpty);
    expect(prefs.getString('day_progress_pet-b'), isNull);

    server = (_) async => throw const SocketException('offline');
    await _login('user-b');
    expect(sync.pendingCount, 0);

    // 앞 사용자가 다시 로그인하면 보내지 않은 기록과 사진이 그대로 있다.
    await _login('user-a');
    expect(sync.pendingCount, 1);
    expect(await photoOf('user-a'), photo);
    expect(await photoOf('pet-a', ImageOwnerType.petProfile), photo);
  });

  test('누구의 것인지 모르는 옛 기록은 세지 않고, 탈퇴하면 고른 적 없는 새의 것까지 지운다', () async {
    SyncItem old(String pet) => SyncItem(
          type: 'weight',
          petId: pet,
          date: '2026-11-01',
          payload: const {'weight': 40},
        );
    final prefs = await SharedPreferences.getInstance();
    await prefs.setStringList('sync_queue', [
      for (final pet in ['pet-f', 'pet-other']) jsonEncode(old(pet).toJson()),
    ]);
    await sync.init();
    await _login('user-f');
    expect(sync.pendingCount, 0);

    server = (request) async => request.method == 'GET'
        ? http.Response(
            jsonEncode([
              {
                'id': 'pet-f',
                'user_id': 'user-f',
                'name': 'f',
                'species': 'bird',
                'created_at': '2026-01-01T00:00:00Z',
                'updated_at': '2026-01-01T00:00:00Z',
              },
            ]),
            200,
          )
        : http.Response('', 204);
    await PetService.instance.getMyPets(forceRefresh: true);
    await auth.deleteAccount();

    final left = prefs.getStringList('sync_queue')!;
    expect(left, hasLength(1));
    expect(left.single, contains('pet-other'));
    await prefs.remove('sync_queue');
    await sync.init();
  });

  test('로그인이 풀린 뒤 다른 사람이 로그인하면 앞 사람의 것을 치우고, 남은 기록과 사진은 지킨다', () async {
    server = (_) async => throw const SocketException('offline');
    final prefs = await SharedPreferences.getInstance();
    await _login('user-d');
    await prefs.setString('account_user-d', '{}');
    await PetLocalCacheService.instance.upsertPet(
      const PetProfileCache(id: 'pet-d', name: '콩이'),
      setActive: true,
    );

    await TokenService.instance.expire();
    await recordOffline('pet-d');
    await images.saveImage(
      ownerType: ImageOwnerType.petProfile,
      ownerId: 'pet-d',
      imageBytes: photo,
    );
    expect(sync.pendingCount, 1);

    await signIn('user-e');
    expect(prefs.getString('account_user-d'), isNull);
    expect(await PetLocalCacheService.instance.getPets(), isEmpty);
    expect(sync.pendingCount, 0);
    server = (_) async => http.Response('', 204);
    await auth.deleteAccount();

    await signIn('user-d');
    expect(sync.pendingCount, 1);
    expect(await photoOf('pet-d', ImageOwnerType.petProfile), photo);
  });

  test('누구의 것인지 모르면 다음 사람에게 보이지 않게 하고, 다시 받을 수 없는 것은 지킨다', () async {
    // 출시된 앱에서 로그인이 풀린 채 업데이트했다.
    await TokenService.instance.clearTokens();
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('chat_history_pet-g', '[]');
    await PetLocalCacheService.instance.upsertPet(
      const PetProfileCache(id: 'pet-g', name: '콩이'),
    );
    await images.saveImage(
      ownerType: ImageOwnerType.petProfile,
      ownerId: 'pet-g',
      imageBytes: photo,
    );

    await signIn('user-h');
    expect(await PetLocalCacheService.instance.getPets(), isEmpty);
    expect(prefs.getString('chat_history_pet-g'), '[]');
    server = (_) async => http.Response('', 204);
    await auth.deleteAccount();
    expect(await photoOf('pet-g', ImageOwnerType.petProfile), photo);

    // 그 새의 주인이 로그인했다가 탈퇴하면 지운다.
    await signIn('user-g');
    await PetLocalCacheService.instance.upsertPet(
      const PetProfileCache(id: 'pet-g', name: '콩이'),
    );
    server = (_) async => http.Response('', 204);
    await auth.deleteAccount();
    expect(await photoOf('pet-g', ImageOwnerType.petProfile), isNull);
  });

  test('탈퇴했다는 답만 놓쳤으면 다시 눌렀을 때 끝까지 지운다', () async {
    await _login('user-c');
    await images.saveImage(
      ownerType: ImageOwnerType.userProfile,
      ownerId: 'user-c',
      imageBytes: photo,
    );
    // 세션이 끊겨서 온 401이면 탈퇴한 것이 아니다.
    server = (_) async => http.Response(
          '{"detail":"Invalid or expired token"}',
          401,
        );
    await expectLater(auth.deleteAccount(), throwsA(anything));
    expect(await photoOf('user-c'), photo);

    await _login('user-c');
    server = (_) async => http.Response('{"detail":"User not found"}', 401);
    await auth.deleteAccount();
    expect(await photoOf('user-c'), isNull);
  });
}
