import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../data/terms_content.dart';
import '../models/first_use.dart';
import '../services/api/api_client.dart';
import '../services/api/token_service.dart';

/// 첫 사용 흐름의 진행. 기준은 서버라 다른 휴대폰에서도 이어진다.
///
/// 단계를 마치는 메서드는 다음에 할 단계를 돌려주고, 저장하지 못하면 예외를 던진다.
abstract class FirstUseRepository {
  /// 다음에 할 단계. 흐름이 없거나 끝났으면 null.
  ///
  /// 이 휴대폰에서 끝난 것을 확인한 사용자는 약관이 바뀔 때까지 서버에 묻지 않는다. 서버에
  /// 묻지 못하면 마지막으로 알던 단계를 돌려준다. 다시 동의받는 일은 연결됐을 때만 한다.
  Future<FirstUseStep?> nextStep();

  /// 로그인 응답이나 앱이 알아낸 단계를 기억한다.
  Future<void> remember(FirstUseStep? step);

  Future<FirstUseStep?> agreeToTerms(TermsConsent consent);

  /// 바뀐 약관에 다시 동의한다.
  Future<FirstUseStep?> reagree(TermsConsent consent);

  /// 이름 칸에 미리 넣을 이름. 소셜 로그인이 알려 준 이름이고 없을 수 있다.
  Future<String?> suggestedNickname();

  Future<FirstUseStep?> saveNickname(String nickname);

  /// 이 휴대폰에서 이 사용자에게 기록 알림을 권한 적이 있는지.
  Future<bool> reminderAsked();

  /// 기록 알림을 권했다고 남긴다. 첫 사용 흐름이면([inFlow]) 흐름도 끝난다.
  ///
  /// 서버에 알리지 못해도 예외를 던지지 않고, 앱을 다시 켤 때 한 번 더 알린다.
  Future<void> finishReminder({required bool inFlow});
}

class FirstUseRepositoryImpl implements FirstUseRepository {
  FirstUseRepositoryImpl({TokenService? tokenService})
      : _tokenService = tokenService ?? TokenService.instance;

  static const _path = '/users/me/first-use';

  final TokenService _tokenService;

  // 스플래시가 ApiClient를 다시 만들기 때문에 호출할 때 가져온다.
  ApiClient get _api => ApiClient.instance;

  /// 할 단계가 없다는 뜻. 어느 약관까지 동의했는지도 함께 남아, 글이 바뀌면 다시 묻는다.
  static const _done = 'done ${TermsContent.version}';

  // 사람마다 달라 사용자별로 저장한다.
  String get _stepKey => 'first_use_step_${_tokenService.userId}';
  String get _askedKey => 'reminder_asked_${_tokenService.userId}';

  @override
  Future<FirstUseStep?> nextStep() async {
    if (_tokenService.userId == null) return null;
    final prefs = await SharedPreferences.getInstance();
    final known = prefs.getString(_stepKey);
    if (known == _done) return null;
    FirstUseStep? step;
    try {
      step = await _save(
        await _api.get(
          _path,
          queryParams: const {'terms_version': TermsContent.version},
        ),
      );
    } catch (e) {
      debugPrint('[FirstUse] fetch failed: $e');
      step = FirstUseStep.fromServer(known);
      if (step == FirstUseStep.reagree) return null;
    }
    if (step == FirstUseStep.reminder && await reminderAsked()) {
      // 답은 이미 받았는데 서버에 알리지 못했다.
      await finishReminder(inFlow: true);
      return null;
    }
    return step;
  }

  @override
  Future<void> remember(FirstUseStep? step) async {
    if (_tokenService.userId == null) return;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_stepKey, step?.name ?? _done);
  }

  Future<FirstUseStep?> _save(dynamic response) async {
    final name = (response as Map<String, dynamic>)['next_step'];
    final step = FirstUseStep.fromServer(name);
    // 모르는 단계는 끝난 것으로 기억하지 않는다.
    if (step != null || name == null) await remember(step);
    return step;
  }

  @override
  Future<FirstUseStep?> agreeToTerms(TermsConsent consent) async => _save(
        await _api.post(
          '$_path/terms',
          body: {'agreements': consent.toJson()},
        ),
      );

  @override
  Future<FirstUseStep?> reagree(TermsConsent consent) async => _save(
        await _api.post(
          '$_path/reagree',
          body: {'agreements': consent.toJson()},
        ),
      );

  @override
  Future<String?> suggestedNickname() async {
    final profile = await _api.get('/users/me/profile');
    return (profile as Map<String, dynamic>)['nickname'] as String?;
  }

  @override
  Future<FirstUseStep?> saveNickname(String nickname) async => _save(
        await _api.post('$_path/nickname', body: {'nickname': nickname}),
      );

  @override
  Future<bool> reminderAsked() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getBool(_askedKey) ?? false;
  }

  @override
  Future<void> finishReminder({required bool inFlow}) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(_askedKey, true);
    if (!inFlow) return;
    try {
      await _save(await _api.post('$_path/reminder'));
    } catch (e) {
      debugPrint('[FirstUse] finish failed: $e');
    }
  }
}
