import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../api/api_client.dart';

/// 출시된 앱이 이 휴대폰에만 남긴 대화를 서버로 옮긴다.
///
/// 출시된 앱은 새마다 최근 메시지 100개를 휴대폰에 남겼다. 대부분은 서버에도 있지만 서버 저장이
/// 생기기 전이나 저장에 실패한 때의 것은 여기에만 있다. 무엇이 없는지는 서버가 고른다.
class PhoneConversations {
  PhoneConversations({Future<void> Function(Map<String, dynamic> body)? send})
      : _send = send ??
            ((body) =>
                ApiClient.instance.post('/consultations/from-phone', body: body));

  static final instance = PhoneConversations();

  final Future<void> Function(Map<String, dynamic> body) _send;
  Future<void>? _bringing;

  /// [birdIds]의 대화를 옮기고 휴대폰에서 지운다. 못 옮긴 것은 남겨 두었다가 다음에 다시 한다.
  ///
  /// 새 없이 나눈 대화(`chat_history_global`)는 어느 계정의 것인지 알 수 없어 옮기지 않는다.
  Future<void> bring(Iterable<String> birdIds) => _bringing ??=
      _bring(birdIds.toList()).whenComplete(() => _bringing = null);

  Future<void> _bring(List<String> birdIds) async {
    final prefs = await SharedPreferences.getInstance();
    for (final birdId in birdIds) {
      final key = 'chat_history_$birdId';
      final log = prefs.getString(key);
      if (log == null) continue;
      try {
        final messages = _messagesIn(log);
        if (messages.isNotEmpty) {
          await _send({'bird_id': birdId, 'messages': messages});
        }
        await prefs.remove(key);
      } catch (e) {
        if (kDebugMode) debugPrint('[PhoneConversations] ${e.runtimeType}');
      }
    }
  }

  static List<Map<String, String>> _messagesIn(String log) {
    final messages = <Map<String, String>>[];
    for (final json in (jsonDecode(log) as List).cast<Map<String, dynamic>>()) {
      final text = (json['text'] as String).replaceAll('\u0000', '');
      final isQuestion = json['role'] == 'user';
      if (!isQuestion && _notAnswers.contains(text)) {
        // 답을 받지 못한 질문이다. 옮길 대화가 없다.
        if (messages.lastOrNull?['role'] == 'user') messages.removeLast();
        continue;
      }
      if (text.trim().isEmpty) continue;
      messages.add({
        'role': isQuestion ? 'user' : 'assistant',
        'text': text,
        'sent_at': DateTime.parse(json['timestamp'] as String)
            .toUtc()
            .toIso8601String(),
      });
    }
    return messages;
  }

  /// 출시된 앱이 답 자리에 넣은 안내. 답처럼 저장되어 있다.
  static const _notAnswers = {
    '답변을 준비하고 있어요...',
    'Preparing an answer...',
    '正在准备回答...',
    'AI 응답에 실패했어요. 잠시 후 다시 시도해 주세요.',
    'AI response failed. Please try again later.',
    'AI响应失败，请稍后重试。',
    '이번 달 사용 한도에 도달했어요. 다음 달에 다시 이용할 수 있어요.',
    "You've reached this month's usage limit. It resets next month.",
    '本月使用次数已达上限，下月将重置。',
    '오늘의 무료 사용 횟수를 모두 사용했어요. 프리미엄으로 업그레이드하면 무제한으로 이용할 수 있어요.',
    "You've used all free queries for today. Upgrade to Premium for unlimited access.",
    '今日免费使用次数已用完。升级到高级版可无限使用。',
    '이번 달 무료 사용 횟수를 모두 사용했어요. 프리미엄으로 업그레이드하면 무제한으로 이용할 수 있어요.',
    "You've used all free queries for this month. Upgrade to Premium for unlimited access.",
    '本月免费使用次数已用完。升级到高级版可无限使用。',
  };
}
