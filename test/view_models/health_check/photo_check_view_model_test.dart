import 'dart:async';
import 'dart:typed_data';

import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:perch_care/src/models/consultation.dart';
import 'package:perch_care/src/models/health_check_record.dart';
import 'package:perch_care/src/models/photo_check.dart';
import 'package:perch_care/src/providers/repository_providers.dart';
import 'package:perch_care/src/repositories/health_check_repository.dart';
import 'package:perch_care/src/services/api/api_client.dart';
import 'package:perch_care/src/view_models/health_check/photo_check_view_model.dart';

typedef _Sent = ({Uint8List photo, PhotoTarget? target, String language});

/// 사진과 서버의 답을 정해 두고, 보낸 요청을 모은다.
class _FakeRepository extends Fake implements HealthCheckRepository {
  Object? photo = Uint8List.fromList([1, 2, 3]);
  Uint8List? lost;
  final replies = <Object>[];
  final sent = <_Sent>[];
  final picked = <bool>[];

  @override
  Future<Uint8List?> recoverPhoto(String petId) async => lost;

  @override
  Future<Uint8List?> pickPhoto(String petId, {required bool fromCamera}) async {
    picked.add(fromCamera);
    if (photo is Exception) throw photo! as Exception;
    return photo as Uint8List?;
  }

  @override
  Future<PhotoCheckOutcome> checkPhoto({
    required String petId,
    required Uint8List imageBytes,
    required String language,
    PhotoTarget? target,
  }) async {
    sent.add((photo: imageBytes, target: target, language: language));
    final reply = replies.removeAt(0);
    if (reply is Exception) throw reply;
    if (reply is Completer<PhotoCheckOutcome>) return reply.future;
    return reply as PhotoCheckOutcome;
  }
}

HealthCheckRecord _record(PhotoTarget target, {Map<String, dynamic>? result}) =>
    HealthCheckRecord(
      id: 'c1',
      petId: 'p1',
      mode: target == PhotoTarget.droppings ? 'droppings' : 'part_specific',
      result: result ?? {'target': target.key, 'wording': 'observed'},
      status: 'caution',
      checkedAt: DateTime(2026, 12, 9),
    );

PhotoChecked _checked(PhotoTarget target) => PhotoChecked(_record(target));

