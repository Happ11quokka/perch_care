import '../models/consultation.dart';
import '../services/api/api_client.dart';
import '../services/chat/phone_conversations.dart';

/// 서버가 답하지 못했고 횟수를 쓰지 않았다. 다른 오류(시간 초과, 연결 끊김)는 그대로 던지고,
/// 그때는 서버가 아직 답하고 있을 수 있다.
class QuestionNotAnswered implements Exception {
  const QuestionNotAnswered();
}

/// 지웠거나 내 것이 아닌 대화.
class ConversationNotFound implements Exception {
  const ConversationNotFound();
}

/// 한 번에 받을 수 있는 대화의 수.
const int maxConversationPage = 200;

/// 앵박사 대화. 서버에만 저장한다.
abstract class ConsultationRepository {
  /// 묻고 답을 기다린다. 두 id는 앱이 만든다. 같은 [questionId]를 다시 보내면 질문이 하나로 남고
  /// 횟수도 한 번이다. [conversationId]가 아직 없는 대화면 [birdIds]를 연결해 새로 만든다.
  /// [photoCheckId]는 그 새들 중 하나의 사진 확인 결과, [aboutDate]는 어느 날의 기록을 묻는지다.
  Future<AskResult> ask({
    required String questionId,
    required String conversationId,
    required List<String> birdIds,
    required String text,
    String? photoCheckId,
    DateTime? aboutDate,
  });

  /// 최근 순 [limit]개. [after]를 주면 그 대화보다 오래된 것이다.
  Future<List<ConversationSummary>> fetchPage({
    ConversationSummary? after,
    int limit = 30,
  });

  /// 최근 메시지. [before]를 주면 그 메시지보다 앞의 것이다. 없는 대화면 [ConversationNotFound].
  Future<Conversation> fetch(String id, {String? before});

  /// 답을 화면에 띄웠다. 서버는 소식이 없는 답만 도착 알림을 보낸다.
  Future<void> markSeen(String answerId);

  /// 서버에서 지운다. 이미 지운 대화면 그대로 끝난다.
  Future<void> delete(String id);

  /// 출시된 앱이 휴대폰에만 남긴 대화를 서버로 옮긴다. 못 옮긴 것은 다음에 다시 한다.
  Future<void> bringFromPhone(List<String> birdIds);
}

class ConsultationRepositoryImpl implements ConsultationRepository {
  // 스플래시가 ApiClient를 다시 만들기 때문에 호출할 때 가져온다.
  ApiClient get _api => ApiClient.instance;

  @override
  Future<AskResult> ask({
    required String questionId,
    required String conversationId,
    required List<String> birdIds,
    required String text,
    String? photoCheckId,
    DateTime? aboutDate,
  }) async {
    try {
      final response = await _api.postAI(
        '/consultations/questions',
        body: {
          'id': questionId,
          'conversation_id': conversationId,
          'bird_ids': birdIds,
          'text': text,
          'photo_check_id': ?photoCheckId,
          'about_date': ?aboutDate?.toIso8601String().split('T').first,
        },
      );
      return AskResult.fromJson(response as Map<String, dynamic>);
    } on ApiException catch (e) {
      // 409는 같은 질문에 아직 답하는 중, 503·504는 서버 앞에서 끊긴 것이다.
      if (const {409, 503, 504}.contains(e.statusCode)) rethrow;
      throw const QuestionNotAnswered();
    }
  }

  @override
  Future<List<ConversationSummary>> fetchPage({
    ConversationSummary? after,
    int limit = 30,
  }) async {
    final response = await _api.get(
      '/consultations',
      queryParams: {
        'limit': '$limit',
        if (after != null) ...{
          'before': after.lastMessageAt.toUtc().toIso8601String(),
          'before_id': after.id,
        },
      },
    ) as List;
    return [
      for (final json in response)
        ConversationSummary.fromJson(json as Map<String, dynamic>),
    ];
  }

  @override
  Future<Conversation> fetch(String id, {String? before}) async {
    try {
      final response = await _api.get(
        '/consultations/$id',
        queryParams: before == null ? null : {'before': before},
      );
      return Conversation.fromJson(response as Map<String, dynamic>);
    } on ApiException catch (e) {
      if (e.statusCode == 404) throw const ConversationNotFound();
      rethrow;
    }
  }

  @override
  Future<void> markSeen(String answerId) =>
      _api.post('/consultations/seen', body: {'answer_id': answerId});

  @override
  Future<void> delete(String id) async {
    try {
      await _api.delete('/chat/sessions/$id');
    } on ApiException catch (e) {
      if (e.statusCode != 404) rethrow;
    }
  }

  @override
  Future<void> bringFromPhone(List<String> birdIds) =>
      PhoneConversations.instance.bring(birdIds);
}
