import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../bhi/bhi_service.dart';
import '../records/month_cache.dart';
import '../storage/health_check_storage_service.dart';
import '../storage/local_image_storage_service.dart';
import '../sync/sync_service.dart';
import '../weight/weight_service.dart';

/// 이 휴대폰에 남은 한 마리의 데이터. 계정 전체는 `AccountLocalData`가 치운다.
///
/// 기기에 새로 저장할 때 SharedPreferences 키에 새 ID를 넣으면 새를 지울 때 저절로
/// 지워진다. 다른 곳에 저장하거나 메모리에 들고 있으면 여기에 더한다.
class BirdLocalData {
  BirdLocalData._();

  /// 지운 새의 것을 모두 치운다. 아직 보내지 않은 기록도 보낼 곳이 없으니 함께 버린다.
  static Future<void> erase(String petId) => _each([
    () => SyncService.instance.discardPet(petId),
    () => WeightService.instance.forgetPet(petId),
    () async {
      MonthCache.instance.clear();
      BhiService.instance.invalidateCache();
    },
    // 사진의 이름은 아래에서 지우는 목록에만 있어 먼저 지운다.
    () => _deletePhotos(petId),
    () => _removeKeys(petId),
  ]);

  static Future<void> _deletePhotos(String petId) async {
    final images = LocalImageStorageService.instance;
    await images.deleteImage(
      ownerType: ImageOwnerType.petProfile,
      ownerId: petId,
    );
    for (final check in await HealthCheckStorageService.instance.getRecords(
      petId,
    )) {
      await images.deleteImage(
        ownerType: ImageOwnerType.healthCheck,
        ownerId: check.id,
      );
    }
  }

  /// 두 마리와 나눈 대화의 키에는 ID 둘이 `+`로 이어져 있다.
  static Future<void> _removeKeys(String petId) async {
    final prefs = await SharedPreferences.getInstance();
    for (final key in prefs.getKeys()) {
      if (key.split(RegExp('[_+]')).contains(petId)) await prefs.remove(key);
    }
  }

  /// 하나가 실패해도 나머지는 치운다.
  static Future<void> _each(List<Future<void> Function()> steps) async {
    for (final step in steps) {
      try {
        await step();
      } catch (e) {
        if (kDebugMode) debugPrint('[BirdLocalData] $e');
      }
    }
  }
}
