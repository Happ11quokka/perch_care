import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

import '../../../l10n/app_localizations.dart';
import '../../models/pet.dart';
import '../../models/shelter_reading.dart';
import '../../providers/pet_providers.dart';
import '../../theme/durations.dart';
import '../../theme/spacing.dart';
import '../../view_models/pet/breed_name.dart';
import '../../view_models/shelter/shelter_readings_view_model.dart';
import '../../widgets/perch/perch.dart';
import 'shelter_question_sheet.dart';
import 'shelter_step_layout.dart';

/// 쉼터 측정의 새를 묻고, 옮기고, 빼고, 다시 넣는 흐름. 시트를 열고, 저장하고, 결과를
/// 알린다.
///
/// [context]와 [ref]는 저장하는 동안 남아 있는 화면의 것이다.
class ShelterReadingFlow {
  const ShelterReadingFlow(this.context, this.ref);

  final BuildContext context;
  final WidgetRef ref;

  AppLocalizations get _l10n => AppLocalizations.of(context);
  ShelterReadingsViewModel get _viewModel =>
      ref.read(shelterReadingsViewModelProvider.notifier);
  List<Pet> get _pets =>
      ref.read(petListViewModelProvider).valueOrNull ?? const [];

  String _name(String petId) =>
      _pets.where((pet) => pet.id == petId).firstOrNull?.name ?? '';

  /// 어느 새였는지 묻는다 (H22).
  Future<void> ask(ShelterQuestion question) async {
    final answer = await showPerchBottomSheet<ShelterAnswer>(
      context,
      builder: (_) => ShelterQuestionSheet(question: question, pets: _pets),
    );
    if (answer == null) return;
    final petId = answer.petId;
    await _save(
      () => _viewModel.answer(answer.readingIds, petId),
      done: petId == null
          ? _l10n.dayDetail_excluded
          : _l10n.shelter_answered(_name(petId)),
    );
  }

  /// 새가 정해진 측정이나 뺀 측정의 메뉴 (S15).
  Future<void> change(ShelterReading reading) async {
    final petId = reading.petId;
    final chosen = await _menu(
      restore: reading.excluded,
      canMove: !reading.excluded && petId != null && canMoveFrom(petId),
    );
    if (chosen == null || !context.mounted) return;
    switch (chosen) {
      case ShelterReadingChange.restore:
        await _save(
          () async {
            await _viewModel.restore(reading);
            return true;
          },
          done: petId == null
              ? _l10n.shelter_restoredAsk
              : _l10n.shelter_restored,
        );
      case ShelterReadingChange.move:
        await move(reading.id, from: petId!);
      case ShelterReadingChange.exclude:
        final confirmed = await showPerchConfirmDialog(
          context,
          title: _l10n.dayDetail_excludeConfirm,
          message: _l10n.dayDetail_excludeMessage,
          confirmLabel: _l10n.dayDetail_excludeAction,
        );
        if (confirmed) {
          await _save(
            () => _viewModel.exclude(reading),
            done: _l10n.dayDetail_excluded,
          );
        }
    }
  }

  bool canMoveFrom(String petId) => _pets.any((pet) => pet.id != petId);

  /// 옮길 새를 고르고 옮긴다. 쉼터를 쓰지 않는 새도 고를 수 있다.
  Future<void> move(String readingId, {required String from}) async {
    final to = await showPerchBottomSheet<String>(
      context,
      builder: (context) => Consumer(
        builder: (context, ref, child) => PerchBottomSheet(
          title: _l10n.shelter_moveTitle,
          actions: [
            PerchButton.text(
              label: _l10n.common_cancel,
              onPressed: () => Navigator.of(context).pop(),
            ),
          ],
          child: Column(
            children: [
              for (final pet in _pets)
                if (pet.id != from)
                  ShelterRow(
                    title: pet.name,
                    subtitle: ref.watchBreedName(pet),
                    onTap: () => Navigator.of(context).pop(pet.id),
                  ),
            ],
          ),
        ),
      ),
    );
    if (to == null) return;
    await _save(
      () => _viewModel.move(readingId, from: from, to: to),
      done: _l10n.shelter_moved(_name(to)),
    );
  }

  Future<ShelterReadingChange?> _menu({
    required bool restore,
    required bool canMove,
  }) => showPerchBottomSheet<ShelterReadingChange>(
    context,
    builder: (context) {
      void pick(ShelterReadingChange? change) =>
          Navigator.of(context).pop(change);
      return PerchBottomSheet(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          spacing: AppSpacing.sm,
          children: [
            if (restore)
              PerchButton.secondary(
                label: _l10n.shelter_restore,
                onPressed: () => pick(ShelterReadingChange.restore),
              )
            else
              PerchButton.secondary(
                label: _l10n.dayDetail_exclude,
                destructive: true,
                onPressed: () => pick(ShelterReadingChange.exclude),
              ),
            if (canMove)
              PerchButton.secondary(
                label: _l10n.shelter_move,
                onPressed: () => pick(ShelterReadingChange.move),
              ),
            PerchButton.text(
              label: _l10n.common_cancel,
              onPressed: () => pick(null),
            ),
          ],
        ),
      );
    },
  );

  /// [save]가 false면 다른 기기에서 먼저 바꾼 측정이 있었다.
  Future<void> _save(
    Future<bool> Function() save, {
    required String done,
  }) async {
    if (!context.mounted) return;
    final l10n = _l10n;
    String message;
    try {
      message = await save() ? done : l10n.shelter_alreadyChanged;
    } catch (_) {
      message = l10n.shelter_changeFailed;
    }
    if (!context.mounted) return;
    PerchToast.show(
      context,
      message,
      // 읽고 나서 할 일이 있는 글은 더 오래 보인다.
      duration: message == done && done != l10n.shelter_restoredAsk
          ? AppDurations.toastDisplay
          : AppDurations.snackBarDisplay,
    );
  }
}

enum ShelterReadingChange { exclude, move, restore }

/// `오후 2:05`. 쉼터가 있는 곳의 시각이다.
String shelterTime(BuildContext context, int hour, int minute) =>
    MaterialLocalizations.of(
      context,
    ).formatTimeOfDay(TimeOfDay(hour: hour, minute: minute));

/// 물어볼 측정을 한 줄로. 하나면 `오후 2:05 · 52.4g`, 여럿이면 `오늘 · 4번 쟀어요`.
String shelterQuestionText(BuildContext context, ShelterQuestion question) {
  final l10n = AppLocalizations.of(context);
  final isToday = DateUtils.isSameDay(question.date, DateTime.now());
  final date = DateFormat.MMMd(l10n.localeName).format(question.date);
  final readings = question.readings;
  if (readings.length > 1) {
    return l10n.shelter_askCount(
      isToday ? l10n.shelter_today : date,
      readings.length,
    );
  }
  final time = shelterTime(context, readings.first.hour, readings.first.minute);
  return [
    isToday ? time : '$date $time',
    shelterGrams(readings.first.weight),
  ].join(' · ');
}

String shelterGrams(double weight) => '${weight.toStringAsFixed(1)}g';
