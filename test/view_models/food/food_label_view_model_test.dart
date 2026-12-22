import 'dart:async';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:image_picker/image_picker.dart';

import 'package:perch_care/src/models/food_label.dart';
import 'package:perch_care/src/models/photo_check.dart';
import 'package:perch_care/src/models/registered_food.dart';
import 'package:perch_care/src/providers/repository_providers.dart';
import 'package:perch_care/src/repositories/food_label_repository.dart';
import 'package:perch_care/src/services/api/api_client.dart';
import 'package:perch_care/src/services/photo/photo_picker.dart';
import 'package:perch_care/src/view_models/food/food_label_view_model.dart';
import 'package:perch_care/src/view_models/health_check/photo_check_view_model.dart'
    show PhotoCheckError, maxPhotoBytes;

FoodLabelUsage _usage(int remaining, [FoodLabelBlock? blocked]) =>
    FoodLabelUsage(dailyLimit: 3, remaining: remaining, blocked: blocked);

FoodLabelReading _read({int remaining = 2}) => FoodLabelReading.fromJson({
      'outcome': 'read',
      'nutrients': {
        'protein': {'value': 18, 'bound': 'min'},
        'energy': {'value': 3.5},
      },
      'usage': {
        'daily_limit': 3,
        'remaining': remaining,
        if (remaining == 0) 'blocked': 'daily_limit',
      },
    });

/// 사진과 서버의 답을 정해 두고, 보낸 사진을 모은다.
class _FakeRepository implements FoodLabelRepository {
  Object? photo = Uint8List.fromList([1, 2, 3]);

  /// null이면 남은 횟수를 받지 못한다.
  FoodLabelUsage? usage = _usage(3);
  final replies = <Object>[];
  final sent = <Uint8List>[];

  @override
  Future<Uint8List?> pickPhoto({required bool fromCamera}) async {
    if (photo is Exception) throw photo! as Exception;
    return photo as Uint8List?;
  }

  @override
  Future<FoodLabelUsage> fetchUsage() async =>
      usage ?? (throw Exception('offline'));

  @override
  Future<FoodLabelReading> read(Uint8List photo) async {
    sent.add(photo);
    final reply = replies.removeAt(0);
    if (reply is Exception) throw reply;
    if (reply is Completer<FoodLabelReading>) return reply.future;
    return reply as FoodLabelReading;
  }
}

class _FakeImagePicker extends Fake implements ImagePicker {
  _FakeImagePicker(this.path);

  final String path;

  @override
  Future<XFile?> pickImage({
    required ImageSource source,
    double? maxWidth,
    double? maxHeight,
    int? imageQuality,
    CameraDevice preferredCameraDevice = CameraDevice.rear,
    bool requestFullMetadata = true,
  }) async =>
      XFile(path);
}

