import '../models/ai_quota.dart';
import '../services/api/api_client.dart';

abstract class AiQuotaRepository {
  Future<AiQuota> fetch();
}

class AiQuotaRepositoryImpl implements AiQuotaRepository {
  @override
  Future<AiQuota> fetch() async {
    // 스플래시가 ApiClient를 다시 만들기 때문에 호출할 때 가져온다.
    final response = await ApiClient.instance.get('/ai/quota');
    return AiQuota.fromJson(response as Map<String, dynamic>);
  }
}
