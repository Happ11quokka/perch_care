import 'dart:typed_data';

import '../api/api_client.dart';

/// 사료 성분표 읽기 API. 서버는 사진을 저장하지 않는다.
class FoodLabelService {
  FoodLabelService._();
  static final instance = FoodLabelService._();

  static const String _path = '/food-label-readings/';

  final _api = ApiClient.instance;

  Future<Map<String, dynamic>> fetchUsage() async =>
      await _api.get(_path) as Map<String, dynamic>;

  Future<Map<String, dynamic>> read(Uint8List photo) async =>
      await _api.uploadMultipart(
        _path,
        fields: const {},
        fileBytes: photo,
        fileName: 'label.jpg',
        // 서버는 읽는 데 40초까지 쓴다. 나머지는 사진을 올리는 시간이다.
        timeout: const Duration(seconds: 90),
      ) as Map<String, dynamic>;
}
