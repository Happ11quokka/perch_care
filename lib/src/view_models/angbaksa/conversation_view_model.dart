import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:uuid/uuid.dart';

import '../../models/consultation.dart';
import '../../providers/repository_providers.dart';
import '../../repositories/consultation_repository.dart';
import 'ai_quota_view_model.dart';

/// 여는 대화. [startNew]면 새 대화, 아니면 그 새들과 마지막으로 나눈 대화다.
@immutable
class ConversationTarget {
  const ConversationTarget({required this.birdIds, this.startNew = false});

  final List<String> birdIds;
  final bool startNew;

  // 자리: 지난 대화 목록에서 고른 대화의 ID(#24).

  @override
  bool operator ==(Object other) =>
      other is ConversationTarget &&
      other.startNew == startNew &&
      listEquals(other.birdIds, birdIds);

  @override
  int get hashCode => Object.hash(startNew, Object.hashAll(birdIds));
}

class ConversationState {
  const ConversationState({
    this.conversation,
    this.messages = const [],
    this.waiting = false,
    this.limit,
    this.returned,
  });

  /// 서버에 있는 대화. 아직 답을 받은 적이 없으면 null이다.
  final ConversationSummary? conversation;
  final List<ConsultationMessage> messages;

  /// 마지막 질문의 답을 기다리는 중.
  final bool waiting;

  /// 마지막 질문이 한도에 걸렸다.
  final QuestionLimitReached? limit;

  /// 붙인 사진 결과가 없어져 보내지 않고 돌려준 질문. [messages]에는 없다.
  final ConsultationMessage? returned;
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
    final latest = (await repository.fetchAll())
        .where((conversation) => conversation.isAbout(target.birdIds))
        .firstOrNull;
    if (latest == null) return const ConversationState();
    final conversation = await repository.fetch(latest.id);
    _conversationId = latest.id;
    return ConversationState(
      conversation: conversation.summary,
      messages: conversation.messages,
    );
  }

  /// 묻는다. 앞 질문의 답을 기다리는 중이면 묻지 않고 false.
  bool ask(String text, {AttachedPhoto? photo, DateTime? aboutDate}) {
    final question = text.trim();
    final before = state.valueOrNull;
    if (question.isEmpty || before == null || before.waiting) return false;
    unawaited(
      _send(
        before,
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

  Future<void> _send(
    ConversationState before,
    ConsultationMessage question,
  ) async {
    void show(
      List<ConsultationMessage> added, {
      ConversationSummary? conversation,
      bool waiting = false,
      QuestionLimitReached? limit,
      ConsultationMessage? returned,
    }) {
      if (_closed) return; // 화면을 닫았다. 답은 서버에 저장된다.
      state = AsyncData(
        ConversationState(
          conversation: conversation ?? before.conversation,
          messages: [...before.messages, ...added],
          waiting: waiting,
          limit: limit,
          returned: returned,
        ),
      );
    }

    show([question], waiting: true);
    try {
      final result = await ref.read(consultationRepositoryProvider).ask(
            questionId: question.id,
            conversationId: _conversationId,
            birdIds: arg.birdIds,
            text: question.text,
            photoCheckId: question.photo?.checkId,
            aboutDate: question.aboutDate,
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
        case QuestionPhotoUnavailable():
          show(const [], returned: question);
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
