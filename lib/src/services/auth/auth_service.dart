import 'dart:async';
import '../../models/account.dart';
import '../../data/terms_content.dart';
import '../../models/first_use.dart';
import '../api/api_client.dart';
import '../api/token_service.dart';
import '../analytics/analytics_service.dart';
import '../push/push_notification_service.dart';
import 'account_local_data.dart';

/// 소셜 로그인 결과
class SocialLoginResult {
  final bool success;
  final bool signupRequired;
  final String? provider;
  final String? providerId;
  final String? providerEmail;

  /// 같은 이메일로 이미 가입한 계정이 있을 때, 그 계정에 로그인할 수 있는 방법
  /// (email, google, apple, …). 그 밖의 결과에서는 null.
  final List<String>? existingLoginMethods;

  /// 첫 사용 흐름에서 다음에 할 단계. 인증 성공 시에만 의미 있음.
  final FirstUseStep? firstUseStep;

  const SocialLoginResult._({
    required this.success,
    this.signupRequired = false,
    this.provider,
    this.providerId,
    this.providerEmail,
    this.existingLoginMethods,
    this.firstUseStep,
  });

  factory SocialLoginResult.authenticated({FirstUseStep? firstUseStep}) =>
      SocialLoginResult._(success: true, firstUseStep: firstUseStep);

  factory SocialLoginResult.signupNeeded({
    required String provider,
    String? providerId,
    String? providerEmail,
  }) => SocialLoginResult._(
    success: false,
    signupRequired: true,
    provider: provider,
    providerId: providerId,
    providerEmail: providerEmail,
  );

  factory SocialLoginResult.accountExists({
    required String email,
    required List<String> loginMethods,
  }) => SocialLoginResult._(
    success: false,
    providerEmail: email,
    existingLoginMethods: loginMethods,
  );
}

/// FastAPI 기반 인증 서비스
class AuthService {
  AuthService._();
  static final AuthService instance = AuthService._();

  final _api = ApiClient.instance;
  final _tokenService = TokenService.instance;

  /// 현재 로그인 여부
  bool get isLoggedIn => _tokenService.isLoggedIn;

  /// 현재 사용자 ID
  String? get currentUserId => _tokenService.userId;

  /// 가입 확인 코드 전송
  Future<void> sendSignupCode(String email, {required String language}) async {
    await _api.post(
      '/auth/signup/code',
      body: {'email': email, 'language': language},
      auth: false,
    );
  }

  /// 메일로 받은 코드로 회원가입. 첫 사용 흐름의 다음 단계를 돌려준다.
  Future<FirstUseStep?> signUpWithEmail({
    required String email,
    required String password,
    required String code,
    required TermsConsent consent,
  }) async {
    final body = <String, dynamic>{
      'email': email,
      'password': password,
      'code': code,
      'agreements': consent.toJson(),
    };

    final response = await _api.post(
      '/auth/signup/verified',
      body: body,
      auth: false,
    );
    await _startSession(
      accessToken: response['access_token'],
      refreshToken: response['refresh_token'],
    );
    await _initializeAuthenticatedServices();
    AnalyticsService.instance.logSignUp('email');
    return FirstUseStep.fromServer(response['next_step']);
  }

  /// 이메일 가입 여부. 이메일 첫 화면이 로그인과 가입 중 어디로 갈지 정할 때 쓴다.
  Future<bool> isEmailRegistered(String email) async {
    final response = await _api.post(
      '/auth/email-status',
      body: {'email': email},
      auth: false,
    );
    return response['registered'] as bool;
  }

  /// 이메일 로그인. 첫 사용 흐름의 다음 단계를 돌려준다.
  Future<FirstUseStep?> signInWithEmailPassword({
    required String email,
    required String password,
  }) async {
    final response = await _api.post(
      '/auth/login',
      body: {
        'email': email,
        'password': password,
        'terms_version': TermsContent.version,
      },
      auth: false,
    );

    await _startSession(
      accessToken: response['access_token'],
      refreshToken: response['refresh_token'],
    );
    await _initializeAuthenticatedServices();
    AnalyticsService.instance.logLogin('email');
    return FirstUseStep.fromServer(response['next_step']);
  }

  /// Google 로그인 (회원가입 필요 여부 확인)
  Future<SocialLoginResult> signInWithGoogle({required String idToken}) async {
    final response = await _api.post(
      '/auth/oauth/google',
      // 같은 이메일의 다른 계정에 자동으로 연결하지 않는다 (#32)
      body: {
        'id_token': idToken,
        'auto_link': false,
        'terms_version': TermsContent.version,
      },
      auth: false,
    );

    final result = await _handleOAuthResponse(response);
    if (result.success) AnalyticsService.instance.logLogin('google');
    return result;
  }

  /// Apple 로그인 (회원가입 필요 여부 확인)
  Future<SocialLoginResult> signInWithApple({
    required String idToken,
    String? userIdentifier,
    String? fullName,
    String? email,
  }) async {
    final response = await _api.post(
      '/auth/oauth/apple',
      body: {
        'id_token': idToken,
        'auto_link': false,
        'terms_version': TermsContent.version,
        if (userIdentifier != null) 'user_identifier': userIdentifier,
        if (fullName != null) 'full_name': fullName,
        if (email != null) 'email': email,
      },
      auth: false,
    );

    final result = await _handleOAuthResponse(response);
    if (result.success) AnalyticsService.instance.logLogin('apple');
    return result;
  }

