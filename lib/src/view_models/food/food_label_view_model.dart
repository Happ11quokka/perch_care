import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../models/food_label.dart';
import '../../models/photo_check.dart'
    show PhotoAccessDeniedException, PhotoCheckError;
import '../../models/registered_food.dart';
import '../../providers/repository_providers.dart';
import '../../repositories/food_label_repository.dart';
import '../health_check/photo_check_view_model.dart' show maxPhotoBytes;

/// 성분표를 찍어 등록하는 흐름의 한 단계.
sealed class FoodLabelStep {
  const FoodLabelStep();
}

/// 무엇을 찍는지 안내한다 (FD1).
class LabelIntro extends FoodLabelStep {
  const LabelIntro();
}

/// 사진을 기다린다 (FD2).
class LabelCapture extends FoodLabelStep {
  const LabelCapture({this.accessDenied = false, this.pickFailed = false});

  final bool accessDenied;
  final bool pickFailed;
}

/// 읽는 중 (FD3).
class LabelRunning extends FoodLabelStep {
  const LabelRunning(this.photo);

  final Uint8List photo;
}

/// 읽은 값을 확인하고 고친다 (FD4).
class LabelDone extends FoodLabelStep {
  const LabelDone(this.nutrients);

  final Map<Nutrient, NutrientAmount> nutrients;
}

/// 글자를 읽지 못했다 (FD5).
class LabelUnreadable extends FoodLabelStep {
  const LabelUnreadable(this.photo);

  final Uint8List photo;
}

/// 오늘은 더 읽을 수 없다 (FD6).
class LabelBlocked extends FoodLabelStep {
  const LabelBlocked(this.reason);

  final FoodLabelBlock reason;
}

/// 사진을 보내지 못했거나 서버가 실패했다.
class LabelFailed extends FoodLabelStep {
  const LabelFailed(this.photo, this.error);

  final Uint8List photo;
  final PhotoCheckError error;
}

class FoodLabelState {
  const FoodLabelState({this.step = const LabelIntro(), this.usage});

  final FoodLabelStep step;

  /// 오늘 남은 횟수. 아직 모르거나 받지 못했으면 null이고, 그때는 막지 않는다.
  final FoodLabelUsage? usage;
}

/// 사료 성분표 읽기 한 번의 흐름. 사진은 메모리에만 둔다.
class FoodLabelViewModel extends AutoDisposeNotifier<FoodLabelState> {
  FoodLabelRepository get _repo => ref.read(foodLabelRepositoryProvider);

  /// 닫거나 다시 찍은 뒤에 늦게 온 응답을 버린다.
  int _latest = 0;
  int _latestUsage = 0;
  bool _picking = false;

  @override
  FoodLabelState build() {
    ref.onDispose(() {
      _latest++;
      _latestUsage++;
    });
    unawaited(Future(_loadUsage));
    return const FoodLabelState();
  }

  /// 안내에서 시작하거나, 읽지 못했을 때 다시 찍는다.
  void capture() {
    _latest++;
    final blocked = state.usage?.blocked;
    _show(blocked == null ? const LabelCapture() : LabelBlocked(blocked));
  }

  /// 앞 단계로 간다. 더 갈 곳이 없으면 false이고, 화면이 닫힌다.
  bool back() {
    switch (state.step) {
      case LabelCapture():
        _latest++;
        _show(const LabelIntro());
      case LabelDone():
        capture();
      default:
        return false;
    }
    return true;
  }

  Future<void> pick({required bool fromCamera}) async {
    if (_picking) return;
    _picking = true;
    final request = ++_latest;
    try {
      final photo = await _repo.pickPhoto(fromCamera: fromCamera);
      if (request != _latest || photo == null) return;
      await _read(photo);
    } on PhotoAccessDeniedException {
      if (request == _latest) _show(const LabelCapture(accessDenied: true));
    } catch (e) {
      debugPrint('[FoodLabel] pick failed: ${e.runtimeType}');
      if (request == _latest) _show(const LabelCapture(pickFailed: true));
    } finally {
      _picking = false;
    }
  }

  Future<void> retry() async {
    if (state.step case LabelFailed(:final photo)) await _read(photo);
  }

  Future<void> _read(Uint8List photo) async {
    final request = ++_latest;
    if (photo.length > maxPhotoBytes) {
      _show(LabelFailed(photo, PhotoCheckError.tooLarge));
      return;
    }
    _show(LabelRunning(photo));
    try {
      final reading = await _repo.read(photo);
      if (request != _latest) return;
      _latestUsage++;
      state = FoodLabelState(
        usage: reading.usage,
        step: switch (reading) {
          FoodLabelRead(:final nutrients) => LabelDone(nutrients),
          FoodLabelUnreadable() => LabelUnreadable(photo),
          FoodLabelRefused(:final usage) =>
            LabelBlocked(usage.blocked ?? FoodLabelBlock.dailyLimit),
        },
      );
    } catch (e) {
      debugPrint('[FoodLabel] read failed: ${e.runtimeType}');
      if (request != _latest) return;
      _show(LabelFailed(photo, PhotoCheckError.of(e)));
      // 실패가 쌓여 막혔을 수 있다.
      unawaited(_loadUsage());
    }
  }

  Future<void> _loadUsage() async {
    final request = ++_latestUsage;
    try {
      final usage = await _repo.fetchUsage();
      if (request == _latestUsage) {
        state = FoodLabelState(step: state.step, usage: usage);
      }
    } catch (e) {
      debugPrint('[FoodLabel] usage failed: ${e.runtimeType}');
    }
  }

  void _show(FoodLabelStep step) =>
      state = FoodLabelState(step: step, usage: state.usage);
}

final foodLabelViewModelProvider =
    NotifierProvider.autoDispose<FoodLabelViewModel, FoodLabelState>(
  FoodLabelViewModel.new,
);
