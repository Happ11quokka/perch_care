import 'dart:async';
import 'dart:math';

import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:uuid/uuid.dart';

import '../../models/consultation.dart';
import '../../providers/repository_providers.dart';
import '../../repositories/consultation_repository.dart';
import '../auth/session_view_model.dart';
import 'ai_quota_view_model.dart';

/// 여는 대화. [id]가 있으면 그 대화, [startNew]면 새 대화, 아니면 그 새들과 마지막으로 나눈
/// 대화다.
@immutable
class ConversationTarget {
  const ConversationTarget({
    this.id,
    this.birdIds = const [],
    this.startNew = false,
  });

  final String? id;
  final List<String> birdIds;
  final bool startNew;

  @override
  bool operator ==(Object other) =>
      other is ConversationTarget &&
      other.id == id &&
      other.startNew == startNew &&
      listEquals(other.birdIds, birdIds);

  @override
  int get hashCode => Object.hash(id, startNew, Object.hashAll(birdIds));
}

/// 마지막 질문의 답을 기다리는 모양.
enum AnswerWait {
  none,
  started,

  /// 오래 걸린다. 요청이 끊겼어도 서버는 답하고 있을 수 있어 이어서 확인한다.
  late,

  /// 연결이 안 돼 확인하지 못한다.
  offline,
}

class ConversationState {
  const ConversationState({
    this.conversation,
    this.messages = const [],
    this.hasEarlier = false,
    this.wait = AnswerWait.none,
    this.limit,
    this.returned,
  });

  /// 서버에 있는 대화. 아직 답을 받은 적이 없으면 null이다.
  final ConversationSummary? conversation;
  final List<ConsultationMessage> messages;

  /// 더 앞의 메시지가 있다.
  final bool hasEarlier;

  final AnswerWait wait;

  /// 마지막 질문이 한도에 걸렸다.
  final QuestionLimitReached? limit;

  /// 붙인 사진 결과가 없어져 보내지 않고 돌려준 질문. [messages]에는 없다.
  final ConsultationMessage? returned;

  bool get waiting => wait != AnswerWait.none;

  /// 출시된 앱에서 나눈 대화는 읽기만 한다.
  bool get canContinue => conversation?.canContinue ?? true;

  ConversationState _with({
    List<ConsultationMessage>? messages,
    bool? hasEarlier,
    AnswerWait? wait,
  }) =>
      ConversationState(
        conversation: conversation,
        messages: messages ?? this.messages,
        hasEarlier: hasEarlier ?? this.hasEarlier,
        wait: wait ?? this.wait,
        limit: limit,
      );

  /// 새로 받은 최근 쪽을 잇는다. 더 불러온 앞의 메시지는 남긴다.
  ConversationState _updated(Conversation newest, {required AnswerWait wait}) {
    final joint = messages.indexWhere(
      (message) => message.id == newest.messages.firstOrNull?.id,
    );
    return ConversationState(
      conversation: newest.summary,
      messages: [...messages.take(max(joint, 0)), ...newest.messages],
      hasEarlier: joint > 0 ? hasEarlier : newest.hasEarlier,
      wait: wait,
    );
  }
}

/// 이만큼 기다리면 늦는다고 알린다.
const answerLateAfter = Duration(seconds: 10);

/// 요청이 끊긴 뒤 답이 왔는지 확인하는 간격.
const answerCheckEvery = Duration(seconds: 4);