  /// OAuth 응답 처리 공통 로직
  Future<SocialLoginResult> _handleOAuthResponse(dynamic response) async {
    final map = response as Map<String, dynamic>;
    final responseStatus = map['status'] as String?;

    if (responseStatus == 'signup_required') {
      return SocialLoginResult.signupNeeded(
        provider: map['provider'] as String? ?? '',
        providerId: map['provider_id'] as String?,
        providerEmail: map['provider_email'] as String?,
      );
    }

    if (responseStatus == 'account_exists') {
      return SocialLoginResult.accountExists(
        email: map['provider_email'] as String? ?? '',
        loginMethods: (map['login_methods'] as List? ?? const []).cast<String>(),
      );
    }

    // 인증 성공 - 토큰 저장
    await _startSession(
      accessToken: map['access_token'] as String,
      refreshToken: map['refresh_token'] as String,
    );
    await _initializeAuthenticatedServices();
    return SocialLoginResult.authenticated(
      firstUseStep: FirstUseStep.fromServer(map['next_step']),
    );
  }

  Future<void> _initializeAuthenticatedServices() async {
    unawaited(PushNotificationService.instance.initialize());
  }

  /// 새 로그인을 시작한다. 로그아웃하지 않은 앞 사람이 있으면 그 사람의 것을 먼저 치운다.
  /// 출시된 앱에서 로그인이 풀린 채 업데이트했으면 앞 사람이 누구였는지 모른다.
  Future<void> _startSession({
    required String accessToken,
    required String refreshToken,
  }) async {
    final before = _tokenService.ownerId;
    if (before == null) {
      await AccountLocalData.putAwayUnknown();
    } else if (before != TokenService.userIdIn(accessToken)) {
      await AccountLocalData.putAway(before);
    }
    await _tokenService.saveTokens(
      accessToken: accessToken,
      refreshToken: refreshToken,
    );
  }

  /// 로그아웃. 보내지 않은 기록과 이 휴대폰에만 있는 사진은 남는다.
  Future<void> signOut() async {
    // 알림을 끊는 요청에서 로그인이 풀릴 수 있어 먼저 읽어 둔다.
    final user = _tokenService.ownerId;
    await PushNotificationService.instance.unregister();
    // 치운 뒤에 늦은 답이 다시 채우지 않게 토큰부터 지운다.
    await _tokenService.clearTokens();
    await AccountLocalData.putAway(user);
  }

  /// 비밀번호 재설정 코드 전송 (이메일)
  Future<void> resetPassword(String email) async {
    await _api.post(
      '/auth/reset-password',
      body: {'email': email},
      auth: false,
    );
  }

  /// 비밀번호 재설정 코드 전송 (휴대폰)
  Future<void> resetPasswordByPhone(String phone) async {
    await _api.post(
      '/auth/reset-password',
      body: {'phone': phone},
      auth: false,
    );
  }

  /// 비밀번호 재설정 코드 검증
  Future<void> verifyResetCode(
    String identifier,
    String code, {
    String method = 'email',
  }) async {
    final body = <String, dynamic>{'code': code};
    if (method == 'phone') {
      body['phone'] = identifier;
    } else {
      body['email'] = identifier;
    }
    await _api.post('/auth/verify-reset-code', body: body, auth: false);
  }

  /// 새 비밀번호 설정
  Future<void> updatePassword({
    required String identifier,
    required String code,
    required String newPassword,
    String method = 'email',
  }) async {
    final body = <String, dynamic>{'code': code, 'new_password': newPassword};
    if (method == 'phone') {
      body['phone'] = identifier;
    } else {
      body['email'] = identifier;
    }
    await _api.post('/auth/update-password', body: body, auth: false);
  }

  /// 로그인한 사용자
  Future<Account> getAccount() async => Account.fromJson(
        await _api.get('/users/me/profile') as Map<String, dynamic>,
      );

  Future<void> updateNickname(String nickname) =>
      _api.put('/users/me/profile', body: {'nickname': nickname});

  /// 회원 탈퇴. 서버가 지웠다고 답한 뒤에만 휴대폰의 데이터를 지운다.
  Future<void> deleteAccount() async {
    final user = _tokenService.userId;
    try {
      await _api.delete('/users/me');
    } on ApiException catch (e) {
      // 앞선 요청이 답만 못 받고 성공했으면 서버에 이 사용자가 없다.
      if (e.statusCode != 401 || e.message != 'User not found') rethrow;
    }
    unawaited(AnalyticsService.instance.logAccountDeleted());
    // 없는 계정의 토큰으로 다른 요청이 나가지 않게 먼저 지운다.
    await _tokenService.clearTokens();
    await PushNotificationService.instance.unregister(tellServer: false);
    if (user != null) await AccountLocalData.erase(user);
  }

  /// 소셜 계정 연결
  Future<LinkedAccount> linkSocialAccount(
    SocialProvider provider, {
    required String idToken,
  }) async {
    final json = await _api.post(
      '/users/me/social-accounts',
      body: {'provider': provider.name, 'id_token': idToken},
    ) as Map<String, dynamic>;
    return LinkedAccount(
      id: json['id'] as String,
      provider: provider,
      email: json['provider_email'] as String?,
    );
  }

  /// 소셜 계정 연결 끊기
  Future<void> unlinkSocialAccount(LinkedAccount account) => _api.delete(
        '/users/me/social-accounts/${account.provider.name}'
        '?account_id=${account.id}',
      );
}
