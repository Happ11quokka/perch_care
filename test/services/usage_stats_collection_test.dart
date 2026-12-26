// 이용 통계: 켜기 전에는 아무것도 보내지 않고, 켠 뒤에도 번호를 보내지 않는다.
import 'dart:convert';
import 'dart:io';

// ignore: depend_on_referenced_packages
import 'package:firebase_analytics_platform_interface/firebase_analytics_platform_interface.dart';
import 'package:firebase_core/firebase_core.dart';
// ignore: depend_on_referenced_packages
import 'package:firebase_core_platform_interface/test.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:perch_care/src/models/usage_stats.dart';
import 'package:perch_care/src/providers/repository_providers.dart';
import 'package:perch_care/src/repositories/usage_stats_repository.dart';
import 'package:perch_care/src/services/analytics/analytics_service.dart';
import 'package:perch_care/src/services/api/token_service.dart';
import 'package:perch_care/src/services/firebase/firebase_init.dart';
import 'package:perch_care/src/view_models/usage_stats/usage_stats_view_model.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// 휴대폰의 Firebase 대신 받은 것을 적어 둔다.
class _Phone extends FirebaseAnalyticsPlatform {
  final switches = <Object>[];
  final events = <(String, Map<String, Object?>)>[];

  List<String> get names => [for (final (name, _) in events) name];

  @override
  FirebaseAnalyticsPlatform delegateFor({
    required FirebaseApp app,
    Map<String, dynamic>? webOptions,
  }) =>
      this;

  @override
  Future<void> setAnalyticsCollectionEnabled(bool enabled) async =>
      switches.add(enabled);

  @override
  Future<void> resetAnalyticsData() async => switches.add('reset');

  @override
  Future<void> logEvent({
    required String name,
    Map<String, Object?>? parameters,
    AnalyticsCallOptions? callOptions,
  }) async =>
      events.add((name, {...?parameters}..removeWhere((_, v) => v == null)));
}

/// 진짜 저장소. 서버의 답만 동의하고 켠 것으로 정한다.
class _Repository extends UsageStatsRepositoryImpl {
  @override
  Future<UsageStats> fetch() async =>
      const UsageStats(consented: true, enabled: true);

  @override
  Future<UsageStats> setEnabled(bool enabled) async =>
      UsageStats(consented: true, enabled: enabled);
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  final analytics = AnalyticsService.instance;
  final phone = _Phone();

  setUpAll(() async {
    SharedPreferences.setMockInitialValues({});
    setupFirebaseCoreMocks();
    await Firebase.initializeApp();
    FirebaseInit.setAvailableForTest(value: true);
    FirebaseAnalyticsPlatform.instance = phone;
  });
  tearDownAll(() => FirebaseInit.setAvailableForTest(value: false));

  setUp(() async {
    await analytics.setCollecting(false);
    phone.switches.clear();
    phone.events.clear();
  });

  Future<void> record() async {
    await analytics.logFoodRecorded(2);
    await analytics.logWeightRecorded();
    await analytics.logPetRegistered('budgie');
  }

  test('켜기 전에는 보내지 않는다', () async {
    await record();
    await analytics.logSignUp('email');
    expect(phone.events, isEmpty);

    // 동의하지 않은 것을 알게 되면 기다리던 가입도 버린다.
    await analytics.setCollecting(false);
    expect(phone.switches, [false]);
    await analytics.setCollecting(true);
    expect(phone.events, isEmpty);
  });

  test('켜면 보내고, 기다리던 가입도 센다', () async {
    await analytics.logSignUp('email');
    await analytics.setCollecting(true);
    await record();
    expect(phone.names,
        ['sign_up', 'food_recorded', 'weight_recorded', 'pet_registered']);
    expect(
      {for (final (_, parameters) in phone.events) ...parameters.keys},
      {'method', 'entry_count', 'species'},
    );
  });

