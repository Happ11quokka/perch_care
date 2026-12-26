import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

import '../../../l10n/app_localizations.dart';
import '../../models/health_state.dart';
import '../../providers/today_provider.dart';
import '../../theme/colors.dart';
import '../../theme/durations.dart';
import '../../theme/spacing.dart';
import '../../theme/typography.dart';
import '../../view_models/angbaksa/bird_today_view_model.dart';
import '../../view_models/pet/bird_profile_view_model.dart';
import '../../widgets/bird_date_picker_sheet.dart';
import '../../widgets/perch/perch.dart';
import 'bird_page.dart';

String careName(AppLocalizations l10n, CareState? state) => switch (state) {
      CareState.weaning => l10n.care_weaning,
      CareState.laying => l10n.care_laying,
      CareState.plannedLoss => l10n.care_plannedLoss,
      null => l10n.care_none,
    };

/// 켜 둔 지 오래된 상태에 묻는 말. 물을 것이 없으면 null이다.
String? careEndedQuestion(AppLocalizations l10n, HealthState? health) =>
    health?.asksIfCareEnded != true
        ? null
        : switch (health!.care?.state) {
            CareState.weaning => l10n.care_weaningEnded,
            CareState.laying => l10n.care_layingEnded,
            _ => null,
          };

/// 새의 상태(이유 중, 산란기, 정한 감량)나 진료받은 것을 표시하는 시트.
///
/// Figma에 없어 있는 부품만으로 만들었다. 새 프로필과 체중 알림에서 연다.
Future<void> showCareSheet(BuildContext context, String petId) async {
  final saved = await showPerchBottomSheet<bool>(
    context,
    builder: (_) => _CareSheet(petId),
  );
  if (saved == true && context.mounted) {
    PerchToast.show(context, AppLocalizations.of(context).care_saved);
  }
}

class _CareSheet extends ConsumerStatefulWidget {
  const _CareSheet(this.petId);

  final String petId;

  @override
  ConsumerState<_CareSheet> createState() => _CareSheetState();
}

class _CareSheetState extends ConsumerState<_CareSheet> {
  /// 고른 상태. 아직 고르지 않았으면 null이고, `state`가 null이면 "없음"이다.
  ({CareState? state})? _choice;
  DateTime? _date;
  bool _saving = false;

