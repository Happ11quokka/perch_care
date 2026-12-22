import 'dart:typed_data';

import '../models/health_check_record.dart';
import '../models/photo_check.dart';
import '../services/api/api_client.dart';
import '../services/health_check/health_check_service.dart';
import '../services/photo/photo_picker.dart';
import '../services/storage/health_check_storage_service.dart';
import '../services/storage/local_image_storage_service.dart';
import 'photo_refusal.dart';

/// 건강체크(AI 비전 분석) Repository.
///
/// ViewModel/Screen은 이 인터페이스만 보고 `HealthCheckService` /
/// `HealthCheckStorageService` / `LocalImageStorageService`를 직접 호출하지 않는다.
abstract class HealthCheckRepository {
  /// 카메라나 앨범에서 사진 한 장을 받는다. 취소하면 null, 권한이 없으면
  /// [PhotoAccessDeniedException].
  Future<Uint8List?> pickPhoto(String petId, {required bool fromCamera});

  /// 카메라를 쓰는 동안 앱이 꺼져 돌려받지 못한 이 새의 사진. 없으면 null.
  Future<Uint8List?> recoverPhoto(String petId);

  /// 사진 확인. [target]을 빼면 서버가 부위를 정한다. 부위를 바꿀 때는 **같은 바이트**를
  /// 다시 보낸다. 그래야 서버가 같은 사진으로 알아보고 횟수를 더 쓰지 않는다.
  /// 서버가 사진을 받지 않으면 [PhotoRefused].
  Future<PhotoCheckOutcome> checkPhoto({
    required String petId,
    required Uint8List imageBytes,
    required String language,
    PhotoTarget? target,
  });

  /// 서버 우선 조회 + 로컬 캐시 갱신. 서버 실패 시 로컬 캐시로 폴백.
  Future<List<HealthCheckRecord>> loadHistory(String petId);

  /// 결과와 사진을 서버와 이 휴대폰에서 지운다. 서버가 지우지 못했으면 예외를 던지고
  /// 휴대폰의 것도 남긴다.
  Future<void> delete(HealthCheckRecord record);
}

class HealthCheckRepositoryImpl implements HealthCheckRepository {
  HealthCheckRepositoryImpl({
    HealthCheckService? service,
    HealthCheckStorageService? storage,
    LocalImageStorageService? imageStorage,
    PhotoPicker? picker,
  })  : _picker = picker ?? PhotoPicker(),
        _service = service ?? HealthCheckService.instance,
        _storage = storage ?? HealthCheckStorageService.instance,
        _imageStorage = imageStorage ?? LocalImageStorageService.instance;

  final PhotoPicker _picker;
  final HealthCheckService _service;
  final HealthCheckStorageService _storage;
  final LocalImageStorageService _imageStorage;

  @override
  Future<Uint8List?> pickPhoto(String petId, {required bool fromCamera}) =>
      _picker.pick(fromCamera: fromCamera, purpose: _purpose(petId));

  @override
  Future<Uint8List?> recoverPhoto(String petId) =>
      _picker.recover(purpose: _purpose(petId));

  static String _purpose(String petId) => 'check $petId';

  @override
  Future<PhotoCheckOutcome> checkPhoto({
    required String petId,
    required Uint8List imageBytes,
    required String language,
    PhotoTarget? target,
  }) async {
    final outcome = PhotoCheckOutcome.fromJson(await sendPhoto(
      () => _service.checkPhoto(
        petId: petId,
        imageBytes: imageBytes,
        language: language,
        target: target?.key,
      ),
    ));
    // 서버에 이미 저장됐다. 오프라인에서 지난 결과를 볼 수 있게 한 줄만 남긴다.
    if (outcome is PhotoChecked) await _storage.saveRecord(outcome.record);
    return outcome;
  }

  @override
  Future<List<HealthCheckRecord>> loadHistory(String petId) async {
    try {
      final serverRecords = await _storage.fetchFromServer(petId);
      await _storage.syncWithServer(petId);
      return serverRecords;
    } catch (_) {
      return _storage.getRecords(petId);
    }
  }

  @override
  Future<void> delete(HealthCheckRecord record) async {
    final petId = record.petId;
    if (petId != null) {
      try {
        await _service.deleteHealthCheck(record.id, petId: petId);
      } on ApiException catch (e) {
        if (e.statusCode != 404) rethrow; // 404면 이미 지운 것이다
      }
    }
    await _storage.deleteRecord(petId, record.id);
    await _imageStorage.deleteImage(
      ownerType: ImageOwnerType.healthCheck,
      ownerId: record.id,
    );
  }
}
