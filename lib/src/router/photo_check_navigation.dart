import 'package:flutter/widgets.dart';
import 'package:go_router/go_router.dart';

import '../services/storage/health_check_storage_service.dart';
import 'routes/health_check_routes.dart';

/// 사진 확인을 마치고 돌아온 결과.
class PhotoCheckReturn {
  const PhotoCheckReturn({this.record, this.askAngbaksa = false});

  /// 마지막 결과. 결과 없이 끝났으면(한도, 흐린 사진) null.
  final HealthCheckRecord? record;

  /// 앵박사에게 묻는 버튼으로 끝냈다. 대화를 여는 일은 부른 쪽이 한다.
  final bool askAngbaksa;
}

/// 사진 확인을 연다. 결과 없이 닫으면 null이다.
Future<PhotoCheckReturn?> openPhotoCheck(
  BuildContext context, {
  required String petId,
}) {
  return context.pushNamed<PhotoCheckReturn>(
    photoCheckRouteName,
    queryParameters: {'petId': petId},
  );
}