void main() {
  late _FakeRepository repo;
  late ProviderContainer container;
  late FoodLabelViewModel vm;

  Future<void> start(FoodLabelRepository repository) async {
    container = ProviderContainer(overrides: [
      foodLabelRepositoryProvider.overrideWithValue(repository),
    ]);
    addTearDown(container.dispose);
    container.listen(foodLabelViewModelProvider, (_, __) {});
    vm = container.read(foodLabelViewModelProvider.notifier);
    await pumpEventQueue();
  }

  setUp(() => repo = _FakeRepository());

  FoodLabelState state() => container.read(foodLabelViewModelProvider);
  Future<void> take() async {
    vm.capture();
    await vm.pick(fromCamera: true);
    await pumpEventQueue();
  }

  test('안내에서 남은 횟수를 보여 주고, 찍으면 읽은 값만 채운다', () async {
    await start(repo);
    expect(state().step, isA<LabelIntro>());
    expect(state().usage!.remaining, 3);

    repo.replies.add(_read());
    await take();
    final nutrients = (state().step as LabelDone).nutrients;
    expect(nutrients.keys, [Nutrient.protein, Nutrient.energy]);
    expect(nutrients[Nutrient.protein]!.bound, NutrientBound.min);
    expect(nutrients[Nutrient.energy]!.bound, isNull);
    expect(state().usage!.remaining, 2);
  });

  test('남은 횟수를 몰라도 찍을 수 있다', () async {
    repo.usage = null;
    await start(repo);
    repo.replies.add(_read());
    await take();
    expect(state().step, isA<LabelDone>());
  });

  for (final block in FoodLabelBlock.values) {
    test('오늘 더 읽을 수 없으면 사진을 찍기 전에 알린다 (${block.name})', () async {
      repo.usage = _usage(0, block);
      await start(repo);
      vm.capture();
      expect((state().step as LabelBlocked).reason, block);
      expect(repo.sent, isEmpty);
    });
  }

  test('다른 기기에서 다 썼으면 서버의 답으로 알린다', () async {
    await start(repo);
    repo.replies.add(FoodLabelReading.fromJson({
      'outcome': 'limit_reached',
      'usage': {'daily_limit': 3, 'remaining': 0, 'blocked': 'daily_limit'},
    }));
    await take();
    expect((state().step as LabelBlocked).reason, FoodLabelBlock.dailyLimit);
  });

  test('글자를 읽지 못하면 다시 찍고, 실패가 너무 많으면 막는다', () async {
    await start(repo);
    repo.replies.addAll([
      FoodLabelUnreadable(_usage(3)),
      FoodLabelUnreadable(_usage(3, FoodLabelBlock.failures)),
    ]);
    await take();
    expect(state().step, isA<LabelUnreadable>());
    vm.capture();
    expect(state().step, isA<LabelCapture>());
    await vm.pick(fromCamera: true);
    vm.capture();
    expect((state().step as LabelBlocked).reason, FoodLabelBlock.failures);
  });

  test('답을 못 받으면 같은 사진을 다시 보낸다', () async {
    await start(repo);
    repo.replies.addAll([TimeoutException('slow'), _read()]);
    await take();
    expect((state().step as LabelFailed).error, PhotoCheckError.failed);
    await vm.retry();
    expect(repo.sent.last, same(repo.sent.first));
    expect(state().step, isA<LabelDone>());
  });

  test('서버 오류가 쌓여 막혔으면 다시 찍을 때 알린다', () async {
    await start(repo);
    repo.replies.add(ApiException(statusCode: 502, message: ''));
    repo.usage = _usage(3, FoodLabelBlock.failures);
    await take();
    expect(state().step, isA<LabelFailed>());
    vm.capture();
    expect(state().step, isA<LabelBlocked>());
  });

  test('권한이 없거나 사진을 못 가져오면 안내하고, 취소하면 그대로 기다린다', () async {
    await start(repo);
    repo.photo = const PhotoAccessDeniedException();
    await take();
    expect((state().step as LabelCapture).accessDenied, isTrue);
    repo.photo = const FormatException();
    await take();
    expect((state().step as LabelCapture).pickFailed, isTrue);
    repo.photo = null;
    await take();
    expect(state().step, isA<LabelCapture>());
    expect(repo.sent, isEmpty);
  });

  test('10MB를 넘는 사진은 보내지 않는다', () async {
    await start(repo);
    repo.photo = Uint8List(maxPhotoBytes + 1);
    await take();
    expect((state().step as LabelFailed).error, PhotoCheckError.tooLarge);
    expect(repo.sent, isEmpty);
  });

  test('다시 찍기로 돌아간 뒤에 온 답은 버린다', () async {
    await start(repo);
    final slow = Completer<FoodLabelReading>();
    repo.replies.add(slow);
    final running = take();
    await pumpEventQueue();
    expect(state().step, isA<LabelRunning>());
    vm.capture();
    slow.complete(_read());
    await running;
    expect(state().step, isA<LabelCapture>());
  });

  test('뒤로 가면 확인 → 촬영 → 안내 순서로 돌아가고, 그다음은 닫는다', () async {
    await start(repo);
    repo.replies.add(_read());
    await take();
    expect(vm.back(), isTrue);
    expect(state().step, isA<LabelCapture>());
    expect(vm.back(), isTrue);
    expect(state().step, isA<LabelIntro>());
    expect(vm.back(), isFalse);
  });

  test('찍은 사진의 사본을 앱의 임시 폴더에 남기지 않는다', () async {
    final cache = Directory.systemTemp.createTempSync('label');
    addTearDown(() => cache.deleteSync(recursive: true));
    final original = File('${cache.path}/uuid/label.jpg')
      ..createSync(recursive: true);
    final scaled = File('${cache.path}/scaled_label.jpg')
      ..writeAsBytesSync([1, 2]);
    final other = File('${cache.path}/uuid/other.jpg')..createSync();

    final photo = await FoodLabelRepositoryImpl(
      picker: PhotoPicker(picker: _FakeImagePicker(scaled.path)),
    ).pickPhoto(fromCamera: false);
    expect(photo, [1, 2]);
    expect(scaled.existsSync(), isFalse);
    expect(original.existsSync(), isFalse);
    expect(other.existsSync(), isTrue);
  });
}
