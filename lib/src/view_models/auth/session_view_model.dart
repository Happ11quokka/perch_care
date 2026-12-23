import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../providers/repository_providers.dart';
import '../account/account_view_model.dart';
import '../angbaksa/ai_quota_view_model.dart';
import '../base/user_scoped.dart';
import '../first_use/first_use_view_model.dart';
import '../first_use/reminder_prompt_view_model.dart';
import '../friend/friends_view_model.dart';
import '../health_state/health_state_view_model.dart';
import '../notification/notification_view_model.dart';
import '../pet/active_pet_view_model.dart';
import '../pet/pet_list_view_model.dart';
import '../records/records_home_view_model.dart';
import '../streak/streak_view_model.dart';

/// 로그인한 사용자가 바뀌거나 로그인이 풀리는 일을 한 곳에서 다룬다.
///
/// 상태는 로그아웃하지 않았는데 로그인이 풀렸는지다. 풀리면 `SessionWatcher`가 로그인
/// 화면을 덮고, 로그인 화면이 다시 로그인해 달라고 알린다. 그때까지 화면의 값과 기기에
/// 저장한 것은 그대로 두어, 같은 사람이 다시 로그인하면 이어지고 다른 사람이면 비운다.
class SessionViewModel extends Notifier<bool> {
  /// 로그인이 풀리기 전의 사용자. 누구였는지 모르면 null이다.
  String? _before;

  /// 풀리기 전과 같은 사람이 다시 로그인했다. 덮어 둔 화면으로 돌아가도 된다.
  bool get resumed => _resumed;
  bool _resumed = false;

  @override
  bool build() {
    final repo = ref.read(sessionRepositoryProvider);
    final expired = repo.expired;
    void changed() {
      state = expired.value;
      if (!state) return;
      _before = repo.owner;
      unawaited(repo.stopNotifications());
    }

    expired.addListener(changed);
    ref.onDispose(() => expired.removeListener(changed));
    if (expired.value) _before = repo.owner;
    return expired.value;
  }

  /// 로그인했다. 다른 사람이면 앞 사람의 값을 비우고, 이 사용자의 것을 읽는다.
  ///
  /// 새는 바로 읽기 시작한다. 로그인 화면은 새를 보고 있지 않아 [Ref.invalidate]만 하면
  /// 첫 화면이 열릴 때까지 비어 있다. 나머지는 새가 바뀌거나 화면이 열리면 읽는다.
  void signedIn() {
    final before = _before;
    _before = null;
    _resumed =
        before != null && before == ref.read(sessionRepositoryProvider).owner;
    if (!_resumed) ref.read(personProvider.notifier).state++;
    _forget();
    ref.read(activePetViewModelProvider);
    ref.read(petListViewModelProvider);
  }

  /// 로그아웃하거나 탈퇴했다. 토큰이 없으므로 다시 읽지 않는다.
  void signedOut() {
    _before = null;
    _resumed = false;
    _forget();
    ref.invalidate(firstUseViewModelProvider);
  }

  void _forget() {
    _forgetOne(activePetViewModelProvider);
    _forgetOne(petListViewModelProvider);
    _forgetOne(accountViewModelProvider);
    _forgetOne(notificationViewModelProvider);
    _forgetOne(friendsViewModelProvider);
    _forgetOne(friendCodeViewModelProvider);
    _forgetOne(streakViewModelProvider);
    _forgetOne(recordsHomeViewModelProvider);
    _forgetOne(healthStateViewModelProvider);
    ref.invalidate(aiQuotaViewModelProvider);
    ref.invalidate(reminderPromptViewModelProvider);
    ref.invalidate(recordsRequestProvider);
  }

  void _forgetOne<N extends UserScoped<T>, T>(
    AsyncNotifierProvider<N, T> provider,
  ) {
    // 아직 아무도 읽지 않은 것을 여기서 만들면 로그인 없이 서버에 묻는다.
    if (!ref.exists(provider)) return;
    // 같은 사람이면 보던 값을 둔 채 다시 읽는다. 비우면 적던 화면이 사라진다.
    _resumed
        ? ref.invalidate(provider)
        : ref.read(provider.notifier).forget();
  }
}

/// 풀리기 전과 다른 사람이 로그인할 때마다 바뀐다. 화면에 적던 것을 비울 때다.
final personProvider = StateProvider<int>((ref) => 0);

final sessionViewModelProvider =
    NotifierProvider<SessionViewModel, bool>(SessionViewModel.new);
