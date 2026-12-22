import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../models/daily_record.dart';
import '../../providers/repository_providers.dart';
import '../../providers/today_provider.dart';
import '../angbaksa/bird_today_view_model.dart';
import '../health_state/health_state_view_model.dart';
import '../records/records_calendar_view_model.dart';
import '../records/records_home_view_model.dart';
import '../weight/weight_detail_view_model.dart';

/// 하루의 기운과 메모 저장. 기기에 남으면 성공이고, 서버 전송은 Repository가 뒤에서 한다.
class DailyNoteViewModel extends AsyncNotifier<void> {
  @override
  Future<void> build() async {}

  Future<void> save(DailyNote note) async {
    state = const AsyncLoading<void>();
    try {
      await ref.read(dailyRecordRepositoryProvider).saveNote(note);
      ref.invalidate(recordsHomeViewModelProvider);
      ref.invalidate(monthRecordsProvider);
      ref.invalidate(weightDetailViewModelProvider);
      // 오늘 새로 고른 기운은 화면이 앞선 판정과 어긋난 것을 알아본다.
      if (note.clearMood ||
          (note.changesMood && note.date != ref.read(todayProvider))) {
        unawaited(
          ref.read(healthStateViewModelProvider.notifier).recordsChanged(),
        );
      }
      ref.invalidate(birdTodayViewModelProvider);
      state = const AsyncData(null);
    } catch (e, st) {
      state = AsyncError<void>(e, st);
      rethrow;
    }
  }
}

final dailyNoteViewModelProvider =
    AsyncNotifierProvider<DailyNoteViewModel, void>(DailyNoteViewModel.new);
