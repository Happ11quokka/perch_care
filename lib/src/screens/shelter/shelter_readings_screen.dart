import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

import '../../../l10n/app_localizations.dart';
import '../../models/shelter_reading.dart';
import '../../providers/pet_providers.dart';
import '../../router/navigation_extensions.dart';
import '../../router/routes/shelter_routes.dart';
import '../../theme/colors.dart';
import '../../theme/spacing.dart';
import '../../theme/typography.dart';
import '../../view_models/shelter/shelter_readings_view_model.dart';
import 'shelter_reading_flow.dart';
import 'shelter_reading_rows.dart';
import 'shelter_step_layout.dart';

/// 쉼터 하나가 잰 값 모두. 위에는 누구였는지 물어볼 것, 아래에는 날짜별 측정이 있다.
/// 뺀 측정도 남아 있어 여기에서 다시 넣는다.
class ShelterReadingsScreen extends ConsumerStatefulWidget {
  const ShelterReadingsScreen({super.key, required this.shelterId});

  final String shelterId;

  @override
  ConsumerState<ShelterReadingsScreen> createState() =>
      _ShelterReadingsScreenState();
}

class _ShelterReadingsScreenState extends ConsumerState<ShelterReadingsScreen> {
  @override
  void initState() {
    super.initState();
    // 알림을 눌러 왔을 수 있으니 받아 둔 것이 있어도 새로 읽는다.
    Future.microtask(() {
      if (!mounted) return;
      ref.invalidate(shelterQuestionsProvider);
      ref.invalidate(shelterReadingsProvider);
    });
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final flow = ShelterReadingFlow(context, ref);
    final names = {
      for (final pet in ref.watch(petListViewModelProvider).valueOrNull ?? [])
        pet.id: pet.name,
    };
    final questions = [
      for (final question
          in ref.watch(shelterQuestionsProvider).valueOrNull ??
              const <ShelterQuestion>[])
        if (question.shelterId == widget.shelterId) question,
    ];
    final all = ref.watch(shelterReadingsProvider);
    final days = <DateTime, List<ShelterReading>>{};
    for (final reading in all.valueOrNull ?? const <ShelterReading>[]) {
      // 아직 모르는 값은 위에서 묻는다.
      final undecided = reading.petId == null && !reading.excluded;
      if (reading.shelterId != widget.shelterId || undecided) continue;
      (days[reading.date] ??= []).add(reading);
    }

    Widget heading(String text) => Padding(
      padding: const EdgeInsets.only(bottom: AppSpacing.sm),
      child: Semantics(
        header: true,
        child: Text(
          text,
          style: PerchText.titleS.copyWith(color: AppColors.textPrimary),
        ),
      ),
    );

    final sections = [
      if (questions.isNotEmpty)
        () => [
          heading(l10n.shelter_askTitle),
          ShelterRows(
            children: [
              for (final question in questions)
                ShelterRow(
                  title: shelterQuestionText(context, question),
                  onTap: () => flow.ask(question),
                ),
            ],
          ),
        ],
      for (final MapEntry(key: day, value: readings) in days.entries)
        () => [
          heading(DateFormat.MMMEd(l10n.localeName).format(day)),
          ShelterRows(
            children: [
              for (final reading in readings)
                ShelterReadingRow(
                  reading: reading,
                  label: reading.petId == null
                      ? l10n.shelter_noneOfBirds
                      : names[reading.petId],
                  onMore: () => flow.change(reading),
                ),
            ],
          ),
        ],
      if (questions.isEmpty && days.isEmpty)
        () => [ShelterReadingsPending(readings: all)],
    ];

    return Scaffold(
      backgroundColor: AppColors.surfacePage,
      body: SafeArea(
        child: Column(
          children: [
            ShelterHeader(
              title: l10n.shelter_readings,
              onBack: () => context.popOrGo(shelterDevicePath(widget.shelterId)),
            ),
            Expanded(
              // 새가 자주 드나들면 한 달에 수백 줄이다. 보이는 날만 그린다.
              child: ListView.builder(
                padding: const EdgeInsets.symmetric(
                  horizontal: AppSpacing.lg,
                  vertical: AppSpacing.md,
                ),
                itemCount: sections.length,
                itemBuilder: (_, i) => Padding(
                  padding: const EdgeInsets.only(bottom: AppSpacing.xl),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: sections[i](),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
