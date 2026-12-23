import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../models/day_record.dart';
import '../../providers/repository_providers.dart';
import '../../providers/today_provider.dart';
import '../pet/active_pet_view_model.dart';
import 'records_home_view_model.dart';

/// 보고 있는 새의 캘린더가 열렸는지. 기록을 읽기 전이면 null.
///
/// 기기의 오늘 날짜로 된 체중이 있으면 열린다. 아직 못 보낸 기록과 쉼터가 잰 값도
/// 센다. 화면의 규칙일 뿐이고 서버는 조회를 막지 않는다.
final calendarUnlockedProvider = Provider.autoDispose<bool?>((ref) {
  final petId = ref.watch(
    activePetViewModelProvider.select((pet) => pet.valueOrNull?.id),
  );
  final home = ref.watch(recordsHomeViewModelProvider).valueOrNull;
  if (home == null || petId == null || home.pet?.id != petId) return null;
  return home.weights.on(ref.watch(todayProvider)) != null;
});

/// 캘린더에서 보고 있는 달과 고른 날.
class CalendarView {
  const CalendarView({
    required this.today,
    required this.month,
    required this.selected,
    this.isOpen = false,
    this.graphPetId,
  });

  final DateTime today;

  /// 그달 1일.
  final DateTime month;
  final DateTime selected;

  /// [selected]의 상세를 펼쳤는지.
  final bool isOpen;

  /// 주간 요약 알림이 그래프를 펼친 새. 이 새의 상세는 오늘 체중이 없어도 잠기지 않는다.
  /// 상세를 접으면 null이 된다.
  final String? graphPetId;

  bool get hasNextMonth => month.isBefore(DateTime(today.year, today.month));
}

/// 달과 날짜를 고른다. 새를 바꿔도 보던 달과 날짜는 그대로다. 날짜가 바뀌거나
/// 캘린더가 잠기고 열리면 오늘로 돌아간다. 알림으로 연 그래프는 거기서 오늘 체중을 재도
/// 접히지 않는다.
class RecordsCalendarViewModel extends AutoDisposeNotifier<CalendarView> {
  @override
  CalendarView build() {
    final isLocked =
        ref.watch(calendarUnlockedProvider.select((open) => open == false));
    final today = ref.watch(todayProvider);
    final petId = activePetViewModelProvider.select((pet) => pet.valueOrNull?.id);
    ref.listen(petId, (_, _) => leaveGraph());

    final before = stateOrNull;
    if (!isLocked &&
        before?.today == today &&
        before?.graphPetId != null &&
        before?.graphPetId == ref.read(petId)) {
      return before!;
    }
    return CalendarView(
      today: today,
      month: DateTime(today.year, today.month),
      selected: today,
    );
  }

  void showPreviousMonth() => _showMonth(-1);

  void showNextMonth() {
    if (state.hasNextMonth) _showMonth(1);
  }

  void _showMonth(int by) => state = CalendarView(
        today: state.today,
        month: DateTime(state.month.year, state.month.month + by),
        selected: state.selected,
      );

  /// 미래 날짜는 고르지 않는다. 상세를 펼친 채로 다른 달의 날을 고르면 달도 따라간다.
  void select(DateTime day) => _select(day, isOpen: state.isOpen);

  /// [day]의 상세를 펼친다.
  void open(DateTime day) => _select(day, isOpen: true);

  void close() => _select(state.selected, isOpen: false);

  /// 알림이 말한 새의 오늘 상세를 펼친다. 체중과 사료 그래프가 거기에 있다.
  void openGraph(String petId) =>
      _select(state.today, isOpen: true, graphPetId: petId);

  /// 알림으로 연 그래프에서 나간다. 캘린더는 다시 잠긴다.
  void leaveGraph() {
    if (state.graphPetId != null) close();
  }

  void _select(DateTime day, {required bool isOpen, String? graphPetId}) {
    if (day.isAfter(state.today)) return;
    state = CalendarView(
      today: state.today,
      month: isOpen ? DateTime(day.year, day.month) : state.month,
      selected: day,
      isOpen: isOpen,
      graphPetId: isOpen ? graphPetId ?? state.graphPetId : null,
    );
  }
}

final recordsCalendarViewModelProvider =
    AutoDisposeNotifierProvider<RecordsCalendarViewModel, CalendarView>(
  RecordsCalendarViewModel.new,
);

typedef PetMonth = ({String petId, DateTime month});

/// 한 달의 사료, 기운, 메모. 이 기록들을 바꾸면 무효화한다.
///
/// 받은 적이 있는 달은 기억해 둔 것을 바로 보여 주고 뒤에서 새로 받는다. 못 받아도 보던
/// 것이 남는다. 받은 적이 없는데 실패하면 오류이고, 다시 볼 때 새로 받는다.
class MonthRecordsViewModel extends AutoDisposeFamilyAsyncNotifier<
    Map<DateTime, DayRecord>, PetMonth> {
  @override
  FutureOr<Map<DateTime, DayRecord>> build(PetMonth arg) {
    final cached = ref
        .watch(calendarRepositoryProvider)
        .cachedMonth(petId: arg.petId, month: arg.month);
    if (cached == null) return _fetchFirst();

    var disposed = false;
    ref.onDispose(() => disposed = true);
    ref.keepAlive();
    // build가 끝난 뒤에 시작해야 결과가 덮이지 않는다.
    unawaited(Future(() async {
      if (disposed) return;
      try {
        final days = await _fetch();
        if (!disposed) state = AsyncData(days);
      } catch (e) {
        if (kDebugMode) debugPrint('[MonthRecords] fetch failed: $e');
      }
    }));
    return cached;
  }

  Future<Map<DateTime, DayRecord>> _fetchFirst() async {
    final days = await _fetch();
    ref.keepAlive();
    return days;
  }

  Future<Map<DateTime, DayRecord>> _fetch() => ref
      .read(calendarRepositoryProvider)
      .fetchMonth(petId: arg.petId, month: arg.month);
}

final monthRecordsProvider = AsyncNotifierProvider.autoDispose
    .family<MonthRecordsViewModel, Map<DateTime, DayRecord>, PetMonth>(
  MonthRecordsViewModel.new,
);

/// 새의 ID마다, 처음부터 지금까지 하루에 먹은 양. 사료 기록을 바꾸면 무효화한다.
/// 값의 뜻은 `CalendarRepository.fetchFoodTotals`와 같다.
final foodTotalsProvider = FutureProvider.autoDispose
    .family<Map<DateTime, double?>, String>((ref, petId) async {
  final totals = await ref
      .watch(calendarRepositoryProvider)
      .fetchFoodTotals(petId: petId);
  ref.keepAlive();
  return totals;
});
