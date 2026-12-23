import 'package:flutter_test/flutter_test.dart';
import 'package:perch_care/src/utils/credential_rules.dart';

void main() {
  test('이메일은 서버가 받는 것만 보낸다', () {
    for (final email in ['a@b.co', "o'hara+bird@mail.example.kr"]) {
      expect(isValidEmail(email), isTrue, reason: email);
    }
    for (final email in ['a@b', 'a b@c.co', 'a,b@c.co', '<a@b.co>', 'a@b.co;']) {
      expect(isValidEmail(email), isFalse, reason: email);
    }
  });
}
