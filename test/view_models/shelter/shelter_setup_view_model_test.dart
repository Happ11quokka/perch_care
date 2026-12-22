import 'dart:async';
import 'dart:convert';

import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:mocktail/mocktail.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:perch_care/src/models/nearby_shelter.dart';
import 'package:perch_care/src/models/shelter.dart';
import 'package:perch_care/src/models/weight_record.dart';
import 'package:perch_care/src/providers/repository_providers.dart';
import 'package:perch_care/src/repositories/pet_repository.dart';
import 'package:perch_care/src/repositories/shelter_repository.dart';
import 'package:perch_care/src/repositories/weight_repository.dart';
import 'package:perch_care/src/services/shelter/shelter_link.dart';
import 'package:perch_care/src/services/shelter/virtual_shelter.dart';
import 'package:perch_care/src/view_models/shelter/shelter_setup_view_model.dart';

import '../../screens/support/record_screen_harness.dart';

const _serial = 'LV23456789AB';

/// 0, 1, 2, … 31
final _key = [
  for (var i = 0; i < 32; i++) i.toRadixString(16).padLeft(2, '0'),
].join();

class _FakeRepository extends Fake implements ShelterRepository {
  Object? registerError;
  String claimId = 'claim-1';
  List<String> petIds = const [];
  final saved = <List<String>>[];
  late ShelterLink link;

  @override
  bool get usesWifi => link.usesWifi;

  @override
  Future<List<NearbyShelter>> findNearby() => link.scan();

  @override
  Future<List<Shelter>> getMine() async => const [];

  @override
  Future<Shelter> register(NearbyShelter device) async {
    if (registerError case final error?) throw error;
    await device.prove('challenge');
    await device.register(token: 'device-token', claimId: claimId);
    return Shelter(id: 's1', serial: device.serial, petIds: petIds);
  }

  @override
  Future<Shelter> setBirds(String shelterId, List<String> petIds) async {
    saved.add(petIds);
    return Shelter(id: shelterId, serial: _serial, petIds: petIds);
  }
}

/// 아직 정하지 않은 실제 연결 방식을 대신한다. 와이파이를 쓰지 않는다.
class _OtherLink implements ShelterLink, NearbyShelter {
  Future<List<NearbyShelter>> Function()? onScan;
  Future<double> Function() onZero = () async => 0;
  bool closed = false;

  @override
  bool get usesWifi => false;
  @override
  String get serial => 'LS7K2Q';
  @override
  Future<List<NearbyShelter>> scan() => onScan?.call() ?? Future.value([this]);
  @override
  Future<String> prove(String challenge) async => 'proof';
  @override
  Future<void> register({required String token, required String claimId}) async {}
  @override
  Future<List<WifiNetwork>> scanWifi() => throw StateError('와이파이를 쓰지 않는다');
  @override
  Future<void> joinWifi(String network, String password) =>
      throw StateError('와이파이를 쓰지 않는다');
  @override
  Future<double> setZero() => onZero();
  @override
  Future<void> close() async => closed = true;
}

class _MockPets extends Mock implements PetRepository {}

class _MockWeights extends Mock implements WeightRepository {}

