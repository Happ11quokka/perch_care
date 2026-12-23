import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../models/first_use.dart';
import '../../providers/repository_providers.dart';
import '../../repositories/auth_repository.dart';
import '../first_use/first_use_view_model.dart';
import 'session_view_model.dart';

/// 인증 액션(로그인/로그아웃) ViewModel — 로그인 화면들이 공유한다.
///
/// - View: `LoginScreen` / 소셜 로그인 진입점 (Task 4)
/// - 상태: `AsyncValue<void>` — 진행 중/완료/에러만 표현. 로그인 결과(라우팅 정보)는
///   각 메서드가 반환하는 `LoginOutcome`(또는 취소 시 `null`)으로 전달한다.
/// - 규약: `WeightAddViewModel`과 동일한 명령형 패턴 —
///   `state = AsyncLoading()` → try 성공 시 `AsyncData(null)` / 실패 시 `AsyncError`+rethrow.
///   단, 소셜 로그인 취소(`null` 반환)는 실패가 아니라 정상 흐름이므로 `AsyncData(null)`로 마무리한다.
/// - 세션 경계: 로그인 성공(`LoginAuthenticated`), 로그아웃, 탈퇴를 `SessionViewModel`에
///   알린다. 앞 사람의 값을 비우고 다시 읽는 일은 거기서 한다.
class AuthViewModel extends AsyncNotifier<void> {
  AuthRepository get _repo => ref.read(authRepositoryProvider);

  @override
  Future<void> build() async {}

  /// 이메일/비밀번호 로그인. 성공/실패 여부와 무관하게 결과(또는 예외)를 그대로 호출자에게 전달한다.
  Future<LoginAuthenticated> signInWithEmail({
    required String email,
    required String password,
  }) async {
    state = const AsyncLoading<void>();
    try {
      final outcome = await _repo.signInWithEmail(
        email: email,
        password: password,
      );
      _onLoginOutcome(outcome);
      state = const AsyncData(null);
      return outcome;
    } catch (e, st) {
      state = AsyncError<void>(e, st);
      rethrow;
    }
  }

  /// 이메일 첫 화면 — 가입한 이메일이면 true(로그인으로), 아니면 false(가입으로).
  Future<bool> isEmailRegistered(String email) =>
      _run(() => _repo.isEmailRegistered(email.trim()));

  /// 가입할 이메일로 확인 코드를 보낸다. 계정은 아직 만들지 않는다.
  Future<void> sendSignupCode(String email, {required String language}) =>
      _run(() => _repo.sendSignupCode(
            email.trim().toLowerCase(),
            language: language,
          ));

  /// 메일로 받은 코드로 가입한다. 가입하면 바로 로그인된 상태다.
  ///
  /// 주소는 소문자로 저장한다. 나중에 대소문자를 다르게 적거나 소셜 로그인을 해도
  /// 같은 계정으로 알아보게 하기 위해서다.
  Future<LoginAuthenticated> signUpWithEmail({
    required String email,
    required String password,
    required String code,
    required TermsConsent consent,
  }) {
    return _run(() async {
      final outcome = await _repo.signUpWithEmail(
        email: email.trim().toLowerCase(),
        password: password,
        code: code,
        consent: consent,
      );
      _onLoginOutcome(outcome);
      return outcome;
    });
  }

  /// 비밀번호 재설정 코드를 메일로 보낸다.
  Future<void> sendResetCode(String email) =>
      _run(() => _repo.resetPassword(email.trim()));

  /// 코드를 확인하고 새 비밀번호로 바꾼다. 로그인되지는 않는다.
  Future<void> resetPassword({
    required String email,
    required String code,
    required String newPassword,
  }) {
    return _run(
      () => _repo.updatePassword(
        identifier: email.trim(),
        code: code,
        newPassword: newPassword,
      ),
    );
  }

  Future<T> _run<T>(Future<T> Function() action) async {
    state = const AsyncLoading<void>();
    try {
      final result = await action();
      state = const AsyncData(null);
      return result;
    } catch (e, st) {
      state = AsyncError<void>(e, st);
      rethrow;
    }
  }

  /// Google 로그인. 사용자가 취소하면 `null`을 반환한다 — 이는 에러가 아니라 정상 흐름이다.
  Future<LoginOutcome?> loginWithGoogle() async {
    state = const AsyncLoading<void>();
    try {
      final outcome = await _repo.loginWithGoogle();
      _onLoginOutcome(outcome);
      state = const AsyncData(null);
      return outcome;
    } catch (e, st) {
      state = AsyncError<void>(e, st);
      rethrow;
    }
  }

  /// Apple 로그인. 사용자가 취소하면 `null`을 반환한다 — 이는 에러가 아니라 정상 흐름이다.
  Future<LoginOutcome?> loginWithApple() async {
    state = const AsyncLoading<void>();
    try {
      final outcome = await _repo.loginWithApple();
      _onLoginOutcome(outcome);
      state = const AsyncData(null);
      return outcome;
    } catch (e, st) {
      state = AsyncError<void>(e, st);
      rethrow;
    }
  }

  /// 아직 서버에 없는 기록을 보내 보고, 그래도 남은 수를 돌려준다. 로그아웃하기 전에 알린다.
  Future<int> sendUnsentRecords() => _repo.sendUnsentRecords();

  /// 로그아웃 — 세션을 정리하고 사용자에게 딸린 값을 비운다.
  Future<void> logout() => _run(() async {
        await _repo.signOut();
        ref.read(sessionViewModelProvider.notifier).signedOut();
      });

  /// 회원 탈퇴. 실패하면 로그인한 채로 남고 아무것도 지워지지 않는다.
  Future<void> deleteAccount() => _run(() async {
        await _repo.deleteAccount();
        ref.read(sessionViewModelProvider.notifier).signedOut();
      });

  /// 로그인 결과가 '인증 성공'일 때만 세션 provider를 갱신한다.
  ///
  /// - `LoginAuthenticated`: 토큰이 저장된 새 세션 → 이전 세션(또는 비로그인) 값을 버린다.
  /// - `LoginSignupRequired` / `LoginAccountExists` / `null`(취소): 세션이 바뀌지 않았으므로 아무것도 하지 않는다.
  ///
  /// 결과가 확정된 뒤·호출자에게 반환하기 전에 호출해야, 호출자가 라우팅 직후
  /// watch하는 provider가 새 세션 기준으로 로드된다.
  void _onLoginOutcome(LoginOutcome? outcome) {
    if (outcome is! LoginAuthenticated) return;
    ref.read(firstUseViewModelProvider.notifier).start(outcome.firstUseStep);
    ref.read(sessionViewModelProvider.notifier).signedIn();
  }
}

final authViewModelProvider =
    AsyncNotifierProvider<AuthViewModel, void>(AuthViewModel.new);
