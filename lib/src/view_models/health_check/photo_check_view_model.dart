import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../models/photo_check.dart';
import '../../providers/repository_providers.dart';
import '../../services/api/api_client.dart';
import '../../services/storage/health_check_storage_service.dart';
import 'bird_photo_checks_view_model.dart';
import 'health_check_history_view_model.dart';

/// 서버의 `max_upload_size`.
const int maxPhotoBytes = 10 * 1024 * 1024;

enum PhotoCheckError {
  tooLarge,
  unreadable,
  tooManyRequests,
  failed;

  factory PhotoCheckError.of(Object error) =>
      switch (error is ApiException ? error.statusCode : null) {
        413 => tooLarge,
        400 => unreadable,
        429 => tooManyRequests,
        _ => failed,
      };

  /// 같은 사진을 다시 보내 볼 만한지. 사진이 문제면 다시 보내도 같다.
  bool get canResend => this == failed || this == tooManyRequests;
}

sealed class PhotoCheckState {
  const PhotoCheckState();
}

/// 사진을 기다린다.
class PhotoCheckReady extends PhotoCheckState {
  const PhotoCheckReady({this.accessDenied = false, this.pickFailed = false});

  /// 카메라나 앨범 권한을 거부했다. 설정과 앨범으로 안내한다.
  final bool accessDenied;
  final bool pickFailed;
}

class PhotoCheckRunning extends PhotoCheckState {
  const PhotoCheckRunning(this.photo, {this.previous});

  final Uint8List photo;

  /// 부위를 바꾸는 중이면 앞의 결과.
  final HealthCheckRecord? previous;
}

class PhotoCheckDone extends PhotoCheckState {
  const PhotoCheckDone(this.photo, this.record);

  final Uint8List photo;
  final HealthCheckRecord record;
}

class PhotoCheckRetake extends PhotoCheckState {
  const PhotoCheckRetake(this.photo, this.reason);

  final Uint8List photo;
  final PhotoRetakeReason reason;
}

class PhotoCheckLimit extends PhotoCheckState {
  const PhotoCheckLimit(this.limit);

  final PhotoLimitReached limit;
}

class PhotoCheckFailed extends PhotoCheckState {
  const PhotoCheckFailed(this.photo, this.error, {this.target});

  final Uint8List photo;
  final PhotoCheckError error;

  /// 직접 고른 부위. 다시 시도할 때 그대로 쓴다.
  final PhotoTarget? target;
}

/// 부위를 바꾸지 못한 까닭. 앞의 결과는 그대로 남는다.
enum PhotoTargetChangeFailure { notVisible, failed }

/// 사진 확인 한 번의 흐름: 사진 받기 → 확인 → 결과(부위 바꾸기) 또는 다시 찍기.
///
/// 사진은 메모리에만 둔다. 부위를 바꾸거나 다시 시도할 때 같은 바이트를 보내야
/// 서버가 같은 사진으로 알아본다.
class PhotoCheckViewModel
    extends AutoDisposeFamilyNotifier<PhotoCheckState, String> {
  /// 닫거나 다시 찍은 뒤에 늦게 온 응답을 버린다.
  int _latest = 0;
  bool _picking = false;

  @override
  PhotoCheckState build(String arg) {
    ref.onDispose(() => _latest++);
    return const PhotoCheckReady();
  }

  Future<void> pick({required bool fromCamera, required String language}) async {
    if (_picking) return;
    _picking = true;
    final request = ++_latest;
    try {
      final photo = await ref
          .read(healthCheckRepositoryProvider)
          .pickPhoto(fromCamera: fromCamera);
      if (request != _latest || photo == null) return;
      await _check(photo, language: language);
    } on PhotoAccessDeniedException {
      if (request == _latest) state = const PhotoCheckReady(accessDenied: true);
    } catch (e) {
      debugPrint('[PhotoCheck] pick failed: $e');
      if (request == _latest) state = const PhotoCheckReady(pickFailed: true);
    } finally {
      _picking = false;
    }
  }

  /// 새나 배설물을 찾지 못했을 때 보호자가 부위를 직접 고른다.
  Future<void> checkAs(PhotoTarget target, {required String language}) async {
    if (state case PhotoCheckRetake(:final photo)) {
      await _check(photo, language: language, target: target);
    }
  }

  Future<void> retry({required String language}) async {
    if (state case PhotoCheckFailed(:final photo, :final target)) {
      await _check(photo, language: language, target: target);
    }
  }

  void retake() {
    _latest++;
    state = const PhotoCheckReady();
  }

  /// 분류를 바꿔 같은 사진을 다시 본다. 실패하면 앞의 결과로 돌아가고 까닭을 준다.
  Future<PhotoTargetChangeFailure?> changeTarget(
    PhotoTarget target, {
    required String language,
  }) async {
    final before = state;
    if (before is! PhotoCheckDone || PhotoTarget.of(before.record) == target) {
      return null;
    }
    final request = ++_latest;
    state = PhotoCheckRunning(before.photo, previous: before.record);
    var failure = PhotoTargetChangeFailure.failed;
    try {
      final outcome = await _send(before.photo, language, target);
      if (request != _latest) return null;
      if (outcome is PhotoChecked) {
        _finish(before.photo, outcome.record);
        return null;
      }
      if (outcome is PhotoNeedsRetake) {
        failure = PhotoTargetChangeFailure.notVisible;
      }
    } catch (e) {
      debugPrint('[PhotoCheck] change failed: $e');
      if (request != _latest) return null;
    }
    state = before;
    return failure;
  }

  Future<void> _check(
    Uint8List photo, {
    required String language,
    PhotoTarget? target,
  }) async {
    final request = ++_latest;
    if (photo.length > maxPhotoBytes) {
      state = PhotoCheckFailed(photo, PhotoCheckError.tooLarge);
      return;
    }
    state = PhotoCheckRunning(photo);
    try {
      final outcome = await _send(photo, language, target);
      if (request != _latest) return;
      switch (outcome) {
        case PhotoChecked(:final record):
          _finish(photo, record);
        case PhotoNeedsRetake(:final reason):
          state = PhotoCheckRetake(photo, reason);
        case PhotoLimitReached():
          state = PhotoCheckLimit(outcome);
      }
    } catch (e) {
      debugPrint('[PhotoCheck] check failed: $e');
      if (request != _latest) return;
      state = PhotoCheckFailed(photo, PhotoCheckError.of(e), target: target);
    }
  }

  Future<PhotoCheckOutcome> _send(
    Uint8List photo,
    String language,
    PhotoTarget? target,
  ) =>
      ref.read(healthCheckRepositoryProvider).checkPhoto(
            petId: arg,
            imageBytes: photo,
            language: language,
            target: target,
          );

  void _finish(Uint8List photo, HealthCheckRecord record) {
    state = PhotoCheckDone(photo, record);
    ref.invalidate(healthCheckHistoryViewModelProvider);
    ref.invalidate(birdPhotoChecksViewModelProvider(arg));
  }
}

final photoCheckViewModelProvider = NotifierProvider.autoDispose
    .family<PhotoCheckViewModel, PhotoCheckState, String>(
  PhotoCheckViewModel.new,
);
