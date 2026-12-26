import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../daily_record/day_progress_storage.dart';
import '../export/export_file_store.dart';
import '../food/meal_service.dart';
import '../health_state/alert_limits_storage.dart';
import '../pet/pet_local_cache_service.dart';
import '../pet/pet_service.dart';
import '../records/month_cache.dart';
import '../storage/chat_storage_service.dart';
import '../storage/health_check_storage_service.dart';
import '../storage/local_image_storage_service.dart';
import '../sync/sync_service.dart';
import '../weight/weight_service.dart';

/// 이 휴대폰에 남은 한 계정의 데이터.
///
/// 기기에 새로 저장할 때 SharedPreferences 키에 사용자 ID나 새 ID를 넣으면 탈퇴 때
/// 저절로 지워진다. 다른 곳에 저장하거나 메모리에 들고 있으면 여기에 더한다.
class AccountLocalData {
  AccountLocalData._();

  static const accountKeyPrefix = 'account_';

  /// 로그아웃. 다음 사람에게 보이지 않게 치운다.
  ///
  /// 보내지 않은 기록과 이 휴대폰에만 있는 사진은 이 계정으로 다시 로그인할 때 쓰므로 남긴다.
  static Future<void> putAway(String? user) => _each([
        if (user != null) ...[
          () async => LocalImageStorageService.instance
              .keepForUser(user, also: await _photoOwners(await _birds())),
          () async => (await SharedPreferences.getInstance())
              .remove('$accountKeyPrefix$user'),
        ],
        ..._clearCaches,
      ]);

  /// 누구의 것인지 모르는 것이 다음 사람에게 보이지 않게 치운다. 같은 사람이면 서버에서
  /// 다시 받는다. 서버로 옮기지 않은 옛 대화, 보내지 않은 기록, 사진은 지우지 않는다.
  static Future<void> putAwayUnknown() => _each([
        () => LocalImageStorageService.instance.markOwnerUnknown(),
        ..._clearFetched,
      ]);

  /// 탈퇴. 이 계정의 것을 모두 지운다. 같은 휴대폰을 쓴 다른 계정의 보내지 않은 기록과
  /// 사진은 남긴다.
  static Future<void> erase(String user) async {
    var pets = <String>{};
    await _each([
      // 휴대폰에 저장한 목록에는 한 번이라도 고른 새만 있어, 서버에서 받아 둔 목록도 본다.
      () async => pets = await _birds(),
      () => SyncService.instance.discardUser(user, petIds: pets),
      () async => LocalImageStorageService.instance
          .deleteForUser(user, also: await _photoOwners(pets)),
      () => MealService.instance.clearLocal(),
      () => DayProgressStorage.instance.clear(),
      () => _removeKeys(user, pets),
      ..._clearCaches,
    ]);
  }

  /// 이 휴대폰이 아는 지금 사용자의 새.
  static Future<Set<String>> _birds() async => {
        for (final pet in PetService.instance.knownPets) pet.id,
        for (final pet in await PetLocalCacheService.instance.getPets()) pet.id,
      };

  /// 사진은 새나 건강 확인의 ID로 적혀 있다.
  static Future<Set<String>> _photoOwners(Set<String> birds) async => {
        ...birds,
        for (final bird in birds)
          for (final check
              in await HealthCheckStorageService.instance.getRecords(bird))
            check.id,
      };

  /// 로그인하면 서버에 있는 것을 쓴다.
  static final _clearCaches = <Future<void> Function()>[
    ..._clearFetched,
    () => ChatStorageService.instance.clearAllMessages(),
  ];

  /// 서버에서 다시 받을 수 있는 것.
  static final _clearFetched = <Future<void> Function()>[
    () async {
      PetService.instance.invalidateCache();
      WeightService.instance.clearAllRecords();
      MonthCache.instance.clear();
    },
    () => PetLocalCacheService.instance.clearAll(),
    () => HealthCheckStorageService.instance.clearAll(),
    () => AlertLimitsStorage.instance.clear(),
    () => ExportFileStore.instance.clear(),
  ];

  static Future<void> _removeKeys(String user, Set<String> pets) async {
    final prefs = await SharedPreferences.getInstance();
    final keys = prefs.getKeys();
    // 이미 서버에 올린 새의 옛 기록도 지운다. 전에 지운 새는 [pets]에 없기 때문이다.
    final ids = {
      user,
      ...pets,
      SyncService.defaultEntityId,
      for (final key in keys)
        if (key.startsWith(SyncService.uploadedKeyPrefix))
          key.substring(SyncService.uploadedKeyPrefix.length),
    };
    for (final key in keys) {
      if (key.split('_').any(ids.contains) && key != SyncService.defaultMigratedKey) {
        await prefs.remove(key);
      }
    }
  }

  /// 하나가 실패해도 나머지는 치운다.
  static Future<void> _each(List<Future<void> Function()> steps) async {
    for (final step in steps) {
      try {
        await step();
      } catch (e) {
        if (kDebugMode) debugPrint('[AccountLocalData] $e');
      }
    }
  }
}
