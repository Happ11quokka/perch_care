import '../../models/registered_food.dart';
import '../api/api_client.dart';
import '../api/token_service.dart';
import '../sync/local_changes.dart';
import '../sync/sync_service.dart';
import '../sync/synced_list.dart';

/// 등록한 사료의 서버 API와 기기 저장. 기기에는 사용자마다 따로 둔다.
class RegisteredFoodService {
  RegisteredFoodService._();
  static final instance = RegisteredFoodService._();

  final _api = ApiClient.instance;

  /// 이 휴대폰의 기록 주인의 목록. 로그인이 풀린 동안에도 그 사람의 목록이다.
  SyncedList<RegisteredFood> get local => SyncedList(
        'registered_foods_${TokenService.instance.ownerId ?? ''}',
        fromJson: RegisteredFood.fromJson,
        changes: LocalChanges(
          idOf: (food) => food.id,
          toJson: (food) => food.toJson(),
          apply: (_, item) =>
              item.isDelete ? null : RegisteredFood.fromJson(item.payload),
        ),
      );

  /// 서버 목록을 받아 기기 목록을 바꾼다. 아직 보내지 않은 등록과 삭제는 남긴다.
  Future<List<RegisteredFood>> refresh() => local.refresh(
        unsent: () => SyncService.instance.getPendingItems(
          SyncService.registeredFoodType,
          SyncService.noPet,
        ),
        fetch: () async => [
          for (final json in await _api.get('/registered-foods/') as List)
            RegisteredFood.fromJson(json as Map<String, dynamic>),
        ],
      );

  /// 큐에 쌓인 등록을 보낸다. 같은 ID를 다시 보내도 한 번만 저장된다.
  Future<void> post(Map<String, dynamic> body) =>
      _api.post('/registered-foods/', body: body);

  Future<void> delete(String id) async {
    try {
      await _api.delete('/registered-foods/$id');
    } on ApiException catch (e) {
      // 이미 지웠거나, 등록을 보내기 전에 지워서 서버에 없다.
      if (e.statusCode != 404) rethrow;
    }
  }
}
