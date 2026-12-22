import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../models/account.dart';
import '../../providers/repository_providers.dart';
import '../../providers/service_providers.dart';
import '../../repositories/auth_repository.dart';
import '../../services/api/api_client.dart';
import '../../services/storage/local_image_storage_service.dart';
import '../base/user_scoped.dart';

/// 연결하려는 소셜 계정이 이미 다른 사용자에게 연결되어 있다.
class LinkedToAnotherUser implements Exception {}

/// 마지막 로그인 방법이라 끊을 수 없다.
class LastLoginMethod implements Exception {}

/// 로그인한 사용자의 이름과 로그인 방법. 로그인하지 않았으면 null이다.
///
/// 휴대폰에 남은 값을 바로 보여 주고 서버의 값으로 맞춘다. 둘 다 없으면 오류다.
class AccountViewModel extends AsyncNotifier<Account?>
    with UserScoped<Account?> {
  AuthRepository get _repo => ref.read(authRepositoryProvider);
  int _requestId = 0;

  @override
  Future<Account?> build() async {
    ref.onDispose(() => _requestId++);
    final local = await _repo.localAccount();
    if (local == null) return _repo.fetchAccount();
    // build가 끝난 뒤에 시작해야 결과가 덮이지 않는다.
    unawaited(Future(refresh));
    return local;
  }

  /// 서버의 값으로 맞춘다. 못 받으면 보던 값을 그대로 둔다.
  Future<void> refresh() async {
    try {
      await _reload();
    } catch (e) {
      if (kDebugMode) debugPrint('[Account] fetch failed: $e');
    }
  }

  Future<void> _reload() async {
    final request = ++_requestId;
    final account = await _repo.fetchAccount();
    if (request == _requestId) state = AsyncData(account);
  }

  Future<void> saveNickname(String nickname) async {
    final name = nickname.trim();
    await _repo.updateNickname(name);
    _change((account) => account.copyWith(nickname: name));
  }

  /// 소셜 계정을 연결한다. 사용자가 로그인 창을 닫으면 false.
  /// 다른 사용자의 것이면 [LinkedToAnotherUser]를 던진다.
  Future<bool> link(SocialProvider provider) async {
    try {
      final linked = await _repo.link(provider);
      if (linked == null) return false;
      _change((a) => a.copyWith(linked: [...a.linked, linked]));
      return true;
    } on ApiException catch (e) {
      if (e.statusCode != 409) rethrow;
      // 앞서 연결됐는데 답만 못 받았을 수 있다.
      await refresh();
      final linked = state.valueOrNull?.linked ?? const [];
      if (linked.any((a) => a.provider == provider)) return true;
      throw LinkedToAnotherUser();
    }
  }

  /// 연결을 끊는다. 마지막 로그인 방법이면 [LastLoginMethod]를 던진다.
  Future<void> unlink(LinkedAccount account) async {
    if (state.valueOrNull?.canUnlink == false) throw LastLoginMethod();
    try {
      await _repo.unlink(account);
    } on ApiException catch (e) {
      if (e.statusCode == 409) {
        await refresh();
        throw LastLoginMethod();
      }
      if (e.statusCode != 404) rethrow; // 404면 이미 끊겼다
    }
    _change((a) => a.copyWith(
          linked: [
            for (final other in a.linked)
              if (other.id != account.id) other,
          ],
        ));
  }

  /// 바뀐 것을 바로 보여 준다. 그 전에 시작한 조회의 옛 답은 버리고 다시 받는다.
  void _change(Account Function(Account) change) {
    final account = state.valueOrNull;
    if (account != null) state = AsyncData(change(account));
    unawaited(refresh());
  }
}

final accountViewModelProvider =
    AsyncNotifierProvider<AccountViewModel, Account?>(AccountViewModel.new);

/// 보호자 사진. 서버에 올릴 곳이 없어 이 휴대폰에만 있다. 인자는 사용자 ID다.
class ProfilePhotoViewModel
    extends AutoDisposeFamilyAsyncNotifier<Uint8List?, String> {
  LocalImageStorageService get _images =>
      ref.read(localImageStorageServiceProvider);

  @override
  Future<Uint8List?> build(String arg) => _images.getImage(
        ownerType: ImageOwnerType.userProfile,
        ownerId: arg,
      );

  Future<void> save(Uint8List bytes) async {
    await _images.saveImage(
      ownerType: ImageOwnerType.userProfile,
      ownerId: arg,
      imageBytes: bytes,
    );
    state = AsyncData(bytes);
  }
}

final profilePhotoViewModelProvider = AsyncNotifierProvider.autoDispose
    .family<ProfilePhotoViewModel, Uint8List?, String>(
      ProfilePhotoViewModel.new,
    );
