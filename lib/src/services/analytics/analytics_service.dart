import 'package:firebase_analytics/firebase_analytics.dart';
import 'package:flutter/widgets.dart';
import 'package:in_app_review/in_app_review.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../firebase/firebase_init.dart';

/// 이벤트 로깅 + 인앱 리뷰 유도.
///
/// Firebase 초기화가 실패한 환경에서는 모든 로깅이 no-op이 된다. `.instance`
/// 접근 자체가 예외를 던지므로 필드로 보관하지 않고 매번 지연 조회한다.
/// 인앱 리뷰는 Firebase와 무관하므로 그대로 동작한다.
class AnalyticsService {
  AnalyticsService._();
  static final instance = AnalyticsService._();

  FirebaseAnalytics? get _analytics =>
      FirebaseInit.isAvailable ? FirebaseAnalytics.instance : null;
  final InAppReview _inAppReview = InAppReview.instance;

  /// 라우터에 넘길 관찰자. Firebase를 쓸 수 없으면 빈 목록이다.
  List<NavigatorObserver> get navigatorObservers {
    final analytics = _analytics;
    if (analytics == null) return const [];
    return [FirebaseAnalyticsObserver(analytics: analytics)];
  }

  /// 테스트에서 보낸 이벤트를 본다.
  @visibleForTesting
  void Function(String name, Map<String, Object> parameters)? debugOnEvent;

  Future<void> _log(String name, [Map<String, Object> parameters = const {}]) {
    debugOnEvent?.call(name, parameters);
    return _analytics?.logEvent(
          name: name,
          parameters: parameters.isEmpty ? null : parameters,
        ) ??
        Future<void>.value();
  }

  Future<void> logScreenView(String screen) {
    debugOnEvent?.call('screen_view', {'screen': screen});
    return _analytics?.logScreenView(screenName: screen) ??
        Future<void>.value();
  }

  // --- 개편 전후 비교 ---
  // 이름과 값은 개편판과 같아야 한다. 바꾸면 비교가 끊긴다.

  /// [screen]은 버튼이 있는 화면의 라우트 이름이다.
  Future<void> logButtonTap(String buttonId, {required String screen}) =>
      _log('button_tap', {'button_id': buttonId, 'screen': screen});

  Future<void> logRecordInputStart({
    required String recordType,
    required String entryPoint,
  }) =>
      _log('record_input_start', {
        'record_type': recordType,
        'entry_point': entryPoint,
      });

  Future<void> logRecordInputSaved({
    required String recordType,
    required String entryPoint,
    required Duration duration,
  }) =>
      _log('record_input_saved', {
        'record_type': recordType,
        'entry_point': entryPoint,
        'duration_ms': duration.inMilliseconds,
        'duration_bucket': durationBucket(duration),
      });

  @visibleForTesting
  static String durationBucket(Duration duration) =>
      switch (duration.inMilliseconds) {
        < 5000 => '0_5s',
        < 10000 => '5_10s',
        < 20000 => '10_20s',
        < 40000 => '20_40s',
        _ => '40s_plus',
      };

  // --- Core Events ---

  Future<void> logSignUp(String method) =>
      _analytics?.logSignUp(signUpMethod: method) ?? Future<void>.value();

  Future<void> logLogin(String method) =>
      _analytics?.logLogin(loginMethod: method) ?? Future<void>.value();

  Future<void> logPetRegistered(String species) =>
      _analytics?.logEvent(name: 'pet_registered', parameters: {'species': species})
          ?? Future<void>.value();

  Future<void> logWeightRecorded(String petId) async {
    await _log('weight_recorded', {'pet_id': petId});
    await _checkReviewPrompt();
  }

  Future<void> logFoodRecorded(String petId, int entryCount) =>
      _log('food_recorded', {'pet_id': petId, 'entry_count': entryCount});

  Future<void> logWaterRecorded(String petId) =>
      _analytics?.logEvent(name: 'water_recorded', parameters: {'pet_id': petId})
          ?? Future<void>.value();

  /// [source]는 직접 쓴 질문이면 `typed`, 추천 질문이면 `suggestion`.
  Future<void> logAiChatSent({required String source}) =>
      _log('ai_chat_sent', {'source': source});

  Future<void> logBhiViewed(String petId) =>
      _analytics?.logEvent(name: 'bhi_viewed', parameters: {'pet_id': petId})
          ?? Future<void>.value();

  Future<void> logPetDeleted() =>
      _analytics?.logEvent(name: 'pet_deleted') ?? Future<void>.value();

  Future<void> logAccountDeleted() =>
      _analytics?.logEvent(name: 'account_deleted') ?? Future<void>.value();

  // --- In-App Review ---

  Future<void> openStoreListing() =>
      _inAppReview.openStoreListing(appStoreId: '6758549078');

  static const _kWeightCountKey = 'analytics_weight_record_count';
  static const _kReviewPromptedKey = 'analytics_review_prompted';
  static const _kReviewThreshold = 5;

  /// 리뷰 유도는 부가 기능이다. 저장 흐름에서 fire-and-forget으로 호출되므로
  /// 실패를 밖으로 던지면 처리되지 않는 비동기 오류가 된다.
  Future<void> _checkReviewPrompt() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final alreadyPrompted = prefs.getBool(_kReviewPromptedKey) ?? false;
      if (alreadyPrompted) return;

      final count = (prefs.getInt(_kWeightCountKey) ?? 0) + 1;
      await prefs.setInt(_kWeightCountKey, count);

      if (count >= _kReviewThreshold) {
        if (await _inAppReview.isAvailable()) {
          await _inAppReview.requestReview();
          await prefs.setBool(_kReviewPromptedKey, true);
        }
      }
    } catch (e) {
      debugPrint('[Analytics] 리뷰 유도 확인 실패: $e');
    }
  }
}
