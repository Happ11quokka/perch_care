import 'dart:async';
import 'dart:math';

import 'package:perch_care/src/models/consultation.dart';
import 'package:perch_care/src/repositories/consultation_repository.dart';

/// 서버가 저장한 앵박사 대화를 흉내 낸다. 응답은 서버가 보내는 모양 그대로다.
class FakeConsultations implements ConsultationRepository {
  /// 서버에 있는 대화의 JSON, 최근 순.
  final stored = <Map<String, dynamic>>[];

  /// 받은 질문.
  final asked = <
      ({
        String id,
        String conversation,
        List<String> birds,
        String text,
        String? photo,
        DateTime? day,
      })>[];

  /// 답을 주는 방법. 던지면 실패다.
  Future<Map<String, dynamic>> Function(String id, String text)? answer;
  bool offline = false;

  /// 한 번에 주는 메시지의 수. 답도 하나로 센다.
  int messagePage = 200;

  /// 휴대폰의 대화를 옮기라고 받은 새들.
  final broughtFor = <List<String>>[];

  /// 보았다고 알린 답.
  final seen = <String>[];

  @override
  Future<AskResult> ask({
    required String questionId,
    required String conversationId,
    required List<String> birdIds,
    required String text,
    String? photoCheckId,
    DateTime? aboutDate,
  }) async {
    asked.add(
      (
        id: questionId,
        conversation: conversationId,
        birds: birdIds,
        text: text,
        photo: photoCheckId,
        day: aboutDate,
      ),
    );
    return AskResult.fromJson(await answer!(questionId, text));
  }

  @override
  Future<List<ConversationSummary>> fetchPage({
    ConversationSummary? after,
    int limit = 30,
  }) async {
    if (offline) throw Exception('offline');
    return stored
        .skip(stored.indexWhere((c) => c['id'] == after?.id) + 1)
        .take(limit)
        .map(ConversationSummary.fromJson)
        .toList();
  }

  @override
  Future<Conversation> fetch(String id, {String? before}) async {
    if (offline) throw Exception('offline');
    final json = stored.where((c) => c['id'] == id).firstOrNull;
    if (json == null) throw const ConversationNotFound();
    final messages = json['messages'] as List<Map<String, dynamic>>;
    final end = before == null
        ? messages.length
        : messages.indexWhere((m) => m['id'] == before);
    final start = max(0, end - messagePage);
    return Conversation.fromJson({
      ...json,
      'messages': messages.sublist(start, end),
      'has_earlier': start > 0,
    });
  }

  @override
  Future<void> bringFromPhone(List<String> birdIds) async =>
      broughtFor.add(birdIds);

  @override
  Future<void> markSeen(String answerId) async {
    if (offline) throw Exception('offline');
    seen.add(answerId);
  }

  @override
  Future<void> delete(String id) async {
    if (offline) throw Exception('offline');
    stored.removeWhere((c) => c['id'] == id);
  }
}

Map<String, dynamic> conversationJson(
  String id,
  Map<String?, String> birds, {
  List<Map<String, dynamic>> messages = const [],
  String title = '질문',
  String at = '2026-12-09T01:00:00Z',
  bool canContinue = true,
}) =>
    {
      'id': id,
      'title': title,
      'birds': [
        for (final MapEntry(:key, :value) in birds.entries)
          {'id': key, 'name': value},
      ],
      'started_at': at,
      'last_message_at': at,
      'message_count': messages.length,
      'can_continue': canContinue,
      'messages': messages,
    };

Map<String, dynamic> questionJson(
  String id,
  String text, {
  String state = 'answered',
  Map<String, dynamic>? photo,
  String? aboutDate,
}) =>
    {
      'id': id,
      'role': 'user',
      'content': text,
      'created_at': '2026-12-09T01:00:00Z',
      'state': state,
      'photo': photo,
      'about_date': aboutDate,
      'answer': null,
      'records': null,
    };

Map<String, dynamic> answerJson(
  String id, {
  String text = '글로 된 답',
  Map<String, dynamic>? answer,
  List<Map<String, dynamic>>? records,
  Map<String, dynamic>? basis,
  bool suggestPhoto = false,
  Map<String, dynamic>? judgment,
}) =>
    {
      'id': id,
      'role': 'assistant',
      'content': text,
      'created_at': '2026-12-09T01:00:05Z',
      'state': null,
      'answer': answer,
      'records': records,
      'basis': basis,
      'suggest_photo': suggestPhoto,
      'judgment': judgment,
    };

Map<String, dynamic> photoJson(
  String checkId, {
  String birdId = 'a',
  String birdName = '콩이',
  List<String> lines = const ['변이 노란색으로 보여요'],
  String? imageUrl,
}) =>
    {
      'check_id': checkId,
      'deleted': false,
      'bird_id': birdId,
      'bird_name': birdName,
      'date': '2026-12-09',
      'target': 'droppings',
      'signs': ['feces_yellow'],
      'lines': lines,
      'image_url': imageUrl,
    };

const photoUnavailableJson = <String, dynamic>{
  'outcome': 'photo_unavailable',
  'conversation': null,
  'question': null,
  'answer': null,
  'monthly_limit': null,
  'resets_at': null,
};

Map<String, dynamic> answeredJson(
  Map<String, dynamic> conversation,
  Map<String, dynamic> question,
  Map<String, dynamic> answer,
) =>
    {
      'outcome': 'answered',
      'conversation': conversation,
      'question': question,
      'answer': answer,
      'monthly_limit': null,
      'resets_at': null,
    };

const limitReachedJson = <String, dynamic>{
  'outcome': 'limit_reached',
  'conversation': null,
  'question': null,
  'answer': null,
  'monthly_limit': 30,
  'resets_at': '2027-01-01T00:00:00Z',
};

/// 다 썼지만 위급한 증상을 물었다.
Map<String, dynamic> limitWithGuidanceJson(
  List<String> care, {
  String headline = '바로 조류를 진료하는 병원에 연락해 주세요.',
}) =>
    {
      ...limitReachedJson,
      'guidance': {
        'headline': headline,
        'from_records': <Object>[],
        'care': care,
        'see_vet': <String>[],
      },
    };

/// [weights]는 하루에 하나씩, 마지막이 12월 9일이다.
Map<String, dynamic> recordsJson(
  String birdId,
  String name, {
  List<double> weights = const [],
  int mealDays = 0,
  String? memo,
  String compared = 'need_records',
  double? accuracy,
}) {
  String day(int ago) => '2026-12-${'${9 - ago}'.padLeft(2, '0')}';
  return {
    'bird_id': birdId,
    'name': name,
    'facts': ['퀘이커', '2살'],
    'start': '2026-11-10',
    'end': '2026-12-09',
    'weights': [
      for (final (i, weight) in weights.indexed)
        {'date': day(weights.length - 1 - i), 'weight': weight},
    ],
    'weight_change': weights.length < 2
        ? null
        : {
            'start_date': day(weights.length - 1),
            'end_date': day(0),
            'grams': weights.last - weights.first,
          },
    'weight_change_7d': null,
    'meals': [
      for (var i = 0; i < mealDays; i++) {'date': day(i), 'grams': 5.5},
    ],
    'notes': [
      if (memo != null) {'date': day(0), 'energy': 'bad', 'memo': memo},
    ],
    'photo_checks': <Object>[],
    'compared_with_usual': compared,
    'accuracy': accuracy,
  };
}
