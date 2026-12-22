import '../models/shelter.dart';
import '../services/api/api_client.dart';
import '../services/shelter/shelter_link.dart';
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

  /// [device]를 내 쉼터로 등록하고 기기에 토큰을 넘긴다. 이미 내 것이면 토큰만 바뀐다.
  /// 다른 사람의 것이면 [ShelterTakenException].
  Future<Shelter> register(NearbyShelter device);

  /// 이 쉼터를 쓰는 새를 통째로 바꾼다.
  Future<Shelter> setBirds(String shelterId, List<String> petIds);
}

class ShelterRepositoryImpl implements ShelterRepository {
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
}
