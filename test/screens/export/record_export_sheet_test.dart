import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:perch_care/l10n/app_localizations.dart';
import 'package:perch_care/src/models/pet.dart';
import 'package:perch_care/src/providers/repository_providers.dart';
import 'package:perch_care/src/providers/today_provider.dart';
import 'package:perch_care/src/repositories/record_export_repository.dart';
import 'package:perch_care/src/screens/export/record_export_sheet.dart';
import 'package:perch_care/src/view_models/pet/pet_list_view_model.dart';

import '../support/record_screen_harness.dart';

class _Exports extends Fake implements RecordExportRepository {
  _Exports(this.first);

  final Map<String, Future<DateTime?> Function()> first;

  @override
  Future<DateTime?> firstRecordDay(String petId) => first[petId]!();
}

class _PetList extends PetListViewModel {
  @override
  Future<List<Pet>> build() async => [testPet('p1'), testPet('p2')];
}

void main() {
  Future<void> open(
    WidgetTester tester,
    Map<String, Future<DateTime?> Function()> first,
  ) async {
    await tester.pumpWidget(ProviderScope(
      overrides: [
        recordExportRepositoryProvider.overrideWithValue(_Exports(first)),
        petListViewModelProvider.overrideWith(_PetList.new),
        clockProvider.overrideWithValue(() => DateTime(2026, 12, 9, 8)),
      ],
      child: MaterialApp(
        locale: const Locale('ko'),
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: Builder(
          builder: (context) => TextButton(
            onPressed: () => showRecordExportSheet(context, petId: 'p1'),
            child: const Text('열기'),
          ),
        ),
      ),
    ));
    await tester.tap(find.text('열기'));
    await tester.pumpAndSettle();
  }

  testWidgets('전체에 고른 새들의 첫 기록일부터 오늘까지가 보인다', (tester) async {
    final second = Completer<DateTime?>();
    await open(tester, {
      'p1': () async => DateTime(2026, 11, 10),
      'p2': () => second.future,
    });
    expect(find.text('전체 (11/10~12/9)'), findsOneWidget);

    // 더한 새의 첫 기록일을 알 때까지는 기간을 말하지 않는다.
    await tester.tap(find.text('Bird p2'));
    await tester.pumpAndSettle();
    expect(find.text('전체'), findsOneWidget);
    second.complete(DateTime(2025, 3, 2));
    await tester.pumpAndSettle();
    expect(find.text('전체 (2025. 3. 2.~2026. 12. 9.)'), findsOneWidget);

    await tester.tap(find.text('Bird p2'));
    await tester.pumpAndSettle();
    expect(find.text('전체 (11/10~12/9)'), findsOneWidget);
  });

  testWidgets('기록이 없는 새는 기간을 바꾸지 않고, 아무 기록도 없으면 전체만 보인다', (tester) async {
    await open(tester, {
      'p1': () async => null,
      'p2': () async => DateTime(2026, 12, 1),
    });
    expect(find.text('전체'), findsOneWidget);
    await tester.tap(find.text('Bird p2'));
    await tester.pumpAndSettle();
    expect(find.text('전체 (12/1~12/9)'), findsOneWidget);
  });

  testWidgets('첫 기록일을 받지 못하면 전체만 보인다', (tester) async {
    await open(tester, {'p1': () async => throw Exception('offline')});
    expect(find.text('전체'), findsOneWidget);
  });
}
