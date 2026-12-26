import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

import '../../../l10n/app_localizations.dart';
import '../../models/daily_record.dart';
import '../../models/meal.dart';
import '../../models/pet.dart';
import '../../models/weight_history.dart';
import '../../models/weight_record.dart';
import '../../providers/today_provider.dart';
import '../../services/analytics/record_input_log.dart';
import '../../theme/durations.dart';
import '../../view_models/daily_record/daily_note_view_model.dart';
import '../../view_models/food/meal_add_view_model.dart';
import '../../view_models/records/day_detail_view_model.dart';
import '../../view_models/records/weight_celebration_view_model.dart';
import '../../view_models/weight/weight_add_view_model.dart';
import '../../widgets/perch/perch.dart';
import 'food_sheet.dart';
import 'memo_sheet.dart';
import 'weight_sheet.dart';

/// 날짜 상세에서 한 날의 기록을 더하고 고치고 지우는 흐름. 시트를 열고, 저장하고,
/// 결과를 알린다.
class DayRecordActions {
  const DayRecordActions(
    this.context,
    this.ref, {
    required this.pet,
    required this.detail,
  });

  /// 상세가 닫혀도 남는 화면. 오늘 체중을 지우면 캘린더가 잠기며 상세가 사라진다.
  final BuildContext context;
  final WidgetRef ref;
  final Pet pet;
  final DayDetail detail;

  AppLocalizations get _l10n => AppLocalizations.of(context);

  String get _date => DateFormat.MMMd(_l10n.localeName).format(detail.day);

  static String _grams(double weight) => weight.toStringAsFixed(1);

  /// 지난 날의 체중을 더한다. 오늘 체중은 기록 탭의 흐름이 맡는다(축하가 이어진다).
  Future<void> addPastWeight() async {
    final start = detail.weights.startFor(detail.day);
    final later = start.basis == WeightStartBasis.none
        ? detail.weights.after(detail.day)
        : null;
    final weight = later?.weight ?? start.weight;
    final log =
        RecordInputLog.start(recordType: 'weight', entryPoint: 'record_tab');
    final input = await showWeightSheet(
      context,
      title: _l10n.dayDetail_weightTitle(_date),
      start: weight,
      startLabel: later != null
          ? _l10n.dayDetail_centerLater(_grams(weight))
          : switch (start.basis) {
              WeightStartBasis.sameDay =>
                _l10n.dayDetail_centerThatDay(_grams(weight)),
              WeightStartBasis.dayBefore =>
                _l10n.dayDetail_centerDayBefore(_grams(weight)),
              WeightStartBasis.earlier =>
                _l10n.weightSheet_centerLast(_grams(weight)),
              WeightStartBasis.none =>
                detail.weights.complete ? _l10n.weightSheet_first : null,
            },
      date: detail.day,
    );
    if (input == null) return;
    await _save(
      () => ref.read(weightAddViewModelProvider.notifier).saveRecord(
            WeightRecord(
              petId: pet.id,
              date: detail.day,
              weight: input.weight,
              recordedHour: input.time?.hour,
              recordedMinute: input.time?.minute,
            ),
          ),
      done: _l10n.dayDetail_added(_date),
      failed: _l10n.error_saveWeightFailed,
      log: log,
    );
  }

  Future<void> editWeight(WeightRecord record) async {
    final time = record.time;
    final input = await showWeightSheet(
      context,
      title: _l10n.dayDetail_editWeightTitle(_date),
      start: record.weight,
      startLabel: _l10n.dayDetail_centerOriginal(_grams(record.weight)),
      date: detail.day,
      time: time == null
          ? null
          : TimeOfDay(hour: time.hour, minute: time.minute),
      editing: true,
    );
    if (input == null) return;
    final picked = switch (input.time) {
      final t? => (hour: t.hour, minute: t.minute),
      null => null,
    };
    if (input.weight == record.weight && picked == time) return;
    await _save(
      () => ref
          .read(dayEditViewModelProvider.notifier)
          .editWeight(record, weight: input.weight, time: picked),
      done: _l10n.dayDetail_edited,
      failed: _l10n.error_saveWeightFailed,
    );
  }

  Future<void> deleteWeight(WeightRecord record) => _delete(
        title: record.isShelter
            ? _l10n.dayDetail_excludeConfirm
            : _l10n.dayDetail_deleteWeightConfirm(_date),
        message: record.isShelter ? _l10n.dayDetail_excludeMessage : null,
        action: record.isShelter ? _l10n.dayDetail_excludeAction : null,
        done: record.isShelter ? _l10n.dayDetail_excluded : null,
        delete: () =>
            ref.read(dayEditViewModelProvider.notifier).deleteWeight(record),
      );

