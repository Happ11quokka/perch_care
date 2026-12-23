import 'dart:convert';

import 'package:google_sign_in/google_sign_in.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sign_in_with_apple/sign_in_with_apple.dart';

import '../models/account.dart';
import '../models/first_use.dart';
import '../services/api/api_client.dart';
import '../services/api/token_service.dart';
import '../services/auth/account_local_data.dart';
import '../services/auth/auth_service.dart';
import '../services/sync/sync_service.dart';

/// 이메일이나 비밀번호가 맞지 않는다.
class WrongCredentials implements Exception {}

/// 메일로 받은 코드가 맞지 않거나 지났다.
class WrongCode implements Exception {}

/// 이 소셜 계정은 이미 연결되어 있다. 내 계정일 수도, 다른 사람의 것일 수도 있다.
class AlreadyLinked implements Exception {}

/// 마지막 로그인 방법이라 끊을 수 없다.
class LastLoginMethod implements Exception {}

/// 상태 코드 하나를 도메인 예외로 바꾼다. 나머지는 `ErrorHandler`가 문구로 바꾼다.
Future<T> _refused<T>(int status, Exception as, Future<T> Function() send) async {
  try {
    return await send();
  } on ApiException catch (e) {
    if (e.statusCode == status) throw as;
    rethrow;
  }
}

/// 로그인 결과 — 이메일/소셜 공통.
sealed class LoginOutcome {}

/// 인증 성공. [firstUseStep]은 첫 사용 흐름에서 다음에 할 단계다. 없으면 null.
class LoginAuthenticated extends LoginOutcome {
  LoginAuthenticated(this.firstUseStep);
  final FirstUseStep? firstUseStep;
}

/// 소셜 로그인 시 서버가 회원가입이 필요하다고 응답한 경우.
class LoginSignupRequired extends LoginOutcome {
  LoginSignupRequired({required this.provider, this.providerId, this.providerEmail});
  final String provider;
  final String? providerId;
  final String? providerEmail;
}

/// 계정에 로그인하는 방법. 서버가 새로 보내는 모르는 값은 버린다.
enum LoginMethod { email, google, apple }

/// 같은 이메일로 다른 방법을 써서 가입한 계정이 이미 있는 경우. 로그인되지 않았고
/// 계정도 연결되지 않았다. 원래 방법으로 로그인하도록 안내한다.
/// 전에 연결돼 있다가 서버가 계정에서 지운 소셜 로그인일 때도 온다([unlinked]).
class LoginAccountExists extends LoginOutcome {
  LoginAccountExists({required this.email, required this.methods});

  final String email;

  /// 그 계정에 로그인할 수 있는 방법. 이 앱이 지원하는 방법이 없으면 비어 있다.
  final List<LoginMethod> methods;

  /// 계정에서 지워진 소셜 로그인. 서버는 어느 계정인지 알려 주지 않아 이메일과 방법이 비어 있다.
  bool get unlinked => email.isEmpty;
}

/// 인증 도메인 Repository — ViewModel이 의존하는 단일 데이터 접근 지점.
///
/// ViewModel은 이 인터페이스만 바라보고 `AuthService` / `TokenService` 구현을
/// 직접 알지 못한다. 테스트에서는 Mock Repository를 주입하여 ViewModel만
/// 단위 테스트할 수 있다.
abstract class AuthRepository {
  bool get isLoggedIn;

  /// 이 이메일로 가입한 계정이 있는지. 가입한 방법은 알려 주지 않는다.
  Future<bool> isEmailRegistered(String email);

  /// 맞지 않으면 [WrongCredentials].
  Future<LoginAuthenticated> signInWithEmail({
    required String email,
    required String password,
  });

  /// 가입할 이메일로 확인 코드를 보낸다. [language]는 메일 언어(ko, en, zh).
  Future<void> sendSignupCode(String email, {required String language});

  /// 메일로 받은 [code]로 가입하고 로그인한다. [consent]도 함께 저장된다. 코드가 맞지 않으면
  /// [WrongCode].
  Future<LoginAuthenticated> signUpWithEmail({
    required String email,
    required String password,
    required String code,
    required TermsConsent consent,
  });

  /// signup 화면 '나중에/확인' — 이미 저장된 토큰을 버린다.
  Future<void> discardSession();

  /// Task 2에서 credential 획득 계층(GoogleCredential)이 추가되면 시그니처를
  /// credential 객체로 승격한다. Task 1은 AuthService와 1:1 idToken 시그니처.
  Future<LoginOutcome> signInWithGoogle({required String idToken});

  Future<LoginOutcome> signInWithApple({
    required String idToken,
    String? userIdentifier,
    String? fullName,
    String? email,
  });

