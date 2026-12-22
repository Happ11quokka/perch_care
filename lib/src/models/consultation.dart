import 'dart:convert';

/// 앵박사 대화 (`/consultations`). 화면에 보이는 "붙인 기록"은 서버가 답할 때 실제로 쓴 것이다.
class ConversationSummary {
  const ConversationSummary({
    required this.id,
    required this.title,
    required this.birds,
    required this.lastMessageAt,
    this.canContinue = true,
  });

  factory ConversationSummary.fromJson(Map<String, dynamic> json) =>
      ConversationSummary(
        id: json['id'] as String,
        title: (json['title'] as String).replaceAll(_notOneLine, ' ').trim(),
        birds: _list(json['birds'], ConversationBird.fromJson),
        lastMessageAt:
            DateTime.parse(json['last_message_at'] as String).toLocal(),
        canContinue: json['can_continue'] as bool,
      );

  /// 줄바꿈과 보이지 않는 글자. 글의 방향을 바꾸는 글자는 옆에 있는 글까지 뒤집는다.
  static final _notOneLine = RegExp(
    r'[\s\p{Cc}\u061C\u200B\u200E\u200F\u202A-\u202E\u2066-\u2069\uFEFF]+',
    unicode: true,
  );

  final String id;

  /// 첫 질문의 앞부분, 한 줄. 비어 있을 수 있다.
  final String title;

  /// 연결한 새. 최대 두 마리이고, 지운 새도 이름이 남는다.
  final List<ConversationBird> birds;
  final DateTime lastMessageAt;

  /// 출시된 앱에서 나눈 대화는 읽기만 한다. 앵박사가 그 답을 모르므로 이어 물으면 새 대화로 시작한다.
  final bool canContinue;

  /// 지우지 않은 새.
  List<String> get birdIds => [for (final bird in birds) ?bird.id];

  /// 정확히 [birdIds]만 연결한 대화인지. 순서는 보지 않는다.
  bool isAbout(List<String> birdIds) =>
      birds.length == birdIds.length &&
      birds.every((bird) => birdIds.contains(bird.id));
}

class ConversationBird {
  const ConversationBird({required this.id, required this.name});

  factory ConversationBird.fromJson(Map<String, dynamic> json) =>
      ConversationBird(id: json['id'] as String?, name: json['name'] as String);

  /// 지운 새는 null.
  final String? id;
  final String name;
}

class Conversation {
  const Conversation({
    required this.summary,
    required this.messages,
    this.hasEarlier = false,
  });

  factory Conversation.fromJson(Map<String, dynamic> json) => Conversation(
        summary: ConversationSummary.fromJson(json),
        messages: _list(json['messages'], ConsultationMessage.fromJson),
        hasEarlier: json['has_earlier'] as bool,
      );

  final ConversationSummary summary;

  /// 오래된 순. 답은 그 질문 바로 뒤에 있다.
  final List<ConsultationMessage> messages;

  /// 더 앞의 메시지가 서버에 있다.
  final bool hasEarlier;
}

enum QuestionState {
  answered,

  /// 서버가 답하는 중이거나, 답을 받지 못해 어떻게 됐는지 모른다.
  answering,

  /// 답하지 못했다. 횟수를 쓰지 않았다.
  unanswered,
}

class ConsultationMessage {
  const ConsultationMessage({
    required this.id,
    required this.text,
    this.question,
    this.answer,
    this.records = const [],
  });

  factory ConsultationMessage.fromJson(Map<String, dynamic> json) =>
      ConsultationMessage(
        id: json['id'] as String,
        text: json['content'] as String,
        question: json['role'] == 'user'
            ? QuestionState.values.asNameMap()[json['state']] ??
                QuestionState.answered
            : null,
        answer: switch (json['answer']) {
          final Map<String, dynamic> answer =>
            ConsultationAnswer.fromJson(answer),
          _ => null,
        },
        records: _list(json['records'] ?? const [], BirdRecords.fromJson),
      );

  final String id;
  final String text;

  /// 질문이면 상태, 앵박사의 답이면 null.
  final QuestionState? question;

  /// 나눠 쓴 답. 없으면 [text]를 그대로 보여 준다(출시된 앱에서 받은 답).
  final ConsultationAnswer? answer;

  /// 이 답을 쓸 때 AI에 보낸 새들의 기록.
  final List<BirdRecords> records;

  bool get isQuestion => question != null;

  ConsultationMessage withState(QuestionState state) =>
      ConsultationMessage(id: id, text: text, question: state);
}

