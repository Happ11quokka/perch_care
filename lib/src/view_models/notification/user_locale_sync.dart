import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../providers/locale_provider.dart';
import '../../providers/repository_providers.dart';

/// 사용자의 시간대와 언어를 서버에 알린다.
///
/// 앱 시작, 로그인, 언어 변경, 앱 복귀 때 확인하고 마지막으로 보낸 값과 다를 때만 보낸다.
/// 실패하면 다음 확인 때 다시 보낸다.
class UserLocaleSync extends Notifier<void> {
  (String user, String timezone, String language)? _saved;

  @override
  void build() {
    final userId = ref.read(notificationSettingsRepositoryProvider).currentUserId
      ..addListener(_sync);
    final lifecycle = AppLifecycleListener(onResume: _sync);
    ref.listen(localeNotifierProvider, (_, __) => _sync());
    ref.onDispose(() {
      userId.removeListener(_sync);
      lifecycle.dispose();
    });
    _sync();
  }

  Future<void> _sync() async {
    final repo = ref.read(notificationSettingsRepositoryProvider);
    final user = repo.currentUserId.value;
    if (user == null) return;
    try {
      final timezone = await repo.deviceTimezone();
      final current =
          (user, timezone, LocaleProvider.instance.displayedLanguageCode);
      // 기다리는 동안 사용자가 바뀌었으면 새 사용자의 확인이 따로 돈다.
      if (current == _saved || repo.currentUserId.value != user) return;
      await repo.saveLocale(timezone: current.$2, language: current.$3);
      _saved = current;
    } catch (e) {
      debugPrint('[UserLocaleSync] failed: $e');
    }
  }
}

final userLocaleSyncProvider =
    NotifierProvider<UserLocaleSync, void>(UserLocaleSync.new);
