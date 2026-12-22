import 'dart:async';
import 'dart:convert';

import 'package:flutter/widgets.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:perch_care/src/models/app_feature.dart';
import 'package:perch_care/src/providers/repository_providers.dart';
import 'package:perch_care/src/repositories/feature_switch_repository.dart';
import 'package:perch_care/src/services/api/api_client.dart';
import 'package:perch_care/src/services/api/token_service.dart';
import 'package:perch_care/src/view_models/feature_switch/feature_switch_view_model.dart';

class _FakeRepository implements FeatureSwitchRepository {
  @override
  final ValueNotifier<String?> userChanges = ValueNotifier('a');

  final saved = <String?, Set<AppFeature>>{};
  Future<Set<AppFeature>> Function() server = () async => const {};

  @override
  Future<Set<AppFeature>> lastKnown() async =>
      saved[userChanges.value] ?? const {};

  @override
  Future<Set<AppFeature>> fetch() => server();
}

Future<void> _settle() async {
  for (var i = 0; i < 10; i++) {
    await Future<void>.delayed(Duration.zero);
  }
}

String _tokenFor(String userId) =>
    'h.${base64Url.encode(utf8.encode(jsonEncode({'sub': userId})))}.s';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late _FakeRepository repo;
  late ProviderContainer container;

  ProviderContainer start(FeatureSwitchRepository repository) {
    final c = ProviderContainer(overrides: [
      featureSwitchRepositoryProvider.overrideWithValue(repository),
    ]);
    addTearDown(c.dispose);
    for (final feature in AppFeature.values) {
      c.listen(featureEnabledProvider(feature), (_, __) {});
    }
    return c;
  }

  Set<AppFeature> enabled([ProviderContainer? c]) => {
        for (final feature in AppFeature.values)
          if ((c ?? container).read(featureEnabledProvider(feature))) feature,
      };

  setUp(() => repo = _FakeRepository());

  test('처음이고 서버에 연결되지 않으면 모두 꺼짐이다', () async {
    repo.server = () async => throw Exception('offline');
    container = start(repo);
    expect(enabled(), isEmpty);

    await _settle();
    expect(enabled(), isEmpty);
  });

  test('서버에 연결되지 않으면 마지막 값을 쓴다', () async {
    repo.saved['a'] = {AppFeature.shelter};
    repo.server = () async => throw Exception('offline');
    container = start(repo);

    await _settle();
    expect(enabled(), {AppFeature.shelter});
  });

  test('마지막 값으로 시작하고 서버 값이 오면 바꾼다', () async {
    final response = Completer<Set<AppFeature>>();
    repo.saved['a'] = {AppFeature.shelter};
    repo.server = () => response.future;
    container = start(repo);

    await _settle();
    expect(enabled(), {AppFeature.shelter});

    response.complete({AppFeature.judgmentCard});
    await _settle();
    expect(enabled(), {AppFeature.judgmentCard});
  });

  test('앱으로 돌아오면 다시 받는다', () async {
    repo.server = () async => {AppFeature.assertiveMedicalText};
    container = start(repo);
    await _settle();
    expect(enabled(), {AppFeature.assertiveMedicalText});

    repo.server = () async => const {};
    final binding = TestWidgetsFlutterBinding.instance;
    binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
    binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
    await _settle();
    expect(enabled(), isEmpty);
  });

  test('사용자가 바뀌면 이전 사용자의 값과 늦은 응답을 버린다', () async {
    final late = Completer<Set<AppFeature>>();
    repo.saved['a'] = {AppFeature.shelter};
    repo.server = () => late.future;
    container = start(repo);
    await _settle();
    expect(enabled(), {AppFeature.shelter});

    repo.server = () async => throw Exception('offline');
    repo.userChanges.value = 'b';
    expect(enabled(), isEmpty);

    late.complete({AppFeature.shelter});
    await _settle();
    expect(enabled(), isEmpty);
  });

  test('받은 값은 사용자별로 저장되어 다음 실행에 쓰인다', () async {
    SharedPreferences.setMockInitialValues({});
    FlutterSecureStorage.setMockInitialValues({});
    dotenv.testLoad(fileInput: 'API_BASE_URL=https://test.invalid/api/v1');
    final tokens = TokenService.instance;
    await tokens.init();
    var online = true;
    http.runWithClient(
      ApiClient.initialize,
      () => MockClient((request) async {
        if (!online) throw http.ClientException('offline');
        expect(request.url.path, '/api/v1/feature-switches');
        return http.Response('{"enabled": ["shelter", "from_the_future"]}', 200);
      }),
    );

    await tokens.saveTokens(accessToken: _tokenFor('a'), refreshToken: 'r');
    container = start(FeatureSwitchRepositoryImpl());
    await _settle();
    expect(enabled(), {AppFeature.shelter});

    online = false;
    final nextRun = start(FeatureSwitchRepositoryImpl());
    await _settle();
    expect(enabled(nextRun), {AppFeature.shelter});

    await tokens.saveTokens(accessToken: _tokenFor('b'), refreshToken: 'r');
    await _settle();
    expect(enabled(nextRun), isEmpty);

    await tokens.clearTokens();
    await _settle();
    expect(enabled(nextRun), isEmpty);
  });
}