  /// [done]이 있으면 시트를 닫지 않고 그 말을 띄운다. 바로 되돌릴 수 있게 한다.
  Future<void> _send(
    Future<void> Function(BirdProfileViewModel bird) send, {
    String? done,
  }) async {
    setState(() => _saving = true);
    try {
      await send(ref.read(birdProfileViewModelProvider(widget.petId).notifier));
      if (!mounted) return;
      if (done == null) {
        Navigator.of(context).pop(true);
        return;
      }
      PerchToast.show(context, done);
      setState(() {
        _saving = false;
        _choice = null;
        _date = null;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() => _saving = false);
      PerchToast.show(
        context,
        AppLocalizations.of(context).care_failed,
        duration: AppDurations.snackBarDisplay,
      );
    }
  }

  /// 무엇이 바뀌는지 보여 주고 되묻는다.
  Future<void> _markVisit(String effect) async {
    final l10n = AppLocalizations.of(context);
    final yes = await showPerchConfirmDialog(
      context,
      title: l10n.care_confirmTitle,
      message: effect,
      confirmLabel: l10n.care_confirm,
      destructive: false,
    );
    if (!yes || !mounted) return;
    await _send(
      (bird) => bird.markVetVisit(ref.read(todayProvider)),
      done: l10n.care_saved,
    );
  }

  Future<void> _pickDate(String title, DateTime first, DateTime current) async {
    final today = ref.read(todayProvider);
    final picked = await showBirdDatePicker(
      context,
      title: title,
      first: first,
      last: today,
      initial: (year: current.year, month: current.month, day: current.day),
    );
    if (picked == null || !mounted) return;
    setState(() => _date = DateTime(picked.year, picked.month, picked.day!));
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final today = ref.watch(todayProvider);
    final health = ref
        .watch(birdTodayViewModelProvider(widget.petId))
        .valueOrNull
        ?.health;
    final now = health?.care;
    final choice = _choice ??
        (health != null && health.isReceived ? (state: now?.state) : null);
    final same = choice != null && choice.state == now?.state;
    final date = _date ?? (same && now != null ? now.since : today);
    final ending = choice?.state == null && now != null;
    final changed = choice != null &&
        (!same || (now != null && !DateUtils.isSameDay(date, now.since)));
    final dateLabel = ending ? l10n.care_endDate : l10n.care_startDate;
    final note = switch (choice?.state) {
      CareState.weaning => l10n.care_weaningNote,
      CareState.laying => l10n.care_layingNote,
      CareState.plannedLoss => l10n.care_plannedLossNote,
      null => null,
    };
    // 무엇이 바뀌는지 모르면(연결이 없으면) 표시하지 않는다.
    final received = health != null && health.isReceived;
    final effect = !received || !health.visitResetsUsual
        ? l10n.care_vetVisitNote
        : now?.state == CareState.laying
            ? l10n.care_vetVisitLaying
            : l10n.care_vetVisitResets;
    final visitedToday = received &&
        health.vetVisits.any((day) => DateUtils.isSameDay(day, today));
    final caption = PerchText.caption.copyWith(color: AppColors.textSecondary);

    return PerchBottomSheet(
      title: l10n.care_title,
      actions: [
        PerchButton(
          label: l10n.common_save,
          onPressed: _saving || !changed
              ? null
              : () => _send((bird) => bird.setCare(choice.state, date)),
        ),
      ],
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: AppSpacing.sm,
        children: [
          Wrap(
            spacing: AppSpacing.sm,
            children: [
              for (final state in [null, ...CareState.values])
                PerchChip(
                  label: careName(l10n, state),
                  selected: choice != null && choice.state == state,
                  onSheet: true,
                  onTap: () => setState(() {
                    _choice = (state: state);
                    _date = null;
                  }),
                ),
            ],
          ),
          if (note != null) Text(note, style: caption),
          if (choice?.state != null || ending)
            Align(
              alignment: AlignmentDirectional.centerStart,
              child: InlineAction(
                label: '$dateLabel · '
                    '${DateFormat.yMMMMd(l10n.localeName).format(date)}',
                onTap: () => _pickDate(
                  dateLabel,
                  ending ? now.since : DateTime(today.year - 1, today.month, today.day),
                  date,
                ),
              ),
            ),
          if (now != null)
            Align(
              alignment: AlignmentDirectional.centerStart,
              child: InlineAction(
                label: l10n.care_wrong,
                onTap: _saving
                    ? null
                    : () => _send(
                          (bird) => bird.forgetCare(),
                          done: l10n.care_undone,
                        ),
              ),
            ),
          const Divider(height: 1, thickness: 1, color: AppColors.surfaceDivider),
          // 다녀온 날에 다시 재서 알림이 나왔으면 그 체중으로 다시 표시할 수 있다.
          if (!visitedToday || health.visitResetsUsual) ...[
            PerchButton.secondary(
              label: health?.notice == HealthNotice.bigDropHeld
                  ? l10n.care_usualNow
                  : l10n.care_vetVisit,
              onPressed:
                  _saving || !received ? null : () => _markVisit(effect),
            ),
            Text(effect, style: caption),
          ],
          if (received) ...[
            for (final past in health.endedCare)
              _Mark(
                '${careName(l10n, past.state)} · '
                '${DateFormat.MMMd(l10n.localeName).format(past.since)} – '
                '${DateFormat.MMMd(l10n.localeName).format(past.until)}',
                onUndo: _saving
                    ? null
                    : () => _send(
                          (bird) => bird.forgetCare(since: past.since),
                          done: l10n.care_undone,
                        ),
              ),
            for (final day in health.vetVisits)
              _Mark(
                l10n.care_marked(DateFormat.yMMMd(l10n.localeName).format(day)),
                onUndo: _saving
                    ? null
                    : () => _send(
                          (bird) => bird.forgetVetVisit(day),
                          done: l10n.care_undone,
                        ),
              ),
          ],
        ],
      ),
    );
  }
}

/// 지난 표시와 되돌리기. 잘못 누른 것을 나중에도 거둘 수 있다.
class _Mark extends StatelessWidget {
  const _Mark(this.label, {required this.onUndo});

  final String label;
  final VoidCallback? onUndo;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return Wrap(
      crossAxisAlignment: WrapCrossAlignment.center,
      spacing: AppSpacing.md,
      children: [
        Text(
          label,
          style: PerchText.bodyS.copyWith(color: AppColors.textPrimary),
        ),
        InlineAction(label: l10n.care_undo, onTap: onUndo),
      ],
    );
  }
}
