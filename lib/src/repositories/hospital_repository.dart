import '../models/hospital.dart';
import '../services/api/api_client.dart';

abstract class HospitalRepository {
  /// 전국 목록. 고른 지역이나 위치는 보내지 않는다. 주소에 넣으면 서버의 접속 기록에
  /// 남기 때문이다.
  Future<HospitalDirectory> fetchAll();

  /// 틀린 정보를 알린다. 하루 한도를 넘으면 [ApiException] 429.
  Future<void> report({
    required String hospitalId,
    required HospitalReportKind kind,
    String? detail,
  });
}

class HospitalRepositoryImpl implements HospitalRepository {
  HospitalRepositoryImpl({ApiClient? api}) : _api = api ?? ApiClient.instance;

  final ApiClient _api;

  @override
  Future<HospitalDirectory> fetchAll() async {
    final json = await _api.get('/hospitals/');
    return HospitalDirectory.fromJson(
      json as Map<String, dynamic>,
      receivedAt: DateTime.now(),
    );
  }

  @override
  Future<void> report({
    required String hospitalId,
    required HospitalReportKind kind,
    String? detail,
  }) =>
      _api.post(
        '/hospitals/$hospitalId/reports',
        body: {'kind': kind.code, 'detail': ?detail},
      );
}
