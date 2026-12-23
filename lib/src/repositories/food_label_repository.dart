import 'dart:typed_data';

import '../models/food_label.dart';
import '../services/food/food_label_service.dart';
import '../services/photo/photo_picker.dart';
import 'photo_refusal.dart';

/// 사료 성분표 읽기. 사진은 기기에도 서버에도 남기지 않는다.
abstract class FoodLabelRepository {
  /// 카메라나 앨범에서 사진 한 장을 받는다. 취소하면 null, 권한이 없으면
  /// `PhotoAccessDeniedException`.
  Future<Uint8List?> pickPhoto({required bool fromCamera});

  /// 오늘 몇 번 더 읽을 수 있는지.
  Future<FoodLabelUsage> fetchUsage();

  /// 같은 바이트를 다시 보내면 서버가 읽어 둔 값을 주고 횟수를 더 쓰지 않는다.
  /// 서버가 사진을 받지 않으면 [PhotoRefused].
  Future<FoodLabelReading> read(Uint8List photo);
}

class FoodLabelRepositoryImpl implements FoodLabelRepository {
  FoodLabelRepositoryImpl({FoodLabelService? service, PhotoPicker? picker})
      : _service = service ?? FoodLabelService.instance,
        _picker = picker ?? PhotoPicker();

  final FoodLabelService _service;
  final PhotoPicker _picker;

  @override
  Future<Uint8List?> pickPhoto({required bool fromCamera}) =>
      _picker.pick(fromCamera: fromCamera);

  @override
  Future<FoodLabelUsage> fetchUsage() async =>
      FoodLabelUsage.fromJson(await _service.fetchUsage());

  @override
  Future<FoodLabelReading> read(Uint8List photo) async =>
      FoodLabelReading.fromJson(await sendPhoto(() => _service.read(photo)));
}
