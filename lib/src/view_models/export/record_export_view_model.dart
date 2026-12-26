import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../models/record_export.dart';
import '../../providers/repository_providers.dart';
import '../../providers/today_provider.dart';
import '../../repositories/record_export_repository.dart';
import '../pet/active_pet_view_model.dart';
import '../pet/pet_list_view_model.dart';

enum ExportPeriod { all, last30Days, custom }

/// 시트를 열 때 골라 둘 것. [petId]가 null이면 활성 새다.
typedef RecordExportStart = ({String? petId, ExportPeriod period});

@immutable
class RecordExportState {
  const RecordExportState({
    required this.petIds,
    required this.period,
    required this.customStart,
    required this.customEnd,
    this.items = const {...ExportItem.values},
    this.format = ExportFormat.xlsx,
  });

  final Set<String> petIds;
  final ExportPeriod period;

  /// [ExportPeriod.custom]일 때의 첫날과 마지막 날. 첫날이 더 늦을 수 없다.
  final DateTime customStart;
  final DateTime customEnd;
  final Set<ExportItem> items;
  final ExportFormat format;

  bool get canCreate => petIds.isNotEmpty && items.isNotEmpty;

  RecordExportState copyWith({
    Set<String>? petIds,
    ExportPeriod? period,
    DateTime? customStart,
    DateTime? customEnd,
    Set<ExportItem>? items,
    ExportFormat? format,
  }) =>
      RecordExportState(
        petIds: petIds ?? this.petIds,
        period: period ?? this.period,
        customStart: customStart ?? this.customStart,
        customEnd: customEnd ?? this.customEnd,
        items: items ?? this.items,
        format: format ?? this.format,
      );
}

/// 기록 내보내기 시트에서 고른 것과 파일 만들기.
class RecordExportViewModel
    extends AutoDisposeFamilyNotifier<RecordExportState, RecordExportStart> {
  RecordExportRepository get _repo => ref.read(recordExportRepositoryProvider);

  @override
  RecordExportState build(RecordExportStart arg) {
    final today = ref.read(todayProvider);
    if (arg.petId == null) {
      // 활성 새를 아직 받는 중이면 받은 뒤에 고른다.
      ref.listen(activePetViewModelProvider, (_, active) {
        final id = active.valueOrNull?.id;
        if (state.petIds.isEmpty && !_picked && id != null) {
          state = state.copyWith(petIds: {id});
        }
      });
    }
    return RecordExportState(
      petIds: {
        ?(arg.petId ?? ref.read(activePetViewModelProvider).valueOrNull?.id),
      },
      period: arg.period,
      customStart: _daysBefore(today, 29),
      customEnd: today,
    );
  }

  bool _picked = false;

  void toggleBird(String id) {
    _picked = true;
    state = state.copyWith(petIds: _toggled(state.petIds, id));
  }

  void toggleItem(ExportItem item) =>
      state = state.copyWith(items: _toggled(state.items, item));

  void setPeriod(ExportPeriod period) => state = state.copyWith(period: period);

  void setCustomStart(DateTime day) => state = state.copyWith(customStart: day);

  void setCustomEnd(DateTime day) => state = state.copyWith(customEnd: day);

  void setFormat(ExportFormat format) => state = state.copyWith(format: format);

  /// 파일에 빠질 기록을 먼저 보내 보고, 그래도 남은 수를 돌려준다.
  Future<int> sendUnsent() => _repo.sendUnsent(_request());

  /// 파일을 만들어 [share]에 넘기고, 끝나면 기기에서 지운다.
  ///
  /// [share]는 다른 앱에 넘겼는지를 돌려준다. 이 함수도 같은 값을 돌려준다. 만드는 동안
  /// 시트를 닫아 공유하지 않아도 파일은 지운다.
  Future<bool> export(Future<bool> Function(File file) share) async {
    final repo = _repo;
    final file =
        await repo.createFile(_request(), today: ref.read(todayProvider));
    var handedOver = false;
    try {
      return handedOver = await share(file);
    } finally {
      await repo.discardFile(mayBeReading: handedOver);
    }
  }

  RecordExportRequest _request() {
    final today = ref.read(todayProvider);
    final (start, end) = switch (state.period) {
      ExportPeriod.all => (null, null),
      ExportPeriod.last30Days => (_daysBefore(today, 29), today),
      ExportPeriod.custom => (state.customStart, state.customEnd),
    };
    // 같은 날의 줄이 화면의 새 순서로 나오게 한다.
    final order = [
      for (final pet in ref.read(petListViewModelProvider).valueOrNull ?? const [])
        pet.id,
    ];
    return RecordExportRequest(
      petIds: state.petIds.toList()
        ..sort((a, b) => order.indexOf(a).compareTo(order.indexOf(b))),
      items: state.items,
      format: state.format,
      start: start,
      end: end,
    );
  }

  static Set<T> _toggled<T>(Set<T> chosen, T value) => chosen.contains(value)
      ? chosen.difference({value})
      : {...chosen, value};

  static DateTime _daysBefore(DateTime day, int days) =>
      DateTime(day.year, day.month, day.day - days);
}

/// 새 하나의 한 항목의 첫 기록일. 기록이 없으면 null이다.
final firstRecordDayProvider = FutureProvider.autoDispose
    .family<DateTime?, ({String petId, ExportItem item})>(
  (ref, of) => ref
      .watch(recordExportRepositoryProvider)
      .firstRecordDay(of.petId, of.item),
);

final recordExportViewModelProvider = NotifierProvider.autoDispose
    .family<RecordExportViewModel, RecordExportState, RecordExportStart>(
  RecordExportViewModel.new,
);