  /// Google SDK로 idToken을 직접 획득한 뒤 [signInWithGoogle]에 위임한다.
  /// 사용자가 로그인을 취소하면 예외 대신 `null`을 반환한다.
  Future<LoginOutcome?> loginWithGoogle();

  /// Apple SDK로 credential을 직접 획득한 뒤 [signInWithApple]에 위임한다.
  /// 사용자가 로그인을 취소하면 예외 대신 `null`을 반환한다.
  Future<LoginOutcome?> loginWithApple();

  /// 로그아웃. 보내지 않은 기록은 이 계정의 것으로 휴대폰에 남는다.
  Future<void> signOut();

  /// 회원 탈퇴. 서버와 이 휴대폰에서 계정의 데이터를 모두 지운다. 실패하면 아무것도 지우지 않는다.
  Future<void> deleteAccount();

  /// 보내지 않은 기록을 보내 보고, 그래도 남은 수를 돌려준다. 오래 기다리지 않는다.
  Future<int> sendUnsentRecords();

  Future<void> resetPassword(String email);

  Future<void> resetPasswordByPhone(String phone);

  Future<void> verifyResetCode(
    String identifier,
    String code, {
    String method = 'email',
  });

  /// 코드가 맞지 않으면 [WrongCode].
  Future<void> updatePassword({
    required String identifier,
    required String code,
    required String newPassword,
    String method = 'email',
  });

  /// 로그인한 사용자. 로그인하지 않았거나 그사이 사용자가 바뀌었으면 null이다.
  Future<Account?> fetchAccount();

  /// 네트워크 없이 아는 값. 이 휴대폰에서 받은 적이 없으면 null이다.
  Future<Account?> localAccount();

  Future<void> updateNickname(String nickname);

  /// 소셜 로그인 창을 띄우고 그 계정을 연결한다. 사용자가 창을 닫으면 null.
  /// 이미 연결된 계정이면 [AlreadyLinked].
  Future<LinkedAccount?> link(SocialProvider provider);

  /// 연결을 끊는다. 이미 끊겼으면 성공이고, 마지막 로그인 방법이면 [LastLoginMethod].
  Future<void> unlink(LinkedAccount account);
}

/// 기본 구현 — 기존 `AuthService` + `TokenService`를 래핑한다.
class AuthRepositoryImpl implements AuthRepository {
  AuthRepositoryImpl({AuthService? service, TokenService? tokenService})
      : _service = service ?? AuthService.instance,
        _tokenService = tokenService ?? TokenService.instance;

  final AuthService _service;
  final TokenService _tokenService;

  @override
  bool get isLoggedIn => _service.isLoggedIn;

  @override
  Future<bool> isEmailRegistered(String email) =>
      _service.isEmailRegistered(email);

  @override
  Future<LoginAuthenticated> signInWithEmail({
    required String email,
    required String password,
  }) async {
    return LoginAuthenticated(
      await _refused(
        401,
        WrongCredentials(),
        () => _service.signInWithEmailPassword(email: email, password: password),
      ),
    );
  }

  @override
  Future<void> sendSignupCode(String email, {required String language}) =>
      _service.sendSignupCode(email, language: language);

  @override
  Future<LoginAuthenticated> signUpWithEmail({
    required String email,
    required String password,
    required String code,
    required TermsConsent consent,
  }) async {
    return LoginAuthenticated(
      await _refused(
        400,
        WrongCode(),
        () => _service.signUpWithEmail(
          email: email,
          password: password,
          code: code,
          consent: consent,
        ),
      ),
    );
  }

  @override
  Future<void> discardSession() => _tokenService.clearTokens();

  @override
  Future<LoginOutcome> signInWithGoogle({required String idToken}) async {
    final result = await _service.signInWithGoogle(idToken: idToken);
    return _mapSocialResult(result);
  }

  @override
  Future<LoginOutcome> signInWithApple({
    required String idToken,
    String? userIdentifier,
    String? fullName,
    String? email,
  }) async {
    final result = await _service.signInWithApple(
      idToken: idToken,
      userIdentifier: userIdentifier,
      fullName: fullName,
      email: email,
    );
    return _mapSocialResult(result);
  }

  @override
  Future<LoginOutcome?> loginWithGoogle() async {
    final idToken = await _googleIdToken();
    return idToken == null ? null : signInWithGoogle(idToken: idToken);
  }

  @override
  Future<LoginOutcome?> loginWithApple() async {
    final credential = await _appleCredential();
    if (credential == null) return null;

    // fullName 조합 (Apple은 최초 로그인 시에만 이름 제공)
    String? fullName;
    if (credential.givenName != null || credential.familyName != null) {
      fullName = '${credential.givenName ?? ''} ${credential.familyName ?? ''}'
          .trim();
      if (fullName.isEmpty) fullName = null;
    }

    return signInWithApple(
      idToken: credential.identityToken!,
      userIdentifier: credential.userIdentifier,
      fullName: fullName,
      email: credential.email,
    );
  }