void main() {
  late _FakeRepository repo;
  late ProviderContainer container;
  late PhotoCheckViewModel vm;

  setUp(() {
    repo = _FakeRepository();
    container = ProviderContainer(
      overrides: [healthCheckRepositoryProvider.overrideWithValue(repo)],
    );
    addTearDown(container.dispose);
    container.listen(photoCheckViewModelProvider('p1'), (_, __) {});
    vm = container.read(photoCheckViewModelProvider('p1').notifier);
  });

  test('카메라를 쓰는 동안 앱이 꺼졌으면 찍은 사진으로 이어 간다', () async {
    await vm.resume(language: 'ko');
    expect(container.read(photoCheckViewModelProvider('p1')),
        isA<PhotoCheckReady>());

    repo.lost = Uint8List.fromList([9]);
    repo.replies.add(_checked(PhotoTarget.droppings));
    await vm.resume(language: 'ko');
    expect(repo.sent.single.photo, [9]);
    expect(container.read(photoCheckViewModelProvider('p1')),
        isA<PhotoCheckDone>());
  });

  PhotoCheckState state() => container.read(photoCheckViewModelProvider('p1'));
  Future<void> take({bool fromCamera = true}) =>
      vm.pick(fromCamera: fromCamera, language: 'ko');

  test('사진을 찍으면 부위를 고르지 않아도 결과가 나온다', () async {
    repo.replies.add(_checked(PhotoTarget.droppings));
    await take();
    expect(repo.sent.single.target, isNull);
    expect(repo.sent.single.language, 'ko');
    final done = state() as PhotoCheckDone;
    expect(PhotoTarget.of(done.record), PhotoTarget.droppings);
  });

  test('카메라 권한을 거부하면 안내하고, 앨범에서 이어갈 수 있다', () async {
    repo.photo = const PhotoAccessDeniedException();
    await take();
    expect((state() as PhotoCheckReady).accessDenied, isTrue);
    expect(repo.sent, isEmpty);

    repo.photo = Uint8List.fromList([1]);
    repo.replies.add(_checked(PhotoTarget.eye));
    await take(fromCamera: false);
    expect(repo.picked, [true, false]);
    expect(state(), isA<PhotoCheckDone>());
  });

  test('사진을 고르다 취소하면 그대로 기다린다', () async {
    repo.photo = null;
    await take();
    expect(state(), isA<PhotoCheckReady>());
    expect(repo.sent, isEmpty);
  });

  test('흐린 사진은 다시 찍기로 안내하고 새 사진을 받는다', () async {
    repo.replies.add(const PhotoNeedsRetake(PhotoRetakeReason.blurry));
    await take();
    expect((state() as PhotoCheckRetake).reason, PhotoRetakeReason.blurry);
    vm.retake();
    expect(state(), isA<PhotoCheckReady>());
  });

  test('새를 찾지 못하면 고른 부위로 같은 사진을 다시 보낸다', () async {
    repo.replies.addAll([
      const PhotoNeedsRetake(PhotoRetakeReason.noSubject),
      _checked(PhotoTarget.foot),
    ]);
    await take();
    await vm.checkAs(PhotoTarget.foot, language: 'ko');
    expect(repo.sent.last.target, PhotoTarget.foot);
    expect(repo.sent.last.photo, same(repo.sent.first.photo));
    expect(state(), isA<PhotoCheckDone>());
  });

  test('부위를 바꾸면 같은 사진을 보내고 결과가 바뀐다', () async {
    repo.replies.addAll([
      _checked(PhotoTarget.droppings),
      _checked(PhotoTarget.beak),
    ]);
    await take();
    expect(await vm.changeTarget(PhotoTarget.beak, language: 'ko'), isNull);
    expect(repo.sent.last.photo, same(repo.sent.first.photo));
    expect(
      PhotoTarget.of((state() as PhotoCheckDone).record),
      PhotoTarget.beak,
    );
    // 지금 부위를 다시 고르면 보내지 않는다.
    await vm.changeTarget(PhotoTarget.beak, language: 'ko');
    expect(repo.sent, hasLength(2));
  });

  test('부위를 바꾸지 못하면 앞의 결과가 남는다', () async {
    repo.replies.addAll([
      _checked(PhotoTarget.eye),
      const PhotoNeedsRetake(PhotoRetakeReason.targetNotVisible),
      ApiException(statusCode: 502, message: ''),
    ]);
    await take();
    final before = state();
    expect(
      await vm.changeTarget(PhotoTarget.foot, language: 'ko'),
      PhotoTargetChangeFailure.notVisible,
    );
    expect(state(), same(before));
    expect(
      await vm.changeTarget(PhotoTarget.foot, language: 'ko'),
      PhotoTargetChangeFailure.failed,
    );
    expect(state(), same(before));
  });

  test('한도를 다 쓰면 몇 번인지와 다시 쓸 수 있는 날을 준다', () async {
    repo.replies.add(PhotoCheckOutcome.fromJson({
      'outcome': 'limit_reached',
      'monthly_limit': 10,
      'resets_at': '2027-01-01T00:00:00Z',
    }));
    await take();
    final limit = (state() as PhotoCheckLimit).limit;
    expect(limit.monthlyLimit, 10);
    expect(limit.resetsAt, DateTime.utc(2027).toLocal());
  });

  test('실패하면 같은 사진으로 다시 시도한다', () async {
    repo.replies.addAll([
      TimeoutException('slow'),
      _checked(PhotoTarget.eye),
    ]);
    await take();
    expect((state() as PhotoCheckFailed).error, PhotoCheckError.failed);
    await vm.retry(language: 'ko');
    expect(repo.sent.last.photo, same(repo.sent.first.photo));
    expect(state(), isA<PhotoCheckDone>());
  });

  for (final error in PhotoCheckError.values) {
    test('서버가 ${error.name}으로 거절하면 그대로 안내한다', () async {
      repo.replies.add(PhotoRefused(error));
      await take();
      expect((state() as PhotoCheckFailed).error, error);
    });
  }

  test('10MB를 넘는 사진은 보내지 않는다', () async {
    repo.photo = Uint8List(maxPhotoBytes + 1);
    await take();
    expect((state() as PhotoCheckFailed).error, PhotoCheckError.tooLarge);
    expect(repo.sent, isEmpty);
  });

  test('닫은 뒤에 온 응답은 버린다', () async {
    final slow = Completer<PhotoCheckOutcome>();
    repo.replies.add(slow);
    final running = take();
    await Future<void>.delayed(Duration.zero);
    expect(state(), isA<PhotoCheckRunning>());
    vm.retake();
    slow.complete(_checked(PhotoTarget.eye));
    await running;
    expect(state(), isA<PhotoCheckReady>());
  });

  group('수의사 검토 전에 보여도 되는 글', () {
    final written = {
      'findings': [
        {
          'observation': '결막염으로 보입니다',
          'severity': 'warning',
          'possible_causes': ['세균 감염'],
        },
      ],
      'recommendations': ['항생제가 필요합니다'],
      'vet_visit_needed': true,
      'vet_reason': '감염입니다',
    };

    test('무엇을 할지는 advice로 정하고, 모르는 값은 가장 급한 것으로 본다', () {
      PhotoAdvice of(String status, [String? advice]) => PhotoAdvice.of(
            HealthCheckRecord(
              id: 'c1',
              petId: 'p1',
              mode: 'full_body',
              result: {if (advice != null) 'advice': advice},
              status: status,
              checkedAt: DateTime(2026, 12, 9),
            ),
          );
      expect(of('warning', 'call_now'), PhotoAdvice.callNow);
      expect(of('warning', 'ask_today'), PhotoAdvice.askToday);
      expect(of('normal', '새 서버의 값'), PhotoAdvice.callNow);
      // advice가 없는 예전 결과.
      expect(of('normal'), PhotoAdvice.none);
      expect(of('not_visible'), PhotoAdvice.none);
      expect(of('caution'), PhotoAdvice.compare);
      expect(of('critical'), PhotoAdvice.askToday);
      expect(of('새 상태'), PhotoAdvice.askToday);
      expect(PhotoResultText.isNotable('새 상태'), isTrue);
    });

    test('스위치가 꺼져 있으면 AI가 쓴 글을 모두 가린다', () {
      final text = PhotoResultText.of(
        _record(PhotoTarget.eye, result: written),
        assertiveAllowed: false,
      );
      expect(text.withheld, isTrue);
      expect(
        [...text.observations, ...text.causes, ...text.nextSteps],
        isEmpty,
      );
      expect(text.vetReason, isNull);
    });

    test('켜져 있으면 모두 보인다', () {
      final text = PhotoResultText.of(
        _record(PhotoTarget.eye, result: written),
        assertiveAllowed: true,
      );
      expect(text.observations, ['결막염으로 보입니다']);
      expect(text.causes, ['세균 감염']);
      expect(text.vetReason, '감염입니다');
    });

    test('서버가 정한 문장은 꺼져 있어도 보인다', () {
      final text = PhotoResultText.of(
        _record(PhotoTarget.eye, result: {
          'wording': 'observed',
          'findings': [
            {'observation': '눈 주위가 젖어 있어요', 'severity': 'caution'},
          ],
          'recommendations': ['병원에 물어보세요'],
        }),
        assertiveAllowed: false,
      );
      expect(text.withheld, isFalse);
      expect(text.observations, ['눈 주위가 젖어 있어요']);
      expect(text.nextSteps, ['병원에 물어보세요']);
    });

    // 출시된 앱은 normal을 "정상"으로 보여서 그 앱의 결과에는 not_visible을 쓴다.
    HealthCheckRecord fromReleasedApp(Map<String, dynamic> result) =>
        HealthCheckRecord(
          id: 'c1',
          petId: 'p1',
          mode: 'droppings',
          result: {'wording': 'observed', ...result},
          status: 'not_visible',
          checkedAt: DateTime(2026, 12, 9),
        );

    test('출시된 앱으로 확인한 사진에 눈에 띄는 점이 없으면 그렇게 말한다', () {
      final record = fromReleasedApp({
        'target': 'droppings',
        'findings': [
          {
            'code': null,
            'observation': '눈에 띄는 점은 찾지 못했어요',
            'severity': 'not_visible',
            'color': '-',
            'texture': '-',
          },
        ],
        'recommendations': ['눈에 띄는 점은 찾지 못했어요', '병원에 물어보세요'],
      });
      final text = PhotoResultText.of(record, assertiveAllowed: false);
      expect(text.observations, ['눈에 띄는 점은 찾지 못했어요']);
      expect(text.nextSteps, ['병원에 물어보세요']);
      expect(PhotoResultText.statusOf(record), 'normal');
    });

    test('출시된 앱으로 확인한 사진에 부위가 보이지 않았으면 알기 어렵다고 말한다', () {
      final record = fromReleasedApp({
        'findings': [
          {'code': null, 'observation': '잘 보이지 않아요', 'severity': 'not_visible'},
        ],
      });
      final text = PhotoResultText.of(record, assertiveAllowed: false);
      expect(text.observations, ['잘 보이지 않아요']);
      expect(PhotoResultText.statusOf(record), 'not_visible');
      expect(AttachedPhoto.of(record, birdId: 'p1'), isNull);
    });
  });
}
