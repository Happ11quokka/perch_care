import 'package:flutter_test/flutter_test.dart';
import 'package:perch_care/src/models/photo_check.dart';
import 'package:perch_care/src/repositories/photo_refusal.dart';
import 'package:perch_care/src/services/api/api_client.dart';

void main() {
  for (final (code, reason) in [
    (413, PhotoCheckError.tooLarge),
    (400, PhotoCheckError.unreadable),
    (429, PhotoCheckError.tooManyRequests),
    (500, PhotoCheckError.failed),
  ]) {
    test('서버의 $code은 ${reason.name}이다', () {
      expect(
        sendPhoto(() async => throw ApiException(statusCode: code, message: '')),
        throwsA(isA<PhotoRefused>().having((e) => e.reason, 'reason', reason)),
      );
    });
  }
}
