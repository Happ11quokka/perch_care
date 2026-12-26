import '../models/photo_check.dart';
import '../services/api/api_client.dart';

/// 사진을 보낸다. 서버가 받지 않으면 [PhotoRefused]를 던진다.
Future<T> sendPhoto<T>(Future<T> Function() send) async {
  try {
    return await send();
  } on ApiException catch (e) {
    throw PhotoRefused(switch (e.statusCode) {
      413 => PhotoCheckError.tooLarge,
      400 => PhotoCheckError.unreadable,
      429 => PhotoCheckError.tooManyRequests,
      _ => PhotoCheckError.failed,
    });
  }
}
