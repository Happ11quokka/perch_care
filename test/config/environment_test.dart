import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:perch_care/src/config/environment.dart';

void main() {
  tearDown(dotenv.clean);

  test('시험용 서버에 붙은 앱만 시험용으로 본다', () {
    bool at(String url) {
      dotenv.testLoad(fileInput: 'API_BASE_URL=$url');
      return Environment.isTestServer;
    }

    expect(at('https://perchcare-staging.up.railway.app/api/v1'), isTrue);
    expect(at('http://localhost:8000/api/v1'), isTrue);
    expect(at('https://perchcare-production.up.railway.app/api/v1'), isFalse);
  });
}