void main() {
  WidgetsFlutterBinding.ensureInitialized();

  late _FakeRepository repo;
  late _MockPets pets;
  late _MockWeights weights;
  late List<http.Request> sent;
  late Future<http.Response> Function(http.Request) respond;

  setUp(() {
    SharedPreferences.setMockInitialValues({});
    repo = _FakeRepository();
    pets = _MockPets();
    weights = _MockWeights();
    sent = [];
    respond = (_) async => http.Response('{"results": ["saved"]}', 200);
    when(() => pets.getMyPets())
        .thenAnswer((_) async => [testPet('p1'), testPet('p2')]);
    when(() => weights.fetchLocal(petId: any(named: 'petId')))
        .thenAnswer((_) async => const []);
    when(() => weights.fetchAll(petId: any(named: 'petId')))
        .thenAnswer((_) async => const []);
  });

  VirtualShelter virtualShelter() => VirtualShelter(
        pace: Duration.zero,
        baseUrl: 'http://server',
        manufacture: () async => {'serial': _serial, 'key': _key},
        client: MockClient((request) {
          sent.add(request);
          return respond(request);
        }),
      );

  ProviderContainer open(ShelterLink link) {
    repo.link = link;
    final container = ProviderContainer(overrides: [
      shelterRepositoryProvider.overrideWithValue(repo),
      petRepositoryProvider.overrideWithValue(pets),
      weightRepositoryProvider.overrideWithValue(weights),
    ]);
    addTearDown(container.dispose);
    container.listen(shelterSetupViewModelProvider, (_, _) {});
    return container;
  }

  ShelterSetupViewModel viewModel(ProviderContainer c) =>
      c.read(shelterSetupViewModelProvider.notifier);
  ShelterSetupState state(ProviderContainer c) =>
      c.read(shelterSetupViewModelProvider);

  Future<void> toFound(ProviderContainer c) => viewModel(c).search();
  Future<void> toRegistered(ProviderContainer c) async {
    await toFound(c);
    await viewModel(c).connect(state(c).nearby.single);
  }

  test('가상 쉼터로 찾기부터 새 고르기까지 마친다', () async {
    final day = DateTime(2026, 3, 21);
    when(() => weights.fetchLocal(petId: 'p1')).thenAnswer(
      (_) async => [WeightRecord(petId: 'p1', date: day, weight: 38.6)],
    );
    final c = open(virtualShelter());
    expect((state(c).stepNumber, state(c).totalSteps), (1, 6));

    await toFound(c);
    expect(state(c).step, ShelterSetupStep.found);
    expect(shelterCode(state(c).nearby.single.serial), '89AB');

    await viewModel(c).connect(state(c).nearby.single);
    expect((state(c).step, state(c).stepNumber), (ShelterSetupStep.wifi, 3));
    final networks = state(c).networks!;

    viewModel(c).chooseNetwork(networks.firstWhere((n) => !n.supported));
    expect(state(c).step, ShelterSetupStep.wifi, reason: '연결할 수 없는 와이파이다');
    viewModel(c).chooseNetwork(networks.first);
    await viewModel(c).joinWifi('correct horse');
    expect((state(c).step, state(c).stepNumber), (ShelterSetupStep.install, 4));

    await viewModel(c).setZero();
    expect(state(c).step, ShelterSetupStep.zeroDone);
    expect((state(c).zeroGrams, state(c).stepNumber), (0, 5));

    await viewModel(c).loadBirds();
    expect(state(c).stepNumber, 6);
    expect([for (final b in state(c).birds!) (b.pet.id, b.lastWeight)],
        [('p1', 38.6), ('p2', null)]);
    expect(state(c).selectedPetIds, isEmpty);
    await viewModel(c).saveBirds();
    expect(repo.saved, isEmpty, reason: '한 마리는 골라야 한다');

    viewModel(c).toggleBird('p1');
    await viewModel(c).saveBirds();
    expect(repo.saved, [
      ['p1'],
    ]);
    expect((state(c).step, state(c).stepNumber), (ShelterSetupStep.done, null));
  });

  test('다른 연결 방식으로 바꿔도 같은 흐름이고, 와이파이가 없으면 그 단계를 건너뛴다', () async {
    final link = _OtherLink();
    final c = open(link);
    await toRegistered(c);
    expect(state(c).step, ShelterSetupStep.install);
    expect((state(c).stepNumber, state(c).totalSteps), (3, 5));
    expect(viewModel(c).back(), isTrue);
    expect(state(c).step, ShelterSetupStep.found);

    await viewModel(c).setZero();
    await viewModel(c).loadBirds();
    expect((state(c).stepNumber, state(c).totalSteps), (5, 5));
    c.dispose();
    expect(link.closed, isTrue);
  });

  test('와이파이 비밀번호는 서버, 기기 저장소, 로그, 상태에 남지 않는다', () async {
    const wrong = 'pw-1234', right = 'hunter2-home';
    final logs = <String>[];
    final printer = debugPrint;
    debugPrint = (message, {wrapWidth}) => logs.add(message ?? '');
    addTearDown(() => debugPrint = printer);

    await runZoned(
      () async {
        final link = virtualShelter();
        final c = open(link);
        await toRegistered(c);
        viewModel(c).chooseNetwork(state(c).networks!.first);
        await viewModel(c).joinWifi(wrong);
        expect(state(c).step, ShelterSetupStep.wifiPassword);
        expect(state(c).error, ShelterSetupError.wifiPassword);
        await viewModel(c).joinWifi(right);
        expect(state(c).step, ShelterSetupStep.install);
        await link.sit(38.6);
      },
      zoneSpecification: ZoneSpecification(
        print: (_, _, _, line) => logs.add(line),
      ),
    );

    final prefs = await SharedPreferences.getInstance();
    final left = [
      ...logs,
      for (final r in sent) '${r.url} ${r.headers} ${r.body}',
      for (final key in prefs.getKeys()) '${prefs.get(key)}',
    ].join('\n');
    expect(sent, hasLength(1));
    expect(left, isNot(contains(wrong)));
    expect(left, isNot(contains(right)));
  });

  test('못 찾으면 다시 찾을 수 있고, 그만둔 찾기의 결과는 나중에 와도 버린다', () async {
    final link = _OtherLink()..onScan = () async => throw Exception('꺼짐');
    final c = open(link);
    await toFound(c);
    expect(state(c).step, ShelterSetupStep.notFound);

    final late = Completer<List<NearbyShelter>>();
    link.onScan = () => late.future;
    final searching = viewModel(c).search();
    expect(state(c).step, ShelterSetupStep.search);
    viewModel(c).giveUpSearch();
    late.complete([link]);
    await searching;
    expect(state(c).step, ShelterSetupStep.notFound);

    link.onScan = null;
    await toFound(c);
    expect(state(c).step, ShelterSetupStep.found);
  });

  test('다른 사람의 쉼터는 등록되지 않고 까닭을 알린다', () async {
    repo.registerError = const ShelterTakenException();
    final c = open(_OtherLink());
    await toRegistered(c);
    expect(state(c).step, ShelterSetupStep.found);
    expect(state(c).error, ShelterSetupError.taken);
    expect(state(c).busy, isFalse);

    repo.registerError = TimeoutException('offline');
    await viewModel(c).connect(state(c).nearby.single);
    expect(state(c).error, ShelterSetupError.connect);

    repo.registerError = null;
    await viewModel(c).connect(state(c).nearby.single);
    expect(state(c).step, ShelterSetupStep.install);
  });

  test('영점을 맞출 때 안에 무언가 있으면 알리고 다시 맞춘다', () async {
    final link = _OtherLink()
      ..onZero = () async => throw const ShelterNotEmptyException();
    final c = open(link);
    await toRegistered(c);
    await viewModel(c).setZero();
    expect(state(c).step, ShelterSetupStep.zero);
    expect(state(c).error, ShelterSetupError.notEmpty);

    link.onZero = () async => throw Exception('끊김');
    await viewModel(c).setZero();
    expect(state(c).error, ShelterSetupError.zero);

    link.onZero = () async => 0.1;
    await viewModel(c).setZero();
    expect(state(c).zeroGrams, 0.1);
  });

  test('한 마리뿐이면 미리 고르고, 다시 연결하면 쓰던 새가 골라져 있다', () async {
    repo.petIds = ['p2'];
    var c = open(_OtherLink());
    await toRegistered(c);
    await viewModel(c).loadBirds();
    expect(state(c).selectedPetIds, {'p2'});

    viewModel(c).toggleBird('p2');
    viewModel(c).toggleBird('p1');
    viewModel(c).back();
    await viewModel(c).loadBirds();
    expect(state(c).selectedPetIds, {'p1'}, reason: '방금 고른 것을 지킨다');

    repo.petIds = const [];
    when(() => pets.getMyPets()).thenAnswer((_) async => [testPet('p1')]);
    c = open(_OtherLink());
    await toRegistered(c);
    await viewModel(c).loadBirds();
    expect(state(c).selectedPetIds, {'p1'});
  });

  test('연결한 쉼터에서 영점이나 새 고르기만 다시 한다', () async {
    const mine = Shelter(id: 's1', serial: 'LS7K2Q', petIds: ['p2']);
    final link = _OtherLink();
    var c = open(link);
    await viewModel(c).openZero(mine);
    expect(state(c).step, ShelterSetupStep.zeroDone);
    expect(state(c).stepNumber, isNull);
    expect(viewModel(c).back(), isFalse, reason: '앞 단계가 없으니 화면을 닫는다');

    // 옆집 쉼터의 영점을 바꾸지 않는다.
    c = open(link);
    await viewModel(c).openZero(const Shelter(id: 's2', serial: 'LS0000'));
    expect(state(c).error, ShelterSetupError.zero);

    c = open(link);
    await viewModel(c).openBirds(mine);
    expect(state(c).selectedPetIds, {'p2'});
    viewModel(c).toggleBird('p1');
    expect(await viewModel(c).saveBirds(), isTrue);
    expect(repo.saved.single.toSet(), {'p1', 'p2'});
    expect(state(c).step, ShelterSetupStep.birds);
  });

  group('가상 쉼터는 실제 기기처럼', () {
    Future<VirtualShelter> registered() async {
      final device = virtualShelter();
      await device.scan();
      await device.register(token: 't1', claimId: 'c1');
      return device;
    }

    List<dynamic> readings(http.Request request) =>
        (jsonDecode(request.body) as Map<String, dynamic>)['readings'] as List;

    test('공장 키로 서버의 문제를 푼다', () async {
      final device = await registered();
      // 서버 테스트(test_shelters.py)와 같은 값이다. 한쪽을 바꾸면 둘 다 깨진다.
      expect(await device.prove('challenge'),
          '0f0a7bbfdbaa7fa420ea41e80e9d628253431070467eee6844ceac1e2b408d28');
    });

    test('답을 못 받으면 측정을 남겨 두었다가 같은 ID로 다시 보낸다', () async {
      respond = (_) async => throw http.ClientException('끊김');
      var device = await registered();
      expect(await device.sit(38.6), VirtualSitResult.queued);

      // 껐다 켜도 남아 있다.
      device = virtualShelter();
      respond = (_) async => http.Response(
            '{"results": ["duplicate", "waiting"]}',
            200,
          );
      expect(await device.sit(39), VirtualSitResult.waiting);
      final first = readings(sent[0]).single, again = readings(sent[1]);
      expect(again.first['id'], first['id']);
      expect([for (final r in again) r['weight_g']], [38.6, 39.0]);
      expect(sent[1].headers['Authorization'], 'Bearer t1');

      respond = (_) async => http.Response('{"results": ["saved"]}', 200);
      await device.sit(40);
      expect(readings(sent[2]), hasLength(1));
    });

    test('측정이 없어도 배터리를 알리고, 껐다 켜도 기억한다', () async {
      final device = await registered();
      respond = (_) async => http.Response('{"results": []}', 200);
      expect(await device.reportBattery(15), isTrue);
      expect(readings(sent.single), isEmpty);
      respond = (_) async => http.Response('{"results": ["saved"]}', 200);
      await virtualShelter().sit(38.6);
      expect(
        [for (final r in sent) (jsonDecode(r.body) as Map)['battery_percent']],
        [15, 15],
      );
      respond = (_) async => http.Response('', 401);
      expect(await device.reportBattery(100), isFalse);
    });

    test('끊기면 토큰과 측정을 버리고, 주인이 바뀌면 이전 측정을 보내지 않는다', () async {
      final device = await registered();
      respond = (_) async => http.Response('', 503);
      await device.sit(38.6);
      await device.register(token: 't2', claimId: 'c2');
      respond = (_) async => http.Response('{"results": ["saved"]}', 200);
      await device.sit(68);
      expect([for (final r in readings(sent.last)) r['weight_g']], [68]);

      respond = (_) async => http.Response('', 401);
      expect(await device.sit(68.1), VirtualSitResult.cutOff);
      expect(await device.sit(68.2), VirtualSitResult.cutOff);
      expect(sent, hasLength(3));
    });
  });
}
