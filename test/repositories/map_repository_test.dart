import 'package:flutter/services.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:perch_care/src/repositories/map_repository.dart';

const _sdk = MethodChannel('flutter_naver_map_sdk');

void main() {
  final messenger = TestWidgetsFlutterBinding.ensureInitialized()
      .defaultBinaryMessenger;
  late List<MethodCall> calls;

  setUp(() {
    calls = [];
    messenger.setMockMethodCallHandler(_sdk, (call) async {
      calls.add(call);
      return null;
    });
  });
  tearDown(() => messenger.setMockMethodCallHandler(_sdk, null));

  /// 네이버가 앱을 받아 주지 않았다고 SDK가 알린다.
  Future<void> refuse(String code) => messenger.handlePlatformMessage(
        _sdk.name,
        const StandardMethodCodec().encodeMethodCall(
          MethodCall('onAuthFailed', {'code': code, 'message': null}),
        ),
        (_) {},
      );

  test('Client ID가 없으면 SDK를 시작하지 않는다', () async {
    for (final env in ['API_BASE_URL=x', 'NAVER_MAP_CLIENT_ID=']) {
      dotenv.testLoad(fileInput: env);
      await expectLater(
        MapRepositoryImpl().start(onRefused: () {}),
        throwsA(isA<MapUnavailableException>()),
      );
    }
    expect(calls, isEmpty);
  });

  test('네이버의 새 인증으로 시작하고, 거절은 마지막에 연 화면에 알린다', () async {
    dotenv.testLoad(fileInput: 'NAVER_MAP_CLIENT_ID=test-id');
    final maps = MapRepositoryImpl();
    final refused = <String>[];
    await maps.start(onRefused: () => refused.add('first'));
    await maps.start(onRefused: () => refused.add('second'));
    expect(calls.map((c) => c.method).toSet(), {'initializeNcp'});
    expect((calls.last.arguments as Map)['clientId'], 'test-id');

    await refuse('-1009'); // 인터넷이 끊겼다. 다음에 다시 해 본다.
    expect(refused, ['second']);
    await maps.start(onRefused: () => refused.add('third'));

    await refuse('429'); // 이번 달 사용량을 넘겼다. 다시 묻지 않는다.
    expect(refused, ['second', 'third']);
    calls.clear();
    await expectLater(
      maps.start(onRefused: () {}),
      throwsA(isA<MapUnavailableException>()),
    );
    expect(calls, isEmpty);
  });
}
