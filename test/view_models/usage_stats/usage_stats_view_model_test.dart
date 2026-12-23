// 이용 통계는 로그인한 사용자가 동의했고 끄지 않았을 때만 모은다.
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:perch_care/src/models/first_use.dart';
import 'package:perch_care/src/models/usage_stats.dart';
import 'package:perch_care/src/providers/repository_providers.dart';
import 'package:perch_care/src/repositories/first_use_repository.dart';
import 'package:perch_care/src/view_models/first_use/first_use_view_model.dart';
import 'package:perch_care/src/view_models/usage_stats/usage_stats_view_model.dart';

import '../../support/fake_usage_stats.dart';

class _FirstUse extends Mock implements FirstUseRepository {}

const _on = UsageStats(consented: true, enabled: true);
const _off = UsageStats(consented: true, enabled: false);

void main() {
  final binding = TestWidgetsFlutterBinding.ensureInitialized();
  late FakeUsageStats repo;
  late _FirstUse firstUse;
  late ProviderContainer container;

  setUp(() {
    repo = FakeUsageStats();
    firstUse = _FirstUse();
    container = ProviderContainer(overrides: [
      usageStatsRepositoryProvider.overrideWithValue(repo),
      firstUseRepositoryProvider.overrideWithValue(firstUse),
    ]);
    addTearDown(container.dispose);
  });

  Future<void> settle() => pumpEventQueue();
  Future<void> start() async {
    container.read(usageStatsViewModelProvider);
    await settle();
  }

  test('로그인하지 않았거나 동의하지 않았으면 모으지 않는다', () async {
    repo.currentUserId.value = null;
    await start();
    expect(repo.collecting, isFalse);

    repo.server['old'] = UsageStats.unknown;
    repo.currentUserId.value = 'old';
    await settle();
    expect(repo.collecting, isFalse);
  });

  test('약관에 동의하면 그때부터 모은다', () async {
    repo.server['user-a'] = UsageStats.unknown;
    when(() => firstUse.nextStep()).thenAnswer((_) async => FirstUseStep.terms);
    await start();
    await container.read(firstUseViewModelProvider.notifier).resume();
    await settle();
    expect(repo.collecting, isFalse);

    const consent = TermsConsent(marketing: false);
    when(() => firstUse.agreeToTerms(consent)).thenAnswer((_) async {
      repo.server['user-a'] = _on;
      return FirstUseStep.nickname;
    });
    await container.read(firstUseViewModelProvider.notifier).agreeToTerms(consent);
    await settle();
    expect(repo.collecting, isTrue);
  });

  test('로그아웃하거나 다른 사용자가 로그인하면 앞 사람의 답으로 모으지 않는다', () async {
    await start();
    expect(repo.collecting, isTrue);

    repo.offline = true;
    repo.currentUserId.value = 'b';
    await settle();
    expect(repo.collecting, isFalse);

    repo.currentUserId.value = 'user-a';
    await settle();
    expect(repo.collecting, isTrue, reason: '이 휴대폰에서 알던 답을 쓴다');

    repo.currentUserId.value = null;
    await settle();
    expect(repo.collecting, isFalse);
  });

  test('다른 휴대폰에서 끄면 앱으로 돌아왔을 때 멈춘다', () async {
    await start();
    repo.server['user-a'] = _off;
    for (final state in [
      AppLifecycleState.inactive,
      AppLifecycleState.hidden,
      AppLifecycleState.inactive,
      AppLifecycleState.resumed,
    ]) {
      binding.handleAppLifecycleStateChanged(state);
    }
    await settle();
    expect(repo.collecting, isFalse);
  });

  test('이어서 바꾸면 마지막에 고른 대로 남는다', () async {
    await start();
    final viewModel = container.read(usageStatsViewModelProvider.notifier);
    await Future.wait([viewModel.setEnabled(false), viewModel.setEnabled(true)]);
    expect(repo.server['user-a']!.enabled, isTrue);
    expect(repo.collecting, isTrue);

    repo.offline = true;
    await expectLater(viewModel.setEnabled(false), throwsException);
    expect(container.read(usageStatsViewModelProvider).enabled, isTrue);
  });
}
