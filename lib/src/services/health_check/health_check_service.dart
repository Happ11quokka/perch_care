import 'dart:typed_data';
import '../api/api_client.dart';

/// AI 건강 체크 서비스
class HealthCheckService {
  HealthCheckService._();
  static final instance = HealthCheckService._();

  final _api = ApiClient.instance;

  /// 건강 체크 기록 삭제
  Future<void> deleteHealthCheck(String checkId, {required String petId}) async {
    await _api.delete('/pets/$petId/health-checks/$checkId');
  }

  /// 사진 확인. [target]은 보호자가 부위를 직접 고를 때만 보낸다.
  Future<Map<String, dynamic>> checkPhoto({
    required String petId,
    required Uint8List imageBytes,
    required String language,
    String? target,
  }) async {
    final response = await _api.uploadMultipart(
      '/pets/$petId/photo-checks',
      fields: {
        'language': language,
        if (target != null) 'target': target,
      },
      fileBytes: imageBytes,
      fileName: 'photo.jpg',
      timeout: const Duration(seconds: 60),
    );
    return response as Map<String, dynamic>;
  }
}
