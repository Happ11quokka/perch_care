import 'dart:async';
import 'dart:math';

import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../models/consultation.dart';
import '../../providers/repository_providers.dart';
import '../../repositories/consultation_repository.dart';
import '../pet/pet_list_view_model.dart';

/// 지금까지 불러온 지난 대화, 최근 순.
class PastConversations {
  const PastConversations({required this.conversations, required this.hasMore});

  final List<ConversationSummary> conversations;

  /// 더 오래된 대화가 있다.
  final bool hasMore;
}

/// 지난 대화 목록. 불러오지 못하면 빈 목록이 아니라 오류다.
class PastConversationsViewModel
    extends AutoDisposeAsyncNotifier<PastConversations> {
  static const pageSize = 30;

  late Future<bool> _last;
  bool _closed = false;

  @override
  Future<PastConversations> build() async {
    _last = Future.value(true);
    _closed = false;
    ref.onDispose(() => _closed = true);
    try {
      final birds = await ref.read(petListViewModelProvider.future);
      await ref
          .read(consultationRepositoryProvider)
          .bringFromPhone([for (final bird in birds) bird.id]);
    } catch (e) {
      // 옮기지 못해도 서버의 대화는 보여 준다. 다음에 다시 옮긴다.
      if (kDebugMode) debugPrint('[PastConversations] ${e.runtimeType}');
    }
    return _page();
  }

  /// 불러온 만큼 다시 읽는다. 읽지 못하면 보던 목록을 두고 false.
  Future<bool> refresh() => _oneAtATime((shown) {
        final loaded = max(pageSize, shown.conversations.length);
        return _page(limit: min(loaded, maxConversationPage));
      });

  /// 다음 쪽을 잇는다. 읽지 못하면 false.
  Future<bool> loadMore() => _oneAtATime((shown) async {
        final page = await _page(after: shown.conversations.last);
        final known = {for (final c in shown.conversations) c.id};
        return PastConversations(
          conversations: [
            ...shown.conversations,
            ...page.conversations.where((c) => !known.contains(c.id)),
          ],
          hasMore: page.hasMore,
        );
      });

  Future<PastConversations> _page({
    ConversationSummary? after,
    int limit = pageSize,
  }) async {
    final conversations = await ref
        .read(consultationRepositoryProvider)
        .fetchPage(after: after, limit: limit);
    return PastConversations(
      conversations: conversations,
      hasMore: conversations.length == limit,
    );
  }

  /// 앞의 것이 끝난 뒤에 읽는다. 함께 읽으면 늦게 온 쪽이 앞의 결과를 덮는다.
  Future<bool> _oneAtATime(
    Future<PastConversations> Function(PastConversations shown) load,
  ) {
    final previous = _last;
    Future<bool> run() async {
      await previous;
      final shown = _closed ? null : state.valueOrNull;
      if (shown == null) return false;
      try {
        final loaded = await load(shown);
        if (!_closed) state = AsyncData(loaded);
        return true;
      } catch (e) {
        if (kDebugMode) debugPrint('[PastConversations] ${e.runtimeType}');
        return false;
      }
    }

    return _last = run();
  }
}

final pastConversationsViewModelProvider = AsyncNotifierProvider.autoDispose<
    PastConversationsViewModel, PastConversations>(
  PastConversationsViewModel.new,
);
