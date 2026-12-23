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

  bool _collecting = false;

  /// 아직 모아도 되는지 모를 때 일어난 가입과 로그인. 모으면 보내고 아니면 버린다.
  final _waiting = <Future<void> Function(FirebaseAnalytics)>[];

  FirebaseAnalytics? get _firebase =>
      FirebaseInit.isAvailable ? FirebaseAnalytics.instance : null;

  FirebaseAnalytics? get _analytics => _collecting ? _firebase : null;
  final InAppReview _inAppReview = InAppReview.instance;

  /// 이용 통계를 켜거나 끈다. 앱은 꺼진 채로 시작한다(AndroidManifest.xml, Info.plist).
  ///
  /// 켜도 되는지는 `UsageStatsViewModel`이 정한다. Firebase는 이 값을 앱을 다시 켜도
  /// 기억한다. [reset]이면 이 휴대폰의 통계용 번호와 보내지 않은 것을 먼저 지운다.
  Future<void> setCollecting(bool collecting, {bool reset = false}) async {
    _collecting = collecting;
    final waiting = [..._waiting];
    _waiting.clear();
    final analytics = _firebase;
    if (analytics == null) return;
    try {
      if (reset) {
        await analytics.setAnalyticsCollectionEnabled(false);
        await analytics.resetAnalyticsData();
      }
      if (collecting || !reset) {
        await analytics.setAnalyticsCollectionEnabled(collecting);
      }
      if (!collecting) return;
      for (final log in waiting) {
        await log(analytics);
      }
    } catch (e) {
      debugPrint('[Analytics] 켜고 끄기 실패: $e');
    }
  }

  Future<void> _logOrWait(Future<void> Function(FirebaseAnalytics) log) async {
    final analytics = _analytics;
    if (analytics != null) return log(analytics);
    if (!_collecting) _waiting.add(log);
  }

  /// 라우터에 넘길 관찰자. Firebase를 쓸 수 없으면 빈 목록이다.
  List<NavigatorObserver> get navigatorObservers {
    final analytics = _firebase;
    if (analytics == null) return const [];
    // 화면 이름은 라우트의 이름이나 `bird/:id` 같은 틀이라 새 번호가 들어가지 않는다.
    return [
      FirebaseAnalyticsObserver(
        analytics: analytics,
        routeFilter: (route) => _collecting && defaultRouteFilter(route),
      ),
    ];
  }

  // --- Core Events ---
  // 새 번호, 회원 번호, 회원이 적은 글은 넣지 않는다.

  Future<void> logSignUp(String method) =>
      _logOrWait((analytics) => analytics.logSignUp(signUpMethod: method));

  Future<void> logLogin(String method) =>
      _logOrWait((analytics) => analytics.logLogin(loginMethod: method));

  Future<void> logPetRegistered(String species) =>
      _analytics?.logEvent(name: 'pet_registered', parameters: {'species': species})
          ?? Future<void>.value();

  Future<void> logWeightRecorded() async {
    await _analytics?.logEvent(name: 'weight_recorded');
    await _checkReviewPrompt();
  }

  Future<void> logFoodRecorded(int entryCount) =>
      _analytics?.logEvent(name: 'food_recorded', parameters: {
        'entry_count': entryCount,
      }) ?? Future<void>.value();

  Future<void> logAiChatSent() =>
      _analytics?.logEvent(name: 'ai_chat_sent') ?? Future<void>.value();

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
