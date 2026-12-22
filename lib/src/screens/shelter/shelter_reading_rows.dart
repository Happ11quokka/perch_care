import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../l10n/app_localizations.dart';
import '../../models/shelter_reading.dart';
import '../../theme/colors.dart';
import '../../theme/spacing.dart';
import '../../theme/typography.dart';
import '../../view_models/shelter/shelter_readings_view_model.dart';
import '../../widgets/perch/perch.dart';
import 'shelter_reading_flow.dart';
import 'shelter_step_layout.dart';

/// 측정 하나: 무게, 시각, 덧붙이는 말. 뺀 측정은 흐리게 보이고 뺐다고 적는다.
class ShelterReadingRow extends StatelessWidget {
  const ShelterReadingRow({
    super.key,
    required this.reading,
    this.label,
    required this.onMore,
  });

  final ShelterReading reading;
  final String? label;
  final VoidCallback onMore;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final weight = shelterGrams(reading.weight);
    final caption = [
      shelterTime(context, reading.hour, reading.minute),
      ?label,
      if (reading.excluded) l10n.shelter_excludedLabel,
    ].join(' · ');
    return ConstrainedBox(
      constraints: const BoxConstraints(minHeight: 56),
      child: Row(
        children: [
          Expanded(
            child: MergeSemantics(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    weight,
                    style: PerchText.titleS.copyWith(
                      color: reading.excluded
                          ? AppColors.textSecondary
                          : AppColors.textPrimary,
                      decoration: reading.excluded
                          ? TextDecoration.lineThrough
                          : null,
                    ),
                  ),
                  ShelterStepNote(caption),
                ],
              ),
            ),
          ),
          Semantics(
            container: true,
            button: true,
            label: l10n.dayDetail_more('$weight, $caption'),
            child: InkWell(
              onTap: onMore,
              child: const SizedBox.square(
                dimension: 44,
                child: Align(
                  alignment: Alignment.centerRight,
                  child: PerchIcon(
                    PerchIconData.more,
                    color: AppColors.textSecondary,
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// 보여 줄 측정이 없을 때: 읽는 중, 읽지 못함, 정말 없음.
class ShelterReadingsPending extends ConsumerWidget {
  const ShelterReadingsPending({super.key, required this.readings});

  final AsyncValue<List<ShelterReading>> readings;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    if (readings.isLoading) return const Center(child: SearchingDots());
    if (!readings.hasError) return ShelterStepNote(l10n.shelter_readingsEmpty);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: AppSpacing.md,
      children: [
        ShelterStepNote(l10n.shelter_readingsFailed),
        PerchButton.secondary(
          label: l10n.hc_retry,
          onPressed: () => ref.invalidate(shelterReadingsProvider),
        ),
      ],
    );
  }
}
