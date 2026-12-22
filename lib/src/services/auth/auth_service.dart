import 'dart:async';
import 'package:firebase_messaging/firebase_messaging.dart';
import '../../models/first_use.dart';
import '../api/api_client.dart';
import '../api/token_service.dart';
import '../daily_record/day_progress_storage.dart';
import '../food/meal_service.dart';
import '../records/month_cache.dart';
import '../food/registered_food_service.dart';
import '../pet/pet_local_cache_service.dart';
import '../pet/pet_service.dart';
import '../sync/sync_service.dart';
import '../weight/weight_service.dart';
import '../storage/health_check_storage_service.dart';
import '../storage/chat_storage_service.dart';
import '../coach_mark/coach_mark_service.dart';
import '../analytics/analytics_service.dart';
import '../firebase/firebase_init.dart';
import '../push/push_notification_service.dart';
import '../storage/local_image_storage_service.dart';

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

/// 연동된 소셜 계정 정보
class LinkedSocialAccount {
  final String provider;
  final String? providerEmail;
  final String createdAt;

  const LinkedSocialAccount({
    required this.provider,
    this.providerEmail,
    required this.createdAt,
  });

  factory LinkedSocialAccount.fromJson(Map<String, dynamic> json) {
    return LinkedSocialAccount(
      provider: json['provider'] as String,
      providerEmail: json['provider_email'] as String?,
      createdAt: json['created_at'] as String? ?? '',
    );
  }
}

/// FastAPI 기반 인증 서비스
class AuthService {
  AuthService._();
  static final AuthService instance = AuthService._();

  final _api = ApiClient.instance;
  final _tokenService = TokenService.instance;
  final _petCache = PetLocalCacheService.instance;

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
    await _tokenService.saveTokens(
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
      body: {'email': email, 'password': password},
      auth: false,
    );

    await _tokenService.saveTokens(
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
      body: {'id_token': idToken, 'auto_link': false},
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
    await _tokenService.saveTokens(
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

  /// 로그아웃
  Future<void> signOut() async {
    // FCM 디바이스 토큰 삭제 (서버에서 푸시 대상 제거)
    try {
      final fcmToken = FirebaseInit.isAvailable
          ? await FirebaseMessaging.instance.getToken()
          : null;
      if (fcmToken != null) {
        await _api.delete('/users/me/device-token', body: {'token': fcmToken});
      }
    } catch (_) {
      // 토큰 삭제 실패해도 로그아웃은 진행
    }
    // 인메모리 캐시 무효화
    PetService.instance.invalidateCache();
    WeightService.instance.clearAllRecords();

    // 로컬 스토리지 정리
    await _petCache.clearAll();
    await LocalImageStorageService.instance.clearAll();
    await HealthCheckStorageService.instance.clearAll();
    await ChatStorageService.instance.clearAllMessages();
    await CoachMarkService.instance.clearAll();
    await PushNotificationService.instance.dispose();
    await _tokenService.clearTokens();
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

  /// 프로필 조회
  Future<Map<String, dynamic>?> getProfile() async {
    if (!isLoggedIn) return null;
    final response = await _api.get('/users/me/profile');
    return response as Map<String, dynamic>;
  }

  /// 프로필 업데이트
  Future<void> updateProfile({String? nickname, String? avatarUrl}) async {
    final updates = <String, dynamic>{};
    if (nickname != null) updates['nickname'] = nickname;
    if (avatarUrl != null) updates['avatar_url'] = avatarUrl;

    if (updates.isNotEmpty) {
      await _api.put('/users/me/profile', body: updates);
    }
  }

  // --- 소셜 계정 연동 관리 ---

  /// 회원 탈퇴
  Future<void> deleteAccount() async {
    AnalyticsService.instance.logAccountDeleted();
    await _api.delete('/users/me');

    // 인메모리 캐시 무효화
    PetService.instance.invalidateCache();
    WeightService.instance.clearAllRecords();

    // 로컬 스토리지 정리
    await SyncService.instance.discardCurrentUser();
    await RegisteredFoodService.instance.local.clear();
    await MealService.instance.clearLocal();
    MonthCache.instance.clear();
    await DayProgressStorage.instance.clear();
    await _petCache.clearAll();
    await LocalImageStorageService.instance.clearAll();
    await HealthCheckStorageService.instance.clearAll();
    await ChatStorageService.instance.clearAllMessages();
    await CoachMarkService.instance.clearAll();
    await _tokenService.clearTokens();
  }

  /// 소셜 계정 연동
  Future<void> linkSocialAccount({
    required String provider,
    String? idToken,
    String? accessToken,
    String? providerId,
    String? providerEmail,
  }) async {
    await _api.post(
      '/users/me/social-accounts',
      body: {
        'provider': provider,
        if (idToken != null) 'id_token': idToken,
        if (accessToken != null) 'access_token': accessToken,
        if (providerId != null) 'provider_id': providerId,
        if (providerEmail != null) 'provider_email': providerEmail,
      },
    );
  }

  /// 연동된 소셜 계정 목록 조회
  Future<List<LinkedSocialAccount>> getSocialAccounts() async {
    final response = await _api.get('/users/me/social-accounts');
    final list = response as List<dynamic>;
    return list
        .map((e) => LinkedSocialAccount.fromJson(e as Map<String, dynamic>))
        .toList();
  }

  /// 소셜 계정 연동 해제
  Future<void> unlinkSocialAccount(String provider) async {
    await _api.delete('/users/me/social-accounts/$provider');
  }
}
