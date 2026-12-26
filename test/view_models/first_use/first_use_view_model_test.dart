// 첫 사용 흐름이 앱을 다시 켜도, 오프라인이어도 맞는 단계에서 이어지는지 확인한다.
// 서버는 HTTP 요청을 받는 가짜 하나로 대신한다.
import 'dart:convert';
import 'dart:io';

import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:perch_care/src/data/terms_content.dart';
import 'package:perch_care/src/models/first_use.dart';
import 'package:perch_care/src/services/api/api_client.dart';
import 'package:perch_care/src/services/api/token_service.dart';
import 'package:perch_care/src/services/auth/auth_service.dart';
import 'package:perch_care/src/view_models/first_use/first_use_view_model.dart';

class _FakeServer {
  String? step;
  String? afterReagree;
  bool online = true;
  final requests = <(String, Object?)>[];
  final termsVersions = <String?>[];

  Future<http.Response> handle(http.Request request) async {
    if (!online) throw const SocketException('offline');
    final path = request.url.path.split('/first-use').last;
    termsVersions.add(request.url.queryParameters['terms_version']);
    requests.add((
      '${request.method} $path',
      request.body.isEmpty ? null : jsonDecode(request.body),
    ));
    if (request.method == 'POST') {
      step = switch (path) {
        '/terms' => 'nickname',
        '/nickname' => 'bird',
        '/reagree' => afterReagree,
        _ => null,
      };
    }
    return http.Response(jsonEncode({'next_step': step}), 200);
  }
}

