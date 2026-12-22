import '../models/consultation.dart';
import '../services/api/api_client.dart';

/// 서버가 답하지 못했고 횟수를 쓰지 않았다. 다른 오류(시간 초과, 연결 끊김)는 그대로 던지고,
/// 그때는 서버가 아직 답하고 있을 수 있다.
class QuestionNotAnswered implements Exception {
  const QuestionNotAnswered();
}

/// 지웠거나 내 것이 아닌 대화.
class ConversationNotFound implements Exception {
  const ConversationNotFound();
}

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

  /// 최근 순.
  Future<List<ConversationSummary>> fetchAll();

  /// 없으면 [ConversationNotFound]를 던진다.
  Future<Conversation> fetch(String id);

  /// 답을 화면에 띄웠다. 서버는 소식이 없는 답만 도착 알림을 보낸다.
  Future<void> markSeen(String answerId);
  Future<void> delete(String id);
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
  Future<List<ConversationSummary>> fetchAll() async {
    final response = await _api.get('/consultations') as List;
    return [
      for (final json in response)
        ConversationSummary.fromJson(json as Map<String, dynamic>),
    ];
  }

  @override
  Future<Conversation> fetch(String id) async {
    try {
      final response = await _api.get('/consultations/$id');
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
  Future<void> delete(String id) => _api.delete('/chat/sessions/$id');
}
