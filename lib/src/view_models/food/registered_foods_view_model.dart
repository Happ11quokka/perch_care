import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../models/registered_food.dart';
import '../../providers/repository_providers.dart';
import '../../repositories/registered_food_repository.dart';

/// 등록한 사료 목록. 기기에 있는 것을 바로 보여 주고 서버 목록은 뒤에서 받는다.
///
/// 보는 화면이 없으면 버려지므로 다른 계정으로 로그인해도 앞 계정의 것이 남지 않는다.
class RegisteredFoodsViewModel
    extends AutoDisposeAsyncNotifier<List<RegisteredFood>> {
  RegisteredFoodRepository get _repo =>
      ref.read(registeredFoodRepositoryProvider);

  bool _disposed = false;

  @override
  Future<List<RegisteredFood>> build() async {
    ref.onDispose(() => _disposed = true);
    _disposed = false;
    final local = await _repo.fetchLocal();
    if (local.isEmpty) {
      // 기기에 없으면 처음인지 알 수 없으니 서버 답을 기다린다.
      try {
        return await _repo.fetchAll();
      } catch (e) {
        if (kDebugMode) debugPrint('[RegisteredFoods] fetch failed: $e');
        return _repo.fetchLocal();
      }
    }
    // build가 끝난 뒤에 시작해야 결과가 덮이지 않는다.
    unawaited(Future(_refresh));
    return local;
  }

  Future<void> _refresh() async {
    if (_disposed) return;
    try {
      final foods = await _repo.fetchAll();
      if (!_disposed) state = AsyncData(foods);
    } catch (e) {
      if (kDebugMode) debugPrint('[RegisteredFoods] refresh failed: $e');
    }
  }

  Future<RegisteredFood> register(FoodDraft draft) async {
    final food = await _repo.register(draft);
    await _showLocal();
    return food;
  }

  Future<void> delete(String id) async {
    await _repo.delete(id);
    await _showLocal();
  }

  Future<void> _showLocal() async {
    final foods = await _repo.fetchLocal();
    if (!_disposed) state = AsyncData(foods);
  }
}

final registeredFoodsViewModelProvider = AsyncNotifierProvider.autoDispose<
    RegisteredFoodsViewModel,
    List<RegisteredFood>>(RegisteredFoodsViewModel.new);
