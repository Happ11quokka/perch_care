import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';

import 'package:perch_care/src/models/health_check_record.dart';
import 'package:perch_care/src/repositories/health_check_repository.dart';
import 'package:perch_care/src/services/api/api_client.dart';
import 'package:perch_care/src/services/health_check/health_check_service.dart';
import 'package:perch_care/src/services/storage/health_check_storage_service.dart';
import 'package:perch_care/src/services/storage/local_image_storage_service.dart';

class MockHealthCheckService extends Mock implements HealthCheckService {}

class MockHealthCheckStorageService extends Mock
    implements HealthCheckStorageService {}

class MockLocalImageStorageService extends Mock
    implements LocalImageStorageService {}

HealthCheckRecord _record({String? petId, String id = 'rec-1'}) {
  return HealthCheckRecord(
    id: id,
    petId: petId,
    mode: 'full_body',
    imageUrl: null,
    result: const {'overall_status': 'normal'},
    confidenceScore: 0.9,
    status: 'normal',
    checkedAt: DateTime(2026, 7, 1),
  );
}

void main() {
  late MockHealthCheckService service;
  late MockHealthCheckStorageService storage;
  late MockLocalImageStorageService imageStorage;
  late HealthCheckRepository repo;

  setUpAll(() {
    registerFallbackValue(_record());
    registerFallbackValue(Uint8List(0));
  });

  setUp(() {
    service = MockHealthCheckService();
    storage = MockHealthCheckStorageService();
    imageStorage = MockLocalImageStorageService();
    repo = HealthCheckRepositoryImpl(
      service: service,
      storage: storage,
      imageStorage: imageStorage,
    );
  });

  group('loadHistory', () {
    test('server success returns server records and refreshes cache',
        () async {
      final serverRecords = [_record(petId: 'pet-1', id: 'server-1')];
      when(() => storage.fetchFromServer('pet-1'))
          .thenAnswer((_) async => serverRecords);
      when(() => storage.syncWithServer('pet-1')).thenAnswer((_) async {});

      final result = await repo.loadHistory('pet-1');

      expect(result, serverRecords);
      verify(() => storage.fetchFromServer('pet-1')).called(1);
      verify(() => storage.syncWithServer('pet-1')).called(1);
      verifyNever(() => storage.getRecords(any()));
    });

    test('server failure falls back to local cache', () async {
      when(() => storage.fetchFromServer('pet-1'))
          .thenThrow(Exception('network error'));
      final localRecords = [_record(petId: 'pet-1', id: 'local-1')];
      when(() => storage.getRecords('pet-1'))
          .thenAnswer((_) async => localRecords);

      final result = await repo.loadHistory('pet-1');

      expect(result, localRecords);
      verify(() => storage.getRecords('pet-1')).called(1);
      verifyNever(() => storage.syncWithServer(any()));
    });

    test('syncWithServer failure (after successful fetch) still falls back '
        'to local cache', () async {
      final serverRecords = [_record(petId: 'pet-1', id: 'server-1')];
      when(() => storage.fetchFromServer('pet-1'))
          .thenAnswer((_) async => serverRecords);
      when(() => storage.syncWithServer('pet-1'))
          .thenThrow(Exception('sync failed'));
      final localRecords = [_record(petId: 'pet-1', id: 'local-1')];
      when(() => storage.getRecords('pet-1'))
          .thenAnswer((_) async => localRecords);

      final result = await repo.loadHistory('pet-1');

      expect(result, localRecords);
    });
  });

  group('delete', () {
    test('with petId: deletes local record, local image, and server record',
        () async {
      final record = _record(petId: 'pet-1', id: 'rec-1');
      when(() => storage.deleteRecord('pet-1', 'rec-1'))
          .thenAnswer((_) async {});
      when(() => imageStorage.deleteImage(
            ownerType: any(named: 'ownerType'),
            ownerId: any(named: 'ownerId'),
          )).thenAnswer((_) async {});
      when(() => service.deleteHealthCheck('rec-1', petId: 'pet-1'))
          .thenAnswer((_) async {});

      await repo.delete(record);

      verify(() => storage.deleteRecord('pet-1', 'rec-1')).called(1);
      verify(() => imageStorage.deleteImage(
            ownerType: ImageOwnerType.healthCheck,
            ownerId: 'rec-1',
          )).called(1);
      verify(() => service.deleteHealthCheck('rec-1', petId: 'pet-1'))
          .called(1);
    });

    test('서버가 지우지 못하면 휴대폰의 것도 남기고 알린다', () async {
      when(() => service.deleteHealthCheck('rec-1', petId: 'pet-1'))
          .thenThrow(Exception('server error'));

      await expectLater(
        repo.delete(_record(petId: 'pet-1', id: 'rec-1')),
        throwsException,
      );
      verifyNever(() => storage.deleteRecord(any(), any()));
      verifyNever(() => imageStorage.deleteImage(
            ownerType: any(named: 'ownerType'),
            ownerId: any(named: 'ownerId'),
          ));
    });

    test('서버에 이미 없는 결과는 휴대폰에서도 지운다', () async {
      when(() => service.deleteHealthCheck('rec-1', petId: 'pet-1'))
          .thenThrow(ApiException(statusCode: 404, message: 'gone'));
      when(() => storage.deleteRecord('pet-1', 'rec-1'))
          .thenAnswer((_) async {});
      when(() => imageStorage.deleteImage(
            ownerType: any(named: 'ownerType'),
            ownerId: any(named: 'ownerId'),
          )).thenAnswer((_) async {});

      await repo.delete(_record(petId: 'pet-1', id: 'rec-1'));
      verify(() => storage.deleteRecord('pet-1', 'rec-1')).called(1);
    });

    test('with null petId (food/global mode): skips server delete',
        () async {
      final record = _record(petId: null, id: 'rec-2');
      when(() => storage.deleteRecord(null, 'rec-2')).thenAnswer((_) async {});
      when(() => imageStorage.deleteImage(
            ownerType: any(named: 'ownerType'),
            ownerId: any(named: 'ownerId'),
          )).thenAnswer((_) async {});

      await repo.delete(record);

      verify(() => storage.deleteRecord(null, 'rec-2')).called(1);
      verify(() => imageStorage.deleteImage(
            ownerType: ImageOwnerType.healthCheck,
            ownerId: 'rec-2',
          )).called(1);
      verifyNever(() => service.deleteHealthCheck(any(), petId: any(named: 'petId')));
    });
  });

}
