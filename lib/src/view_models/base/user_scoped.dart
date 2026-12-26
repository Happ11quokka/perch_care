import 'package:flutter_riverpod/flutter_riverpod.dart';

/// 로그인한 사용자의 값을 들고 있는 ViewModel. 새로 만들면 `SessionViewModel`에도 더한다.
///
/// `ref.invalidate`는 다시 읽는 동안 앞 값을 남긴다. 사용자가 바뀔 때는 앞 사람의 값이
/// 다음 사람에게 보이면 안 되므로 비운 뒤에 다시 읽는다.
mixin UserScoped<T> on AsyncNotifier<T> {
  void forget() {
    state = AsyncLoading<T>();
    ref.invalidateSelf();
  }
}
