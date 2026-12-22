import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';

import 'package:perch_care/src/models/registered_food.dart';
import 'package:perch_care/src/providers/repository_providers.dart';
import 'package:perch_care/src/repositories/registered_food_repository.dart';
import 'package:perch_care/src/view_models/food/registered_foods_view_model.dart';

class _MockRepository extends Mock implements RegisteredFoodRepository {}

RegisteredFood _food(String id) =>
    RegisteredFood(id: id, name: id, kind: FoodKind.pellet);

const FoodDraft _draft =
    (name: '새 사료', kind: FoodKind.seed, nutrients: {});

void main() {
  late _MockRepository repo;
  late List<RegisteredFood> local;

  setUpAll(() => registerFallbackValue(_draft));

  setUp(() {
    repo = _MockRepository();
    local = [];
    when(() => repo.fetchLocal()).thenAnswer((_) async => local);
    when(() => repo.fetchAll()).thenAnswer((_) async => local);
  });

  ProviderContainer open() {
    final container = ProviderContainer(overrides: [
      registeredFoodRepositoryProvider.overrideWithValue(repo),
    ]);
    addTearDown(container.dispose);
    container.listen(registeredFoodsViewModelProvider, (_, _) {});
    return container;
  }

  Future<List<String>> ids(ProviderContainer c) async => [
        for (final f in await c.read(registeredFoodsViewModelProvider.future))
          f.id,
      ];

  test('기기 목록을 바로 보여 주고 서버 목록으로 바꾼다', () async {
    final server = Completer<List<RegisteredFood>>();
    local = [_food('a')];
    when(() => repo.fetchAll()).thenAnswer((_) => server.future);
    final container = open();
    expect(await ids(container), ['a']);

    await pumpEventQueue();
    server.complete([_food('a'), _food('b')]);
    await pumpEventQueue();
    expect(await ids(container), ['a', 'b']);
  });

  test('기기에 없으면 서버 답을 기다리고, 못 받으면 빈 목록이다', () async {
    when(() => repo.fetchAll()).thenAnswer((_) async => [_food('b')]);
    expect(await ids(open()), ['b']);

    when(() => repo.fetchAll()).thenThrow(Exception('offline'));
    expect(await ids(open()), isEmpty);
  });

  test('등록하고 지우면 바로 반영된다', () async {
    when(() => repo.register(any())).thenAnswer((_) async {
      final food = _food('new');
      local = [...local, food];
      return food;
    });
    when(() => repo.delete('a')).thenAnswer((_) async {
      local = [...local.where((f) => f.id != 'a')];
    });
    local = [_food('a')];
    final container = open();
    await ids(container);
    final notifier = container.read(registeredFoodsViewModelProvider.notifier);

    expect((await notifier.register(_draft)).id, 'new');
    expect(await ids(container), ['a', 'new']);
    await notifier.delete('a');
    expect(await ids(container), ['new']);
  });
}
