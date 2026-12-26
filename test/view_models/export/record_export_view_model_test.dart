import 'dart:async';
import 'dart:io';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';

import 'package:perch_care/src/models/pet.dart';
import 'package:perch_care/src/models/record_export.dart';
import 'package:perch_care/src/providers/repository_providers.dart';
import 'package:perch_care/src/providers/today_provider.dart';
import 'package:perch_care/src/repositories/pet_repository.dart';
import 'package:perch_care/src/repositories/record_export_repository.dart';
import 'package:perch_care/src/view_models/export/record_export_view_model.dart';
import 'package:perch_care/src/view_models/pet/active_pet_view_model.dart';
import 'package:perch_care/src/view_models/pet/pet_list_view_model.dart';

class _MockPets extends Mock implements PetRepository {}

class _FakeExports implements RecordExportRepository {
  RecordExportRequest? request;
  Exception? failure;
  final discarded = <bool>[];

  @override
  Future<Map<ExportItem, DateTime>> firstRecordDays(String petId) async =>
      const {};

  @override
  Future<int> sendUnsent(RecordExportRequest request) async => 0;

  @override
  Future<File> createFile(
    RecordExportRequest request, {
    required DateTime today,
  }) async {
    this.request = request;
    if (failure case final failure?) throw failure;
    return File('records.xlsx');
  }

  @override
  Future<void> discardFile({required bool mayBeReading}) async =>
      discarded.add(mayBeReading);
}

Pet _pet(String id) => Pet(
      id: id,
      userId: 'u',
      name: id,
      species: 'bird',
      createdAt: DateTime(2026),
      updatedAt: DateTime(2026),
    );

void main() {
  late _FakeExports exports;
  late Completer<Pet?> active;
  late ProviderContainer container;

  setUp(() async {
    exports = _FakeExports();
    active = Completer();
    final pets = _MockPets();
    when(() => pets.getMyPets(forceRefresh: any(named: 'forceRefresh')))
        .thenAnswer((_) async => [_pet('콩이'), _pet('보리')]);
    when(() => pets.getActivePet(forceRefresh: any(named: 'forceRefresh')))
        .thenAnswer((_) => active.future);
    container = ProviderContainer(overrides: [
      petRepositoryProvider.overrideWithValue(pets),
      recordExportRepositoryProvider.overrideWithValue(exports),
      clockProvider.overrideWithValue(() => DateTime(2026, 12, 9, 8)),
    ]);
    addTearDown(container.dispose);
    await container.read(petListViewModelProvider.future);
  });

  /// 시트를 연다. 닫을 때까지 provider가 남는다.
  (RecordExportViewModel, RecordExportState Function()) open({
    String? petId,
    ExportPeriod period = ExportPeriod.all,
  }) {
    final provider =
        recordExportViewModelProvider((petId: petId, period: period));
    container.listen(provider, (_, _) {});
    return (
      container.read(provider.notifier),
      () => container.read(provider),
    );
  }

  Future<RecordExportRequest> requestOf(RecordExportViewModel viewModel) async {
    await viewModel.export((_) async => true);
    return exports.request!;
  }

  test('처음에는 활성 새의 전체 기간과 모든 항목을 엑셀로 고른다', () async {
    final (viewModel, state) = open();
    expect(state().canCreate, isFalse); // 활성 새를 아직 모른다
    active.complete(_pet('보리'));
    await container.read(activePetViewModelProvider.future);
    await Future<void>.delayed(Duration.zero);

    final request = await requestOf(viewModel);
    expect(request.petIds, ['보리']);
    expect((request.start, request.end), (null, null));
    expect(request.items, ExportItem.values.toSet());
    expect(request.format, ExportFormat.xlsx);
  });

  test('활성 새가 늦게 와도 고른 새를 바꾸지 않는다', () async {
    final (viewModel, state) = open();
    viewModel
      ..toggleBird('콩이')
      ..toggleBird('콩이');
    active.complete(_pet('보리'));
    await container.read(activePetViewModelProvider.future);
    await Future<void>.delayed(Duration.zero);
    expect(state().petIds, isEmpty);
  });

  test('방문 요약에서 열면 그 새의 오늘까지 30일이다', () async {
    final (viewModel, _) = open(petId: '콩이', period: ExportPeriod.last30Days);
    final request = await requestOf(viewModel);
    expect(request.petIds, ['콩이']);
    expect(request.start, DateTime(2026, 11, 10));
    expect(request.end, DateTime(2026, 12, 9));
  });

  test('여러 마리, 직접 고른 기간, 항목, 형식을 보낸다', () async {
    final (viewModel, _) = open(petId: '보리');
    viewModel
      ..toggleBird('콩이')
      ..setPeriod(ExportPeriod.custom)
      ..setCustomStart(DateTime(2026, 3, 1))
      ..setCustomEnd(DateTime(2026, 3, 31))
      ..toggleItem(ExportItem.photo)
      ..setFormat(ExportFormat.csv);
    final request = await requestOf(viewModel);
    expect(request.petIds, ['콩이', '보리']); // 화면의 새 순서
    expect(request.start, DateTime(2026, 3, 1));
    expect(request.end, DateTime(2026, 3, 31));
    expect(request.items,
        {ExportItem.weight, ExportItem.food, ExportItem.memo});
    expect(request.format, ExportFormat.csv);
  });

  test('새나 항목을 하나도 고르지 않으면 만들 수 없다', () {
    final (viewModel, state) = open(petId: '콩이');
    expect(state().canCreate, isTrue);
    viewModel.toggleBird('콩이');
    expect(state().canCreate, isFalse);
    viewModel.toggleBird('콩이');
    ExportItem.values.forEach(viewModel.toggleItem);
    expect(state().canCreate, isFalse);
  });

  test('공유가 끝나거나 취소되거나 실패해도 파일을 지운다', () async {
    final (viewModel, _) = open(petId: '콩이');
    expect(await viewModel.export((_) async => true), isTrue);
    expect(await viewModel.export((_) async => false), isFalse);
    await expectLater(
      viewModel.export((_) async => throw Exception('share')),
      throwsException,
    );
    expect(exports.discarded, [true, false, false]);
  });

  test('기록이 없으면 공유 창을 열지 않는다', () async {
    final (viewModel, _) = open(petId: '콩이');
    exports.failure = const NoRecordsToExport();
    var shared = false;
    await expectLater(
      viewModel.export((_) async => shared = true),
      throwsA(isA<NoRecordsToExport>()),
    );
    expect(shared, isFalse);
  });
}