  Future<void> addMeal(MealHistory history) async {
    final opened = ref.read(clockProvider)();
    final log =
        RecordInputLog.start(recordType: 'food', entryPoint: 'record_tab');
    final result = await showFoodSheet(
      context,
      title: _l10n.dayDetail_foodTitle(_date),
      history: history,
      date: detail.day,
      canSkip: false,
    );
    if (result is! FoodPicked) return;
    // 지난 날에 먹은 시각은 모른다. 오늘은 열어 둔 채 자정이 지났으면 연 시각이다.
    final now = ref.read(clockProvider)();
    final at = !detail.isToday
        ? null
        : DateUtils.isSameDay(now, detail.day)
            ? now
            : opened;
    final saved = await _save(
      () => ref.read(mealAddViewModelProvider.notifier).save(
            Meal(
              petId: pet.id,
              date: detail.day,
              hour: at?.hour,
              minute: at?.minute,
              foodId: result.foodId,
              foodName: result.foodName,
              grams: result.grams,
            ),
          ),
      done: _l10n.dayDetail_added(_date),
      failed: _l10n.error_saveFoodFailed,
      log: log,
    );
    if (saved) _finishCelebration();
  }

  Future<void> editMeal(Meal meal, MealHistory history) async {
    final result = await showFoodSheet(
      context,
      title: _l10n.dayDetail_editFoodTitle(_date),
      history: history,
      date: detail.day,
      editing: meal,
      canSkip: false,
    );
    if (result is! FoodPicked) return;
    if (result.foodId == meal.foodId &&
        result.foodName == meal.foodName &&
        result.grams == meal.grams) {
      return;
    }
    await _save(
      () => ref.read(dayEditViewModelProvider.notifier).editMeal(
            meal,
            foodId: result.foodId,
            foodName: result.foodName,
            grams: result.grams,
          ),
      done: _l10n.dayDetail_edited,
      failed: _l10n.error_saveFoodFailed,
    );
  }

  Future<void> deleteMeal(Meal meal) => _delete(
        title: _l10n.dayDetail_deleteFoodConfirm(_date),
        delete: () =>
            ref.read(dayEditViewModelProvider.notifier).deleteMeal(meal),
      );

  /// 기운과 메모를 적거나 고친다. 앵박사에게 묻겠다고 했으면 true.
  Future<bool> writeNote() async {
    final before = detail.record;
    final isNew = before.mood == null && before.memo == null;
    final result = await showMemoSheet(
      context,
      title: detail.isToday
          ? _l10n.memoSheet_title
          : _l10n.dayDetail_memoTitle(_date),
      breedKey: pet.breedKey,
      mood: before.mood,
      notes: before.memo,
      isToday: detail.isToday,
      canSkip: false,
    );
    if (result is! MemoWritten) return false;
    // 바꾼 항목만 보내야 다른 기기에서 적은 나머지를 덮지 않는다.
    final moodChanged = result.mood != before.mood;
    final notesChanged = result.notes != before.memo;
    if (moodChanged || notesChanged) {
      final saved = await _save(
        () => _saveNote(
          mood: moodChanged ? result.mood : null,
          clearMood: moodChanged && result.mood == null,
          notes: notesChanged ? result.notes : null,
          clearNotes: notesChanged && result.notes == null,
        ),
        done: isNew ? _l10n.dayDetail_added(_date) : _l10n.dayDetail_edited,
        failed: _l10n.error_saveMemoFailed,
      );
      if (!saved) return false;
      _finishCelebration();
    }
    return result.askAngbaksa;
  }

  /// 오늘의 사료나 메모를 여기서 적어도 기록 탭에서 다음 단계를 저장한 것과 같다.
  void _finishCelebration() {
    if (detail.isToday && context.mounted) {
      ref.read(weightCelebrationViewModelProvider.notifier).finish();
    }
  }

  /// 기운과 메모를 지운다. 출시된 앱이 적은 활동량은 남는다.
  Future<void> deleteNote() => _delete(
        title: _l10n.dayDetail_deleteMemoConfirm(_date),
        delete: () => _saveNote(
          clearMood: detail.record.mood != null,
          clearNotes: detail.record.memo != null,
        ),
      );

  Future<void> _saveNote({
    Mood? mood,
    String? notes,
    bool clearMood = false,
    bool clearNotes = false,
  }) =>
      ref.read(dailyNoteViewModelProvider.notifier).save(
            DailyNote(
              petId: pet.id,
              date: detail.day,
              editedAt: DateTime.now(),
              mood: mood,
              notes: notes,
              clearMood: clearMood,
              clearNotes: clearNotes,
            ),
          );

  Future<void> _delete({
    required String title,
    required Future<void> Function() delete,
    String? message,
    String? action,
    String? done,
  }) async {
    final confirmed = await showPerchConfirmDialog(
      context,
      title: title,
      message: message ?? _l10n.dayDetail_deleteMessage,
      confirmLabel: action ?? _l10n.dayDetail_deleteAction,
    );
    if (!confirmed || !context.mounted) return;
    await _save(
      delete,
      done: done ?? _l10n.dayDetail_deleted,
      failed: _l10n.dayDetail_changeFailed,
    );
  }

  Future<bool> _save(
    Future<void> Function() save, {
    required String done,
    required String failed,
    RecordInputLog? log,
  }) async {
    if (!context.mounted) return false;
    try {
      await save();
      log?.saved();
      if (context.mounted) PerchToast.show(context, done);
      return true;
    } catch (_) {
      if (context.mounted) {
        PerchToast.show(
          context,
          failed,
          duration: AppDurations.snackBarDisplay,
        );
      }
      return false;
    }
  }
}