  /// 구글 로그인 창을 띄운다. 사용자가 닫으면 null.
  Future<String?> _googleIdToken() async {
    final GoogleSignInAccount account;
    try {
      account = await GoogleSignIn.instance.authenticate();
    } on GoogleSignInException catch (e) {
      if (e.code == GoogleSignInExceptionCode.canceled) return null;
      rethrow;
    }
    final idToken = account.authentication.idToken;
    if (idToken == null) throw Exception('idToken is null');
    return idToken;
  }

  /// 애플 로그인 창을 띄운다. 사용자가 닫으면 null. `identityToken`은 늘 있다.
  Future<AuthorizationCredentialAppleID?> _appleCredential() async {
    final AuthorizationCredentialAppleID credential;
    try {
      credential = await SignInWithApple.getAppleIDCredential(
        scopes: [
          AppleIDAuthorizationScopes.email,
          AppleIDAuthorizationScopes.fullName,
        ],
      );
    } on SignInWithAppleAuthorizationException catch (e) {
      if (e.code == AuthorizationErrorCode.canceled) return null;
      rethrow;
    }
    if (credential.identityToken == null) {
      throw Exception('identityToken is null');
    }
    return credential;
  }

  LoginOutcome _mapSocialResult(SocialLoginResult result) {
    final existing = result.existingLoginMethods;
    if (existing != null) {
      final known = LoginMethod.values.asNameMap();
      return LoginAccountExists(
        email: result.providerEmail ?? '',
        methods: [for (final name in existing) ?known[name]],
      );
    }
    if (result.signupRequired) {
      return LoginSignupRequired(
        provider: result.provider!,
        providerId: result.providerId,
        providerEmail: result.providerEmail,
      );
    }
    return LoginAuthenticated(result.firstUseStep);
  }

  @override
  Future<void> signOut() => _service.signOut();

  @override
  Future<void> deleteAccount() => _service.deleteAccount();

  static const _sendTimeout = Duration(seconds: 4);

  @override
  Future<int> sendUnsentRecords() async {
    final sync = SyncService.instance;
    await sync.processQueue().timeout(_sendTimeout, onTimeout: () {});
    return sync.pendingCount;
  }

  @override
  Future<void> resetPassword(String email) => _service.resetPassword(email);

  @override
  Future<void> resetPasswordByPhone(String phone) =>
      _service.resetPasswordByPhone(phone);

  @override
  Future<void> verifyResetCode(
    String identifier,
    String code, {
    String method = 'email',
  }) {
    return _service.verifyResetCode(identifier, code, method: method);
  }

  @override
  Future<void> updatePassword({
    required String identifier,
    required String code,
    required String newPassword,
    String method = 'email',
  }) {
    return _refused(
      400,
      WrongCode(),
      () => _service.updatePassword(
        identifier: identifier,
        code: code,
        newPassword: newPassword,
        method: method,
      ),
    );
  }

  // 키에 사용자 ID가 들어 있어 로그아웃과 탈퇴 때 지워진다 (AccountLocalData).
  static String _accountKey(String user) =>
      '${AccountLocalData.accountKeyPrefix}$user';

  @override
  Future<Account?> fetchAccount() async {
    final user = _tokenService.userId;
    if (user == null) return null;
    final account = await _service.getAccount();
    if (_tokenService.userId != user) return null;
    await _saveLocal(account);
    return account;
  }

  @override
  Future<Account?> localAccount() async {
    final prefs = await SharedPreferences.getInstance();
    final user = _tokenService.userId;
    if (user == null) return null;
    final saved = prefs.getString(_accountKey(user));
    return saved == null
        ? null
        : Account.fromJson(jsonDecode(saved) as Map<String, dynamic>);
  }

  Future<void> _saveLocal(Account account) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_accountKey(account.id), jsonEncode(account.toJson()));
  }

  @override
  Future<void> updateNickname(String nickname) =>
      _service.updateNickname(nickname);

  @override
  Future<LinkedAccount?> link(SocialProvider provider) async {
    final idToken = switch (provider) {
      SocialProvider.google => await _googleIdToken(),
      SocialProvider.apple => (await _appleCredential())?.identityToken,
    };
    return idToken == null
        ? null
        : _refused(
            409,
            AlreadyLinked(),
            () => _service.linkSocialAccount(provider, idToken: idToken),
          );
  }

  @override
  Future<void> unlink(LinkedAccount account) async {
    try {
      await _refused(
        409,
        LastLoginMethod(),
        () => _service.unlinkSocialAccount(account),
      );
    } on ApiException catch (e) {
      if (e.statusCode != 404) rethrow; // 404면 이미 끊겼다
    }
  }
}