Future<void> _login(String user) {
  final payload = base64Url.encode(utf8.encode(jsonEncode({'sub': user})));
  return TokenService.instance
      .saveTokens(accessToken: 'h.$payload.s', refreshToken: 'r');
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  late _FakeServer server;

  setUp(() async {
    dotenv.testLoad(fileInput: 'API_BASE_URL=https://first-use.invalid/api/v1');
    SharedPreferences.setMockInitialValues({});
    FlutterSecureStorage.setMockInitialValues({});
    server = _FakeServer();
    await _login('user-a');
  });

  tearDown(() => TokenService.instance.clearTokens());

  /// 앱을 새로 켠 것처럼 [body]를 돌린다.
  Future<void> launch(
    Future<void> Function(ProviderContainer app, FirstUseViewModel viewModel)
        body,
  ) =>
      http.runWithClient(() async {
        ApiClient.initialize();
        final app = ProviderContainer();
        await body(app, app.read(firstUseViewModelProvider.notifier));
        // 단계를 기억하는 일이 끝나기를 기다린다.
        await Future<void>.delayed(Duration.zero);
        app.dispose();
      }, () => MockClient(server.handle));

  Future<FirstUseStep?> resumed() async {
    FirstUseStep? step;
    await launch((app, viewModel) async {
      await viewModel.resume();
      step = app.read(firstUseViewModelProvider);
    });
    return step;
  }

  test('약관은 종류와 버전을 보내고, 단계마다 저장하면서 나아간다', () async {
    await launch((app, viewModel) async {
      viewModel.start(FirstUseStep.terms);
      await viewModel.agreeToTerms(const TermsConsent(marketing: false));
      expect(app.read(firstUseViewModelProvider), FirstUseStep.nickname);
      await viewModel.saveNickname(' 지우 ');
      expect(app.read(firstUseViewModelProvider), FirstUseStep.bird);
      viewModel.birdRegistered();
      expect(app.read(firstUseViewModelProvider), FirstUseStep.weight);
      viewModel.weightRecorded();
      expect(app.read(firstUseViewModelProvider), FirstUseStep.reminder);
      await viewModel.finishReminder();
      expect(app.read(firstUseViewModelProvider), isNull);
    });
    expect(server.requests.map((r) => r.$1), [
      'POST /terms',
      'POST /nickname',
      'POST /reminder',
    ]);
    expect(server.requests[0].$2, {
      'agreements': [
        {'kind': 'age_14', 'version': TermsContent.version, 'agreed': true},
        {'kind': 'terms', 'version': TermsContent.version, 'agreed': true},
        {'kind': 'privacy', 'version': TermsContent.version, 'agreed': true},
        {'kind': 'marketing', 'version': TermsContent.version, 'agreed': false},
      ],
    });
    expect(server.requests[1].$2, {'nickname': '지우'});
  });

  test('저장하지 못하면 단계는 그대로다', () async {
    server.online = false;
    await launch((app, viewModel) async {
      viewModel.start(FirstUseStep.nickname);
      await expectLater(viewModel.saveNickname('지우'), throwsException);
      expect(app.read(firstUseViewModelProvider), FirstUseStep.nickname);
    });
  });

  test('다른 휴대폰에서 나아간 단계에서 이어지고, 오프라인이면 마지막으로 알던 단계다', () async {
    await launch((_, viewModel) async => viewModel.start(FirstUseStep.terms));
    server.step = 'bird';
    expect(await resumed(), FirstUseStep.bird);
    server.online = false;
    expect(await resumed(), FirstUseStep.bird);
  });

  test('흐름이 없는 사용자는 처음 한 번만 서버에 묻는다', () async {
    expect(await resumed(), isNull);
    expect(await resumed(), isNull);
    expect(server.requests, hasLength(1));

    // 같은 휴대폰의 다른 사용자에게는 따로 묻는다.
    server.step = 'nickname';
    await _login('user-b');
    expect(await resumed(), FirstUseStep.nickname);
  });

  test('알림에 답한 것을 서버가 못 받았으면 다시 켤 때 알리고 또 묻지 않는다', () async {
    server
      ..step = 'reminder'
      ..online = false;
    await launch((_, viewModel) async {
      viewModel.start(FirstUseStep.reminder);
      await viewModel.finishReminder();
    });
    expect(await resumed(), isNull);

    server.online = true;
    expect(await resumed(), isNull);
    expect(server.requests.last.$1, 'POST /reminder');
  });

  test('모르는 단계는 앱을 막지 않고, 다음에 다시 묻는다', () async {
    server.step = 'something-new';
    expect(await resumed(), isNull);
    server.step = 'bird';
    expect(await resumed(), FirstUseStep.bird);
  });

  group('약관이 바뀌면', () {
    test('앱이 보여 줄 약관의 버전을 알리고, 필수 항목만 다시 보낸다', () async {
      server
        ..step = 'reagree'
        ..afterReagree = 'weight';
      await launch((app, viewModel) async {
        await viewModel.resume();
        expect(app.read(firstUseViewModelProvider), FirstUseStep.reagree);
        await viewModel.reagree(const TermsConsent());
        expect(app.read(firstUseViewModelProvider), FirstUseStep.weight);
      });
      expect(server.termsVersions.first, TermsContent.version);
      expect(server.requests.last.$1, 'POST /reagree');
      expect(server.requests.last.$2, {
        'agreements': [
          for (final kind in ['age_14', 'terms', 'privacy'])
            {'kind': kind, 'version': TermsContent.version, 'agreed': true},
        ],
      });
    });

    test('로그인할 때도 버전을 알린다', () async {
      // 가짜 서버의 답에는 토큰이 없어 로그인은 끝나지 않는다. 보낸 것만 본다.
      await launch((_, _) async {
        final auth = AuthService.instance;
        for (final signIn in [
          () => auth.signInWithEmailPassword(email: 'a@b.com', password: 'p'),
          () => auth.signInWithGoogle(idToken: 't'),
          () => auth.signInWithApple(idToken: 't'),
        ]) {
          await expectLater(signIn(), throwsA(anything));
        }
      });
      expect(
        [for (final r in server.requests) (r.$2! as Map)['terms_version']],
        List.filled(3, TermsContent.version),
      );
    });

    test('흐름을 마친 사용자에게도 새 버전의 앱에서 한 번 더 묻는다', () async {
      expect(await resumed(), isNull);
      expect(await resumed(), isNull);
      expect(server.requests, hasLength(1));

      // 약관이 바뀌기 전의 앱이 남긴 기록
      final prefs = await SharedPreferences.getInstance();
      final key = prefs.getKeys().singleWhere((k) => k.contains('step'));
      final kept = prefs.getString(key)!;
      expect(kept, contains(TermsContent.version));
      await prefs.setString(
        key,
        kept.replaceAll(TermsContent.version, '2020-01-01'),
      );
      server.step = 'reagree';
      expect(await resumed(), FirstUseStep.reagree);
    });

    test('오프라인이면 막지 않고 다음에 켤 때 묻는다', () async {
      server.step = 'reagree';
      expect(await resumed(), FirstUseStep.reagree);
      server.online = false;
      expect(await resumed(), isNull);
      server.online = true;
      expect(await resumed(), FirstUseStep.reagree);
    });
  });
}
