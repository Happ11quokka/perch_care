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
  });

  final DateTime today;

  /// 그달 1일.
  final DateTime month;
  final DateTime selected;

  bool get hasNextMonth => month.isBefore(DateTime(today.year, today.month));
}

/// 달과 날짜를 고른다. 새를 바꿔도 보던 달과 날짜는 그대로다. 날짜가 바뀌거나
/// 캘린더가 잠기고 열리면 오늘로 돌아간다.
class RecordsCalendarViewModel extends AutoDisposeNotifier<CalendarView> {
  @override
  CalendarView build() {
    ref.watch(calendarUnlockedProvider.select((open) => open == false));
    final today = ref.watch(todayProvider);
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

  /// 미래 날짜는 고르지 않는다.
  void select(DateTime day) {
    if (day.isAfter(state.today)) return;
    state = CalendarView(
      today: state.today,
      month: state.month,
      selected: day,
    );
  }
}

final recordsCalendarViewModelProvider =
    AutoDisposeNotifierProvider<RecordsCalendarViewModel, CalendarView>(
  RecordsCalendarViewModel.new,
);

typedef PetMonth = ({String petId, DateTime month});

/// 한 달의 사료, 기운, 메모. 이 기록들을 저장하면 무효화한다.
///
/// 받은 달은 기억해 두고, 실패한 달은 다시 볼 때 새로 받는다.
final monthRecordsProvider = FutureProvider.autoDispose
    .family<Map<DateTime, DayRecord>, PetMonth>((ref, key) async {
  final days = await ref
      .watch(calendarRepositoryProvider)
      .fetchMonth(petId: key.petId, month: key.month);
  ref.keepAlive();
  return days;
});
