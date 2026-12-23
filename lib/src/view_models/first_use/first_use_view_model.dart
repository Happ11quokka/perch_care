import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../models/first_use.dart';
import '../../providers/repository_providers.dart';
import '../../repositories/first_use_repository.dart';

/// 첫 사용 흐름에서 다음에 할 단계. 흐름이 없거나 끝났으면 null이다. 약관이 바뀌었으면
/// [FirstUseStep.reagree]가 먼저다.
///
/// 로그인하면 응답에 담긴 단계로([start]), 앱을 켜면 저장된 진행으로([resume]) 정해진다.
/// 로그아웃하면 null로 돌아간다. 저장하지 못하면 예외를 던지고 단계는 그대로다.
class FirstUseViewModel extends Notifier<FirstUseStep?> {
  FirstUseRepository get _repo => ref.read(firstUseRepositoryProvider);

  @override
  FirstUseStep? build() => null;

  /// 로그인 응답이 알려 준 단계에서 시작한다.
  void start(FirstUseStep? step) => _moveTo(step);

  /// 앱을 켤 때 부른다.
  Future<void> resume() async => state = await _repo.nextStep();

  Future<void> agreeToTerms(TermsConsent consent) async =>
      state = await _repo.agreeToTerms(consent);

  /// 바뀐 약관에 다시 동의한다. 하던 단계가 있으면 그 단계로 이어진다.
  Future<void> reagree(TermsConsent consent) async =>
      state = await _repo.reagree(consent);

  Future<String?> suggestedNickname() => _repo.suggestedNickname();

  Future<void> saveNickname(String nickname) async =>
      state = await _repo.saveNickname(nickname.trim());

  /// 새가 생겼다. 서버도 새가 있는지 보고 알아낸다.
  void birdRegistered() {
    if (state?.isBeforeBird ?? false) _moveTo(FirstUseStep.weight);
  }

  /// 첫 체중을 기록했다. 서버도 체중이 있는지 보고 알아낸다.
  void weightRecorded() {
    if (state != null) _moveTo(FirstUseStep.reminder);
  }

  /// 기록 알림을 권했다. 첫 사용 흐름이 아니어도 다시 권하지 않도록 남긴다.
  Future<void> finishReminder() {
    final inFlow = state != null;
    state = null;
    return _repo.finishReminder(inFlow: inFlow);
  }

  void _moveTo(FirstUseStep? step) {
    state = step;
    unawaited(_repo.remember(step));
  }
}

final firstUseViewModelProvider =
    NotifierProvider<FirstUseViewModel, FirstUseStep?>(FirstUseViewModel.new);
