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

  Future<void> _send(
    Future<void> Function(BirdProfileViewModel bird) send,
  ) async {
    setState(() => _saving = true);
    try {
      await send(ref.read(birdProfileViewModelProvider(widget.petId).notifier));
      if (mounted) Navigator.of(context).pop(true);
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
          const Divider(height: 1, thickness: 1, color: AppColors.surfaceDivider),
          PerchButton.secondary(
            label: l10n.care_vetVisit,
            onPressed:
                _saving ? null : () => _send((bird) => bird.markVetVisit(today)),
          ),
          Text(l10n.care_vetVisitNote, style: caption),
        ],
      ),
    );
  }
}
