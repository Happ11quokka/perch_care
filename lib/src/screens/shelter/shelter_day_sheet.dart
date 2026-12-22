import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../l10n/app_localizations.dart';
import '../../models/pet.dart';
import '../../theme/colors.dart';
import '../../theme/spacing.dart';
import '../../theme/typography.dart';
import '../../view_models/records/records_home_view_model.dart';
import '../../view_models/shelter/shelter_readings_view_model.dart';
import '../../widgets/perch/perch.dart';
import 'shelter_reading_flow.dart';
import 'shelter_reading_rows.dart';
import 'shelter_step_layout.dart';

enum ShelterDayAction { weighByHand, openDay }

/// 오늘 쉼터가 잰 값을 보고 빼거나 옮긴다 (Figma H21).
Future<ShelterDayAction?> showShelterDaySheet(BuildContext context, Pet pet) =>
    showPerchBottomSheet<ShelterDayAction>(
      context,
      builder: (_) => _ShelterDaySheet(pet: pet),
    );

class _ShelterDaySheet extends ConsumerStatefulWidget {
  const _ShelterDaySheet({required this.pet});

  final Pet pet;

  @override
  ConsumerState<_ShelterDaySheet> createState() => _ShelterDaySheetState();
}

class _ShelterDaySheetState extends ConsumerState<_ShelterDaySheet> {
  @override
  void initState() {
    super.initState();
    // 날짜 상세가 받아 둔 옛 목록일 수 있다.
    Future.microtask(() {
      if (mounted) ref.invalidate(shelterReadingsProvider);
    });
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final now = DateTime.now();
    final main = ref
        .watch(recordsHomeViewModelProvider)
        .valueOrNull
        ?.weights
        .on(now);
    final all = ref.watch(shelterReadingsProvider);
    final readings = [
      for (final reading in all.valueOrNull ?? const [])
        if (reading.petId == widget.pet.id &&
            DateUtils.isSameDay(reading.date, now))
          reading,
    ].reversed;

    return PerchBottomSheet(
      title: l10n.shelter_todayTitle(widget.pet.name),
      actions: [
        PerchButton.secondary(
          label: l10n.shelter_weighAgain,
          onPressed: () =>
              Navigator.of(context).pop(ShelterDayAction.weighByHand),
        ),
        PerchButton.text(
          label: l10n.shelter_openDay,
          onPressed: () => Navigator.of(context).pop(ShelterDayAction.openDay),
        ),
      ],
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: AppSpacing.md,
        children: [
          if (main != null)
            Wrap(
              spacing: AppSpacing.sm,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                Text(
                  shelterGrams(main.weight),
                  style: PerchText.displayNum.copyWith(
                    color: AppColors.textPrimary,
                  ),
                ),
                ShelterStepNote(
                  main.isShelter && main.hasTime
                      ? l10n.shelter_mainShelter(
                          shelterTime(
                            context,
                            main.recordedHour!,
                            main.recordedMinute!,
                          ),
                        )
                      : l10n.shelter_mainManual,
                ),
              ],
            ),
          if (readings.isNotEmpty)
            ShelterRows(
              sunken: true,
              children: [
                for (final reading in readings)
                  ShelterReadingRow(
                    reading: reading,
                    label: reading.id == main?.id
                        ? l10n.shelter_todayWeight
                        : null,
                    onMore: () =>
                        ShelterReadingFlow(context, ref).change(reading),
                  ),
              ],
            )
          else
            ShelterReadingsPending(readings: all),
        ],
      ),
    );
  }
}
