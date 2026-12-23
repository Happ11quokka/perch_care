// 새를 지운 뒤 이 휴대폰에 남는 것과, 고칠 때 서버로 가는 값.
// 서버는 HTTP 요청을 받는 가짜로 대신한다.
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

import 'package:perch_care/src/models/pet_birth.dart';
import 'package:perch_care/src/models/weight_record.dart';
import 'package:perch_care/src/repositories/pet_repository.dart';
import 'package:perch_care/src/repositories/weight_repository.dart';
import 'package:perch_care/src/services/api/api_client.dart';
import 'package:perch_care/src/services/api/token_service.dart';
import 'package:perch_care/src/models/health_check_record.dart';
import 'package:perch_care/src/services/storage/health_check_storage_service.dart';
import 'package:perch_care/src/services/storage/local_image_storage_service.dart';
import 'package:perch_care/src/services/sync/sync_service.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  final sync = SyncService.instance;
  final images = LocalImageStorageService.instance;
  final photo = Uint8List.fromList([1, 2, 3]);
  late final Directory dir;
  late final PetRepository pets;
  late final WeightRepository weights;
  late Future<http.Response> Function(http.Request) server;

  Future<Uint8List?> photoOf(String type, String owner) =>
      images.getImage(ownerType: type, ownerId: owner);

  setUpAll(() async {
    dir = await Directory.systemTemp.createTemp('bird_local_data');
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(
          const MethodChannel('plugins.flutter.io/path_provider'),
          (_) async => dir.path,
        );
    sqfliteFfiInit();
    databaseFactory = databaseFactoryFfi;
    SharedPreferences.setMockInitialValues({});
    FlutterSecureStorage.setMockInitialValues({});
    await TokenService.instance.init();
    final payload = base64Url.encode(utf8.encode(jsonEncode({'sub': 'user'})));
    await TokenService.instance.saveTokens(
      accessToken: 'h.$payload.s',
      refreshToken: 'r',
    );
    dotenv.testLoad(fileInput: 'API_BASE_URL=https://bird.invalid/api/v1');
    http.runWithClient(
      ApiClient.initialize,
      () => MockClient((request) => server(request)),
    );
    await images.init();
    await sync.init();
    pets = PetRepositoryImpl();
    weights = WeightRepositoryImpl();
  });

  tearDownAll(() => dir.delete(recursive: true));

  Future<void> fill(String pet) async {
    server = (_) async => throw const SocketException('offline');
    await weights.saveRecord(
      WeightRecord(petId: pet, date: DateTime(2026, 12, 1), weight: 40),
    );
    await images.saveImage(
      ownerType: ImageOwnerType.petProfile,
      ownerId: pet,
      imageBytes: photo,
    );
    await HealthCheckStorageService.instance.saveRecord(
      HealthCheckRecord(
        id: 'check-$pet',
        petId: pet,
        mode: 'photo',
        result: const {},
        status: 'normal',
        checkedAt: DateTime(2026, 12, 1),
      ),
    );
    await images.saveImage(
      ownerType: ImageOwnerType.healthCheck,
      ownerId: 'check-$pet',
      imageBytes: photo,
    );
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('meals_$pet', '[]');
    await prefs.setString('day_progress_$pet', '{}');
    await prefs.setString('chat_history_$pet+other', '[]');
    await prefs.setString('food_${pet}_2026-12-1', '[]');
  }

  test('서버가 지운 새의 것만 휴대폰에서 모두 치운다', () async {
    await fill('bird-a');
    await fill('bird-b');
    await sync.processQueue();
    final prefs = await SharedPreferences.getInstance();
    expect(sync.pendingCount, 2);

    // 서버가 지우지 못했으면 아무것도 치우지 않는다.
    server = (_) async => http.Response('{"detail":"no"}', 500);
    await expectLater(pets.deletePet('bird-a'), throwsA(anything));
    expect(sync.pendingCount, 2);
    expect(await photoOf(ImageOwnerType.petProfile, 'bird-a'), photo);

    // 못 보낸 체중을 먼저 보내 보고, 못 보내도 지운다.
    final sent = <String>[];
    server = (request) async {
      sent.add('${request.method} ${request.url.path}');
      if (request.method != 'DELETE') throw const SocketException('offline');
      return http.Response('', 204);
    };
    await pets.deletePet('bird-a');
    expect(sent, hasLength(greaterThan(1)));
    expect(sent.last, 'DELETE /api/v1/pets/bird-a');
    expect(sent.where((call) => call.startsWith('DELETE')), hasLength(1));
    expect(sync.pendingCount, 1);
    expect(await weights.fetchLocal(petId: 'bird-a'), isEmpty);
    expect(await photoOf(ImageOwnerType.petProfile, 'bird-a'), isNull);
    expect(await photoOf(ImageOwnerType.healthCheck, 'check-bird-a'), isNull);
    expect(prefs.getKeys().where((k) => k.contains('bird-a')), isEmpty);

    // 다른 새의 것은 그대로다.
    expect(await weights.fetchLocal(petId: 'bird-b'), hasLength(1));
    expect(await photoOf(ImageOwnerType.petProfile, 'bird-b'), photo);
    expect(await photoOf(ImageOwnerType.healthCheck, 'check-bird-b'), photo);
    expect(prefs.getKeys().where((k) => k.contains('bird-b')), hasLength(5));
  });

  test('지웠다는 답을 놓쳤거나 다른 기기에서 지웠어도 끝까지 치운다', () async {
    await fill('bird-c');
    server = (_) async => http.Response('{"detail":"Pet not found"}', 404);
    await pets.deletePet('bird-c');
    expect(await weights.fetchLocal(petId: 'bird-c'), isEmpty);
    expect(await photoOf(ImageOwnerType.petProfile, 'bird-c'), isNull);
  });

  test('고칠 때는 준 값만 보내고, 생일은 아는 정도와 함께 보낸다', () async {
    late Map<String, dynamic> body;
    server = (request) async {
      body = jsonDecode(request.body) as Map<String, dynamic>;
      return http.Response(
        jsonEncode({
          'id': 'bird-b',
          'user_id': 'user',
          'name': 'b',
          'species': 'bird',
          'is_active': true,
          'created_at': '2026-01-01T00:00:00Z',
          'updated_at': '2026-01-01T00:00:00Z',
        }),
        200,
      );
    };
    await pets.updatePet(petId: 'bird-b', birth: PetBirth.month(2025, 3));
    expect(body, {'birth_precision': 'month', 'birth_date': '2025-03-01'});

    await pets.updatePet(petId: 'bird-b', clearAdoptionDate: true);
    expect(body, {'adoption_date': null});
  });
}