class ConsultationAnswer {
  const ConsultationAnswer({
    required this.headline,
    this.fromRecords = const [],
    this.care = const [],
    this.seeVet = const [],
  });

  factory ConsultationAnswer.fromJson(Map<String, dynamic> json) =>
      ConsultationAnswer(
        headline: json['headline'] as String,
        fromRecords: [
          for (final bird in json['from_records'] as List)
            (
              name: (bird as Map<String, dynamic>)['name'] as String,
              lines: (bird['lines'] as List).cast<String>(),
            ),
        ],
        care: (json['care'] as List).cast<String>(),
        seeVet: (json['see_vet'] as List).cast<String>(),
      );

  final String headline;

  /// 기록에서 보이는 것. 새마다 따로다.
  final List<({String name, List<String> lines})> fromRecords;
  final List<String> care;

  /// 병원에 갈 때.
  final List<String> seeVet;
}

/// AI에 보낸 한 마리의 기록.
class BirdRecords {
  const BirdRecords({
    required this.birdId,
    required this.name,
    required this.start,
    required this.end,
    this.weights = const [],
    this.weightChange,
    this.mealDays = 0,
    this.noteDays = 0,
    this.photoChecks = 0,
    this.comparedWithUsual,
    this.fingerprint = '',
  });

  factory BirdRecords.fromJson(Map<String, dynamic> json) => BirdRecords(
        birdId: json['bird_id'] as String,
        name: json['name'] as String,
        start: DateTime.parse(json['start'] as String),
        end: DateTime.parse(json['end'] as String),
        weights: _list(
          json['weights'],
          (day) => (
            date: DateTime.parse(day['date'] as String),
            weight: (day['weight'] as num).toDouble(),
          ),
        ),
        weightChange: ((json['weight_change']
                as Map<String, dynamic>?)?['grams'] as num?)
            ?.toDouble(),
        mealDays: (json['meals'] as List).length,
        noteDays: (json['notes'] as List).length,
        photoChecks: (json['photo_checks'] as List).length,
        comparedWithUsual: json['compared_with_usual'] as String?,
        fingerprint: jsonEncode(json),
      );

  final String birdId;
  final String name;

  /// 첫날과 마지막 날. 둘 다 들어간다.
  final DateTime start;
  final DateTime end;

  /// 하루 대표값, 오래된 순.
  final List<({DateTime date, double weight})> weights;

  /// 첫 기록과 마지막 기록의 차이(g). 하루만 쟀으면 null.
  final double? weightChange;

  final int mealDays;
  final int noteDays;
  final int photoChecks;

  /// `HealthMessage`의 key.
  final String? comparedWithUsual;

  /// 앞 답에 붙인 기록과 같은지 볼 때 쓴다.
  final String fingerprint;

  int get days =>
      DateTime.utc(end.year, end.month, end.day)
          .difference(DateTime.utc(start.year, start.month, start.day))
          .inDays +
      1;

  bool get isEmpty =>
      weights.isEmpty && mealDays == 0 && noteDays == 0 && photoChecks == 0;
}

/// 질문을 보낸 결과.
sealed class AskResult {
  const AskResult();

  factory AskResult.fromJson(Map<String, dynamic> json) =>
      json['outcome'] == 'limit_reached'
          ? QuestionLimitReached(
              limit: json['monthly_limit'] as int,
              resetsAt: DateTime.parse(json['resets_at'] as String).toLocal(),
            )
          : QuestionAnswered(
              conversation: ConversationSummary.fromJson(
                json['conversation'] as Map<String, dynamic>,
              ),
              question: ConsultationMessage.fromJson(
                json['question'] as Map<String, dynamic>,
              ),
              answer: ConsultationMessage.fromJson(
                json['answer'] as Map<String, dynamic>,
              ),
            );
}

class QuestionAnswered extends AskResult {
  const QuestionAnswered({
    required this.conversation,
    required this.question,
    required this.answer,
  });

  final ConversationSummary conversation;
  final ConsultationMessage question;
  final ConsultationMessage answer;
}

/// 이번 달 질문을 다 써서 묻지 않았다. 서버에 저장되지 않는다.
class QuestionLimitReached extends AskResult {
  const QuestionLimitReached({required this.limit, required this.resetsAt});

  final int limit;
  final DateTime resetsAt;
}

List<T> _list<T>(Object? json, T Function(Map<String, dynamic>) fromJson) =>
    [for (final item in json as List) fromJson(item as Map<String, dynamic>)];
