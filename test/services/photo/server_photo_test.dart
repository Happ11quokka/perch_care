// 서버의 사진은 로그인 정보를 붙여 받고, 한 번 받은 것은 토큰이 바뀌어도 다시 받지 않는다.
import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:perch_care/src/services/api/api_client.dart';
import 'package:perch_care/src/services/api/token_service.dart';
import 'package:perch_care/src/services/photo/server_photo.dart';

final _pixel = base64Decode(
  'iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAYAAAAfFcSJAAAADUlEQVR42mNk+M9QDwADhgGAWjR9awAAAABJRU5ErkJggg==',
);

void main() {
  final binding = TestWidgetsFlutterBinding.ensureInitialized();
  final asked = <(String path, String? auth)>[];
  late String valid;
  late bool offline;

  setUpAll(() {
    FlutterSecureStorage.setMockInitialValues({});
    dotenv.testLoad(fileInput: 'API_BASE_URL=https://photo.invalid/api/v1');
  });

  setUp(() async {
    asked.clear();
    valid = 'old';
    offline = false;
    binding.imageCache
      ..clear()
      ..clearLiveImages();
    await TokenService.instance.init();
    await TokenService.instance
        .saveTokens(accessToken: 'old', refreshToken: 'refresh');
    http.runWithClient(
      ApiClient.initialize,
      () => MockClient((request) async {
        if (offline) throw http.ClientException('offline');
        if (request.url.path.endsWith('/auth/refresh')) {
          return http.Response(
            jsonEncode({'access_token': valid, 'refresh_token': 'next'}),
            200,
          );
        }
        final auth = request.headers['Authorization'];
        asked.add((request.url.path, auth));
        return auth == 'Bearer $valid'
            ? http.Response.bytes(_pixel, 200)
            : http.Response('{"detail":"expired"}', 401);
      }),
    );
  });

  Future<bool> show(WidgetTester tester, {String name = 'a.jpg'}) async {
    var failed = false;
    await tester.pumpWidget(const SizedBox());
    await tester.runAsync(() async {
      await tester.pumpWidget(
        Image(
          image: ServerPhoto.sized('/uploads/health-check-images/me/$name', 56),
          errorBuilder: (_, _, _) {
            failed = true;
            return const SizedBox();
          },
        ),
      );
      await Future<void>.delayed(const Duration(milliseconds: 100));
      await tester.pump();
    });
    return !failed;
  }

  const path = '/api/v1/photos/health-check-images/me/a.jpg';

  testWidgets('로그인 정보를 붙여 주인만 여는 주소에서 받는다', (tester) async {
    expect(await show(tester), isTrue);
    expect(asked, [(path, 'Bearer old')]);
  });

  testWidgets('화면을 다시 열거나 토큰이 바뀌어도 받은 사진을 쓴다', (tester) async {
    await show(tester);
    await show(tester);
    await tester.runAsync(
      () => TokenService.instance
          .saveTokens(accessToken: 'new', refreshToken: 'next'),
    );
    valid = 'new';
    expect(await show(tester), isTrue);
    expect(asked, hasLength(1));

    expect(await show(tester, name: 'b.jpg'), isTrue);
    expect(asked.last.$2, 'Bearer new');
  });

  testWidgets('토큰이 끝났으면 갱신하고 이어서 받는다', (tester) async {
    valid = 'new';
    expect(await show(tester), isTrue);
    expect(asked, [(path, 'Bearer old'), (path, 'Bearer new')]);
  });

  testWidgets('받지 못했으면 다음에 열 때 다시 받는다', (tester) async {
    offline = true;
    expect(await show(tester), isFalse);
    offline = false;
    expect(await show(tester), isTrue);
  });
}