/// 앵박사 대화 하나.
class ConversationViewModel extends AutoDisposeFamilyAsyncNotifier<
    ConversationState, ConversationTarget> {
  late String _conversationId;

  /// 다시 보내거나 화면을 닫으면 늘어난다. 앞에서 기다리던 일의 결과는 버린다.
  int _turn = 0;
  String? _seenAnswerId;
  bool _closed = false;

  ConsultationRepository get _repository =>
      ref.read(consultationRepositoryProvider);

  @override
  Future<ConversationState> build(ConversationTarget target) async {
    _closed = false;
    ref.onDispose(() {
      _turn++;
      _closed = true;
    });
    _conversationId = target.id ?? const Uuid().v4();
    if (target.startNew) return const ConversationState();

    final id = target.id ??
        (await _repository.fetchPage())
            .where((c) => c.canContinue && c.isAbout(target.birdIds))
            .firstOrNull
            ?.id;
    if (id == null) return const ConversationState();
    final conversation = await _repository.fetch(id);
    _conversationId = id;
    return _loaded(const ConversationState(), conversation);
  }

  ConversationState _loaded(ConversationState before, Conversation newest) {
    final last = newest.messages.lastOrNull;
    final answering = last?.question == QuestionState.answering;
    if (answering) unawaited(_follow(++_turn, last!));
    return before._updated(
      newest,
      wait: answering ? AnswerWait.late : AnswerWait.none,
    );
  }

  /// 앞의 메시지를 더 불러온다. 불러오지 못하면 false.
  Future<bool> loadEarlier() async {
    final before = state.valueOrNull;
    if (before == null || !before.hasEarlier) return true;
    try {
      final earlier = await _repository.fetch(
        _conversationId,
        before: before.messages.first.id,
      );
      if (_closed) return true;
      final now = state.requireValue; // 그사이 답이 왔을 수 있다.
      state = AsyncData(
        now._with(
          messages: [...earlier.messages, ...now.messages],
          hasEarlier: earlier.hasEarlier,
        ),
      );
      return true;
    } catch (e) {
      if (kDebugMode) debugPrint('[Conversation] ${e.runtimeType}');
      return false;
    }
  }

  /// 묻는다. 앞 질문의 답을 기다리는 중이면 묻지 않고 false.
  bool ask(String text, {AttachedPhoto? photo, DateTime? aboutDate}) {
    final question = text.trim();
    final before = state.valueOrNull;
    if (question.isEmpty ||
        before == null ||
        before.waiting ||
        !before.canContinue) {
      return false;
    }
    unawaited(
      _send(
        ConsultationMessage(
          id: const Uuid().v4(),
          text: question,
          question: QuestionState.answering,
          photo: photo,
          aboutDate: aboutDate,
        ),
      ),
    );
    return true;
  }

  /// 답을 받지 못했거나 늦는 마지막 질문을 다시 보낸다. 같은 id라 서버에는 질문이 하나로 남고
  /// 횟수도 한 번이다. 이미 답했으면 그 답이 온다.
  void resend() {
    final question = state.valueOrNull?.messages.lastOrNull;
    if (question == null || !question.isQuestion) return;
    unawaited(_send(question.withState(QuestionState.answering)));
  }

  Future<void> _send(ConsultationMessage question) async {
    final turn = ++_turn;
    void show(
      List<ConsultationMessage> added, {
      ConversationSummary? conversation,
      AnswerWait wait = AnswerWait.none,
      QuestionLimitReached? limit,
      ConsultationMessage? returned,
    }) {
      if (turn != _turn) return; // 화면을 닫았어도 답은 서버에 저장된다.
      // 기다리는 동안 앞의 메시지를 더 불러왔을 수 있다.
      final now = state.requireValue;
      state = AsyncData(
        ConversationState(
          conversation: conversation ?? now.conversation,
          messages: [
            ...now.messages.where((message) => message.id != question.id),
            ...added,
          ],
          hasEarlier: now.hasEarlier,
          wait: wait,
          limit: limit,
          returned: returned,
        ),
      );
    }

    show([question], wait: AnswerWait.started);
    final late = Timer(
      answerLateAfter,
      () => show([question], wait: AnswerWait.late),
    );
    ref.onDispose(late.cancel);
    try {
      final result = await _repository.ask(
        questionId: question.id,
        conversationId: _conversationId,
        // 그사이 다른 기기에서 대화를 지웠으면 이 새들로 다시 만든다.
        birdIds: state.requireValue.conversation?.birdIds ?? arg.birdIds,
        text: question.text,
        photoCheckId: question.photo?.checkId,
        aboutDate: question.aboutDate,
      );
      late.cancel();
      switch (result) {
        case QuestionAnswered():
          show(
            [result.question, result.answer],
            conversation: result.conversation,
          );
        case QuestionLimitReached():
          show(
            [question.withState(QuestionState.unanswered)],
            limit: result,
          );
        case QuestionPhotoUnavailable():
          show(const [], returned: question);
      }
      _refreshQuota(turn);
    } on QuestionNotAnswered {
      late.cancel();
      show([question.withState(QuestionState.unanswered)]);
    } catch (e) {
      late.cancel();
      if (kDebugMode) debugPrint('[Conversation] ask failed: ${e.runtimeType}');
      show([question], wait: AnswerWait.late);
      await _follow(turn, question);
    }
  }

  /// 요청은 끊겼지만 서버가 답하고 있을 수 있는 [question]의 답을 기다린다.
  Future<void> _follow(int turn, ConsultationMessage question) async {
    while (true) {
      await Future<void>.delayed(answerCheckEvery);
      if (turn != _turn) return;
      ConversationState Function(ConversationState now) change;
      try {
        final newest = await _repository.fetch(_conversationId);
        final asked = newest.messages
            .where((message) => message.id == question.id)
            .firstOrNull;
        change = asked == null
            ? _notSent
            : (now) => now._updated(
                  newest,
                  wait: asked.question == QuestionState.answering
                      ? AnswerWait.late
                      : AnswerWait.none,
                );
      } on ConversationNotFound {
        change = _notSent;
      } catch (_) {
        // 로그인이 풀렸으면 이어서 확인할 수 없다. 연결을 탓하며 기다리지 않는다.
        change = ref.read(sessionViewModelProvider)
            ? _notSent
            : (now) => now._with(wait: AnswerWait.offline);
      }
      if (turn != _turn) return;
      final after = change(state.requireValue);
      state = AsyncData(after);
      if (!after.waiting) return _refreshQuota(turn);
    }
  }

  /// 마지막 질문이 서버에 닿지 않았다.
  static ConversationState _notSent(ConversationState now) => now._with(
        messages: [
          ...now.messages.take(now.messages.length - 1),
          now.messages.last.withState(QuestionState.unanswered),
        ],
        wait: AnswerWait.none,
      );

  void _refreshQuota(int turn) {
    if (turn != _turn) return;
    unawaited(ref.read(aiQuotaViewModelProvider.notifier).refresh());
  }

  /// 앱으로 돌아왔다. 다른 휴대폰에서 이어 간 대화일 수 있어 다시 받는다. 실패하면 그대로 둔다.
  Future<void> reload() async {
    final before = state.valueOrNull;
    if (before == null ||
        before.waiting ||
        !before.canContinue ||
        before.messages.lastOrNull?.isQuestion != false) {
      return;
    }
    final turn = _turn;
    try {
      final newest = await _repository.fetch(_conversationId);
      if (turn != _turn ||
          newest.messages.lastOrNull?.id == before.messages.last.id) {
        return;
      }
      state = AsyncData(_loaded(state.requireValue, newest));
    } catch (e) {
      if (kDebugMode) debugPrint('[Conversation] reload failed: $e');
    }
  }

  /// 마지막 답이 켜져 있는 화면에 보인다고 서버에 알린다. 알리지 못하면 도착 알림이 한 번 더 갈
  /// 뿐이고, 다음에 보일 때 다시 알린다.
  Future<void> markSeen() async {
    final now = state.valueOrNull;
    if (now == null || !now.canContinue) return; // 옛 답은 알리지 않는다.
    final answer =
        now.messages.where((message) => !message.isQuestion).lastOrNull;
    if (answer == null || answer.id == _seenAnswerId) return;
    _seenAnswerId = answer.id;
    try {
      await _repository.markSeen(answer.id);
    } catch (e) {
      _seenAnswerId = null;
      if (kDebugMode) debugPrint('[Conversation] seen failed: ${e.runtimeType}');
    }
  }

  /// 대화를 지운다. 답을 기다리는 중이어도 지우고, 그 질문은 횟수에 세지 않는다. 지우지 못하면
  /// false이고 계속 기다린다.
  Future<bool> delete() async {
    final conversation = state.valueOrNull?.conversation;
    if (conversation == null) return true;
    try {
      await _repository.delete(conversation.id);
      _turn++; // 기다리던 답은 이제 오지 않는다.
      return true;
    } catch (e) {
      if (kDebugMode) debugPrint('[Conversation] delete failed: $e');
      return false;
    }
  }
}

final conversationViewModelProvider = AsyncNotifierProvider.autoDispose
    .family<ConversationViewModel, ConversationState, ConversationTarget>(
  ConversationViewModel.new,
);
