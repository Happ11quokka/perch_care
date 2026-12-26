import 'package:shared_preferences/shared_preferences.dart';

import '../models/nearby_shelter.dart';
import '../models/shelter.dart';
import '../models/shelter_reading.dart';
import '../services/api/api_client.dart';
import '../services/shelter/shelter_link.dart';
import '../services/sync/sync_service.dart';
import '../utils/device_timezone.dart';

/// 다른 계정에 등록된 쉼터다.
class ShelterTakenException implements Exception {
  const ShelterTakenException();
}

/// 서버에 등록된 내 쉼터.
///
/// 와이파이 비밀번호는 여기로 오지 않는다. 휴대폰에서 기기로 바로 간다([NearbyShelter]).
abstract class ShelterRepository {
  Future<List<Shelter>> getMine();

  /// 쉼터를 집 와이파이에 연결해야 하는지. 아니면 와이파이 단계를 건너뛴다.
  bool get usesWifi;

  /// 연결을 기다리는 가까운 쉼터. 없으면 빈 목록이다.
  Future<List<NearbyShelter>> findNearby();

  /// [device]를 내 쉼터로 등록하고 기기에 토큰을 넘긴다. 이미 내 것이면 토큰만 바뀐다.
  /// 다른 사람의 것이면 [ShelterTakenException].
  Future<Shelter> register(NearbyShelter device);

  /// 이 쉼터를 쓰는 새를 통째로 바꾼다.
  Future<Shelter> setBirds(String shelterId, List<String> petIds);

  /// 누구인지 물을 때와 배터리가 부족할 때의 알림을 켜고 끈다.
  Future<Shelter> setAlerts(String shelterId, bool enabled);

  /// 연결을 끊는다. 지난 체중 기록은 남는다.
  Future<void> unlink(String shelterId);

  /// 어느 새인지 물어볼 측정. 최근 것이 먼저다.
  Future<List<ShelterQuestion>> getQuestions();

  /// 최근 30일의 측정과 뺀 측정 모두. 최근 것이 먼저다.
  Future<List<ShelterReading>> getReadings();

  /// 측정을 [from]에서 [to]로 바꾼다. [from]이 null이면 아직 모르던 값이고, [to]가
  /// null이면 어느 새의 기록에도 넣지 않는다.
  ///
  /// 그사이 다른 기기에서 바꾼 측정이 있으면 그것은 그대로 두고 false를 돌려준다.
  Future<bool> setReadingBird(
    List<String> readingIds, {
    required String? from,
    required String? to,
  });

  /// 뺀 측정을 다시 넣는다. 어느 새도 아니라고 했던 측정은 다시 물어보게 된다.
  Future<void> restoreReading(String readingId);

  /// 이 새의 [day] 첫 체중을 기록 탭에서 이미 봤는지. 이 휴대폰에만 남는다.
  Future<bool> sawFirstWeight(String petId, DateTime day);
  Future<void> rememberFirstWeight(String petId, DateTime day);
}

class ShelterRepositoryImpl implements ShelterRepository {
  ShelterRepositoryImpl(this._link);

  final ShelterLink _link;

  @override
  bool get usesWifi => _link.usesWifi;

  @override
  Future<List<NearbyShelter>> findNearby() => _link.scan();

  // 스플래시가 ApiClient를 다시 만들기 때문에 호출할 때 가져온다.
  ApiClient get _api => ApiClient.instance;

  @override
  Future<List<Shelter>> getMine() async => [
    for (final json in await _api.get('/shelters/') as List)
      Shelter.fromJson(json as Map<String, dynamic>),
  ];

  @override
  Future<Shelter> register(NearbyShelter device) async {
    final asked = await _api.post('/shelters/claim-challenge');
    final challenge = (asked as Map<String, dynamic>)['challenge'] as String;
    final Map<String, dynamic> claimed;
    try {
      claimed =
          await _api.post(
                '/shelters/claim',
                body: {
                  'serial': device.serial,
                  'challenge': challenge,
                  'proof': await device.prove(challenge),
                  // 쉼터가 있는 곳의 시간대. 잰 날짜를 이것으로 정한다.
                  'timezone': await currentDeviceTimezone(),
                },
              )
              as Map<String, dynamic>;
    } on ApiException catch (e) {
      if (e.statusCode == 409) throw const ShelterTakenException();
      rethrow;
    }
    await device.register(
      token: claimed['device_token'] as String,
      claimId: claimed['claim_id'] as String,
    );
    return Shelter.fromJson(claimed['shelter'] as Map<String, dynamic>);
  }

  @override
  Future<Shelter> setBirds(String shelterId, List<String> petIds) async =>
      Shelter.fromJson(
        await _api.put('/shelters/$shelterId/birds', body: {'pet_ids': petIds})
            as Map<String, dynamic>,
      );

  @override
  Future<Shelter> setAlerts(String shelterId, bool enabled) async =>
      Shelter.fromJson(
        await _api.put('/shelters/$shelterId/alerts', body: {'enabled': enabled})
            as Map<String, dynamic>,
      );

  @override
  Future<void> unlink(String shelterId) => _api.delete('/shelters/$shelterId');

  @override
  Future<List<ShelterQuestion>> getQuestions() async => [
    for (final json in await _api.get('/shelters/questions') as List)
      ShelterQuestion.fromJson(json as Map<String, dynamic>),
  ];

  @override
  Future<List<ShelterReading>> getReadings() async => [
    for (final json in await _api.get('/shelters/readings') as List)
      ShelterReading.fromJson(json as Map<String, dynamic>),
  ];

  @override
  Future<bool> setReadingBird(
    List<String> readingIds, {
    required String? from,
    required String? to,
  }) async {
    final body = {
      'reading_ids': readingIds,
      'from_pet_id': from,
      'to_pet_id': to,
    };
    final result = await _api.put('/shelters/readings/bird', body: body);
    return ((result as Map<String, dynamic>)['skipped'] as List).isEmpty;
  }

  @override
  Future<void> restoreReading(String readingId) async {
    await _api.put(
      '/shelters/readings/restore',
      body: {
        'reading_ids': [readingId],
      },
    );
  }

  // 키에 새 ID가 있어 새를 지우거나 탈퇴하면 함께 지워진다.
  static String _seenKey(String petId) => 'shelter_first_weight_seen_$petId';

  @override
  Future<bool> sawFirstWeight(String petId, DateTime day) async =>
      (await SharedPreferences.getInstance()).getString(_seenKey(petId)) ==
      SyncService.dateKey(day);

  @override
  Future<void> rememberFirstWeight(String petId, DateTime day) async =>
      (await SharedPreferences.getInstance()).setString(
        _seenKey(petId),
        SyncService.dateKey(day),
      );
}