  test('통계용 번호는 끄거나 로그아웃하거나 다른 사람이 로그인할 때만 지운다', () async {
    FlutterSecureStorage.setMockInitialValues({});
    final tokens = TokenService.instance;
    Future<void> signIn(String user) => tokens.saveTokens(
          accessToken:
              'h.${base64Url.encode(utf8.encode(jsonEncode({'sub': user})))}.s',
          refreshToken: 'r',
        );
    late ProviderContainer app;
    Future<void> launch() async {
      app = ProviderContainer(overrides: [
        usageStatsRepositoryProvider.overrideWithValue(_Repository()),
      ]);
      addTearDown(app.dispose);
      app.read(usageStatsViewModelProvider);
      await pumpEventQueue();
    }

    int resets() {
      final count = phone.switches.where((s) => s == 'reset').length;
      phone.switches.clear();
      return count;
    }

    await signIn('mina');
    for (var i = 0; i < 3; i++) {
      await launch();
      expect(phone.switches.last, isTrue);
      app.dispose();
    }
    expect(resets(), 0);

    // 로그인이 풀렸다가 같은 사람이 돌아온다.
    await launch();
    await tokens.expire();
    await pumpEventQueue();
    expect(phone.switches.last, isFalse);
    await signIn('mina');
    await pumpEventQueue();
    expect(phone.switches.last, isTrue);
    expect(resets(), 0);

    await tokens.expire();
    await signIn('juno');
    await pumpEventQueue();
    expect(phone.switches.last, isTrue);
    expect(resets(), 1);

    final viewModel = app.read(usageStatsViewModelProvider.notifier);
    await viewModel.setEnabled(false);
    expect(phone.switches.last, isNot(isTrue));
    expect(resets(), 1);
    await viewModel.setEnabled(true);
    expect(resets(), 0);

    await tokens.clearTokens();
    await pumpEventQueue();
    expect(phone.switches.last, isNot(isTrue));
    expect(resets(), 1);
  });

  testWidgets('화면 이름은 켠 동안만 보내고, 주소에 든 번호는 들어가지 않는다', (tester) async {
    final router = GoRouter(
      observers: analytics.navigatorObservers,
      routes: [
        GoRoute(path: '/', builder: (_, _) => const SizedBox()),
        GoRoute(path: '/bird/:id', builder: (_, _) => const SizedBox()),
      ],
    );
    addTearDown(router.dispose);
    await tester.pumpWidget(MaterialApp.router(routerConfig: router));
    router.push('/bird/bird-1');
    await tester.pumpAndSettle();
    expect(phone.events, isEmpty);

    await analytics.setCollecting(true);
    router.push('/bird/bird-2');
    await tester.pumpAndSettle();
    expect(phone.names, ['screen_view']);
    expect('${phone.events}', contains('/bird/:id'));
    expect('${phone.events}', isNot(contains('bird-2')));
  });

  // 앱 코드가 돌기 전에도 모으지 않으려면 두 플랫폼의 파일에 적혀 있어야 한다.
  test('Android와 iOS는 꺼진 채로 시작하고 광고 번호를 쓰지 않는다', () {
    final manifest =
        File('android/app/src/main/AndroidManifest.xml').readAsStringSync();
    for (final flag in [
      'firebase_analytics_collection_enabled',
      'google_analytics_adid_collection_enabled',
      'google_analytics_ssaid_collection_enabled',
      'google_analytics_default_allow_ad_storage',
      'google_analytics_default_allow_ad_user_data',
      'google_analytics_default_allow_ad_personalization_signals',
    ]) {
      expect(manifest,
          contains('<meta-data android:name="$flag" android:value="false" />'));
    }
    expect(
      manifest,
      contains('android:name="com.google.android.gms.permission.AD_ID" '
          'tools:node="remove"'),
    );
    final plist = File('ios/Runner/Info.plist').readAsStringSync();
    for (final key in [
      'FIREBASE_ANALYTICS_COLLECTION_ENABLED',
      'GOOGLE_ANALYTICS_IDFV_COLLECTION_ENABLED',
      'GOOGLE_ANALYTICS_DEFAULT_ALLOW_AD_STORAGE',
      'GOOGLE_ANALYTICS_DEFAULT_ALLOW_AD_USER_DATA',
      'GOOGLE_ANALYTICS_DEFAULT_ALLOW_AD_PERSONALIZATION_SIGNALS',
    ]) {
      expect(plist, matches('<key>$key</key>\\s*<false/>'));
    }
  });
}
