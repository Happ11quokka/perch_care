import 'package:flutter/foundation.dart';

import '../models/friend.dart';
import '../services/api/api_client.dart';
import '../services/api/token_service.dart';

/// 그런 코드나 요청이 없다. 막혔거나 탈퇴한 사람도 서버가 구별해 주지 않는다.
class FriendNotFound implements Exception {
  const FriendNotFound();
}

/// 정해진 횟수를 넘었다.
class FriendLimitReached implements Exception {
  const FriendLimitReached();
}

/// 둘 중 한 명의 친구가 가득 찼다.
class FriendsFull implements Exception {
  const FriendsFull();
}

/// 친구. 기기에 저장하지 않는다.
///
/// 답할 요청이나 코드가 없으면 [FriendNotFound], 횟수를 넘으면 [FriendLimitReached],
/// 더 친구가 될 수 없으면 [FriendsFull]을 던진다.
abstract class FriendRepository {
  /// 로그인한 사용자. 바뀌면 알린다.
  ValueListenable<String?> get currentUserId;

  Future<Friends> fetch();

  /// 내 친구 코드 (`PERCH-7K2Q`).
  Future<String> myCode();
  Future<String> changeCode();

  Future<FoundPerson> search(String code);

  /// 요청을 보내고 그 뒤의 관계를 돌려준다. 상대가 먼저 요청했으면 바로 친구다.
  Future<FriendRelation> request(String code);

  Future<Friend> accept(String requestId);
  Future<void> decline(String requestId);

  /// 거절하고, 서로 찾거나 요청할 수 없게 한다.
  Future<void> block(String requestId);
  Future<void> unblock(String userId);
}

class FriendRepositoryImpl implements FriendRepository {
  // 스플래시가 ApiClient를 다시 만들기 때문에 호출할 때 가져온다.
  ApiClient get _api => ApiClient.instance;

  @override
  ValueListenable<String?> get currentUserId =>
      TokenService.instance.currentUserId;

  Future<T> _call<T>(Future<T> Function() send) async {
    try {
      return await send();
    } on ApiException catch (e) {
      throw switch (e.statusCode) {
        404 => const FriendNotFound(),
        409 => const FriendsFull(),
        429 => const FriendLimitReached(),
        _ => e,
      };
    }
  }

  Future<Map<String, dynamic>> _post(String path, [Map<String, dynamic>? body]) =>
      _call(() async =>
          await _api.post('/friends$path', body: body) as Map<String, dynamic>);

  @override
  Future<Friends> fetch() async =>
      Friends.fromJson(await _api.get('/friends/') as Map<String, dynamic>);

  @override
  Future<String> myCode() async =>
      (await _api.get('/friends/code') as Map<String, dynamic>)['code']
          as String;

  @override
  Future<String> changeCode() async =>
      (await _post('/code'))['code'] as String;

  @override
  Future<FoundPerson> search(String code) async =>
      FoundPerson.fromJson(await _post('/search', {'code': code}));

  @override
  Future<FriendRelation> request(String code) async =>
      friendRelation((await _post('/requests', {'code': code}))['relation']);

  @override
  Future<Friend> accept(String requestId) async =>
      Friend.fromJson(await _post('/requests/$requestId/accept'));

  @override
  Future<void> decline(String requestId) =>
      _call(() => _api.post('/friends/requests/$requestId/decline'));

  @override
  Future<void> block(String requestId) =>
      _call(() => _api.post('/friends/requests/$requestId/block'));

  @override
  Future<void> unblock(String userId) =>
      _call(() => _api.delete('/friends/blocked/$userId'));
}
