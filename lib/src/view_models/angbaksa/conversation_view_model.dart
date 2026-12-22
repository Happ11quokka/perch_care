import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:uuid/uuid.dart';

import '../../models/consultation.dart';
import '../../providers/repository_providers.dart';
import '../../repositories/consultation_repository.dart';
import 'ai_quota_view_model.dart';

/// 여는 대화. [conversationId]가 있으면 그 대화, [startNew]면 새 대화, 아니면 그 새들과 마지막으로
/// 나눈 대화다.
@immutable
class ConversationTarget {
  const ConversationTarget({
    this.birdIds = const [],
    this.startNew = false,
    this.conversationId,
  });

  final List<String> birdIds;
  final bool startNew;
  final String? conversationId;

  @override
  bool operator ==(Object other) =>
      other is ConversationTarget &&
      other.startNew == startNew &&
      other.conversationId == conversationId &&
      listEquals(other.birdIds, birdIds);

  @override
  int get hashCode =>
      Object.hash(startNew, conversationId, Object.hashAll(birdIds));
}

class ConversationState {
  const ConversationState({
    this.conversation,
    this.messages = const [],
    this.hasEarlier = false,
    this.waiting = false,
    this.limit,
  });

  /// 서버에 있는 대화. 아직 답을 받은 적이 없으면 null이다.
  final ConversationSummary? conversation;
  final List<ConsultationMessage> messages;

  /// 더 앞의 메시지가 있다.
  final bool hasEarlier;

  /// 마지막 질문의 답을 기다리는 중.
  final bool waiting;

  /// 마지막 질문이 한도에 걸렸다.
  final QuestionLimitReached? limit;

  /// 출시된 앱에서 나눈 대화는 읽기만 한다.
  bool get canContinue => conversation?.canContinue ?? true;
}

/// 앵박사 대화 하나.
///
/// 자리: 답이 늦을 때의 안내와 다시 묻기(#28). 질문의 id를 그대로 [_send]에 다시 넣으면
/// 질문이 겹치지 않고 횟수도 한 번이다.
class ConversationViewModel extends AutoDisposeFamilyAsyncNotifier<
    ConversationState, ConversationTarget> {
  late String _conversationId;
  bool _closed = false;

  @override
  Future<ConversationState> build(ConversationTarget target) async {
    _conversationId = const Uuid().v4();
    _closed = false;
    ref.onDispose(() => _closed = true);
    if (target.startNew) return const ConversationState();

    final repository = ref.read(consultationRepositoryProvider);
    final id = target.conversationId ??
        (await repository.fetchPage())
            .where((c) => c.canContinue && c.isAbout(target.birdIds))
            .firstOrNull
            ?.id;
    if (id == null) return const ConversationState();
    final conversation = await repository.fetch(id);
    _conversationId = id;
    return ConversationState(
      conversation: conversation.summary,
      messages: conversation.messages,
      hasEarlier: conversation.hasEarlier,
    );
  }

  /// 앞의 메시지를 더 불러온다. 불러오지 못하면 false.
  Future<bool> loadEarlier() async {
    final before = state.valueOrNull;
    if (before == null || !before.hasEarlier) return true;
    try {
      final earlier = await ref
          .read(consultationRepositoryProvider)
          .fetch(_conversationId, before: before.messages.first.id);
      if (_closed) return true;
      final now = state.requireValue; // 그사이 답이 왔을 수 있다.
      state = AsyncData(
        ConversationState(
          conversation: now.conversation,
          messages: [...earlier.messages, ...now.messages],
          hasEarlier: earlier.hasEarlier,
          waiting: now.waiting,
          limit: now.limit,
        ),
      );
      return true;
    } catch (e) {
      if (kDebugMode) debugPrint('[Conversation] ${e.runtimeType}');
      return false;
    }
  }

  /// 묻는다. 앞 질문의 답을 기다리는 중이면 묻지 않고 false.
  bool ask(String text) {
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
        before,
        ConsultationMessage(
          id: const Uuid().v4(),
          text: question,
          question: QuestionState.answering,
        ),
      ),
    );
    return true;
  }

  Future<void> _send(
    ConversationState before,
    ConsultationMessage question,
  ) async {
    void show(
      List<ConsultationMessage> added, {
      ConversationSummary? conversation,
      bool waiting = false,
      QuestionLimitReached? limit,
    }) {
      if (_closed) return; // 화면을 닫았다. 답은 서버에 저장된다.
      // 기다리는 동안 앞의 메시지를 더 불러왔을 수 있다.
      final shown = state.requireValue;
      state = AsyncData(
        ConversationState(
          conversation: conversation ?? before.conversation,
          messages: [
            ...shown.messages.where((message) => message.id != question.id),
            ...added,
          ],
          hasEarlier: shown.hasEarlier,
          waiting: waiting,
          limit: limit,
        ),
      );
    }

    show([question], waiting: true);
    try {
      final result = await ref.read(consultationRepositoryProvider).ask(
            questionId: question.id,
            conversationId: _conversationId,
            // 그사이 다른 기기에서 대화를 지웠으면 이 새들로 다시 만든다.
            birdIds: before.conversation?.birdIds ?? arg.birdIds,
            text: question.text,
          );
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
      }
      if (!_closed) {
        unawaited(ref.read(aiQuotaViewModelProvider.notifier).refresh());
      }
    } on QuestionNotAnswered {
      show([question.withState(QuestionState.unanswered)]);
    } catch (e) {
      if (kDebugMode) debugPrint('[Conversation] ask failed: ${e.runtimeType}');
      show([question]);
    }
  }

  /// 대화를 지운다. 지우지 못하면 false.
  Future<bool> delete() async {
    final conversation = state.valueOrNull?.conversation;
    if (conversation == null) return true;
    try {
      await ref.read(consultationRepositoryProvider).delete(conversation.id);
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
