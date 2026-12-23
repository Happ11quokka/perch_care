import 'package:flutter/material.dart';

import '../../../l10n/app_localizations.dart';
import '../../models/pet.dart';
import '../../theme/colors.dart';
import '../../theme/spacing.dart';
import '../../theme/typography.dart';
import '../../view_models/angbaksa/greeting.dart';
import '../../widgets/perch/perch.dart';
import '../records/health_text.dart';
import '../shelter/shelter_reading_flow.dart';

/// 함께 부르는 이름: `콩이 · 보리`.
String birdNames(List<Pet> birds) => birds.map((b) => b.name).join(' · ');

/// 먼저 말 걸기 카드. [greeting]이 null이면 기록을 확인하는 동안의 빈 카드다.
class GreetingCard extends StatelessWidget {
  const GreetingCard({
    super.key,
    required this.greeting,
    required this.onAction,
  });

  final Greeting? greeting;

  /// null이면 버튼을 보여 주지 않는다.
  final VoidCallback? onAction;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final greeting = this.greeting;
    if (greeting == null) {
      return const PerchCard(
        child: Align(
          alignment: AlignmentDirectional.topStart,
          child: _Face(),
        ),
      );
    }

    final status = _status(l10n, greeting);
    return PerchCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        spacing: AppSpacing.md,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            spacing: AppSpacing.md,
            children: [
              const _Face(),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  spacing: AppSpacing.xs,
                  children: [
                    Text(
                      _message(context, greeting),
                      style: PerchText.bodyS
                          .copyWith(color: AppColors.textPrimary),
                    ),
                    if (status != null)
                      Text(
                        status,
                        style: PerchText.bodyS
                            .copyWith(color: AppColors.textPrimary),
                      ),
                    if (_comparesRecords(greeting))
                      Text(
                        l10n.health_notDiagnosis,
                        style: PerchText.caption
                            .copyWith(color: AppColors.textSecondary),
                      ),
                  ],
                ),
              ),
            ],
          ),
          if (onAction != null)
            IntrinsicWidth(
              child: PerchButton(
                label: _actionLabel(l10n, greeting),
                size: PerchButtonSize.medium,
                onPressed: onAction,
              ),
            ),
        ],
      ),
    );
  }

  /// 화면에 평소와 비교한 말이 나왔는지. 오늘 안 쟀으면 "평소와 비슷해요"는 안 나온다.
  static bool _comparesRecords(Greeting g) =>
      g.topic.isComparison &&
      (g.weighedToday || g.topic != GreetingTopic.usual);

  static String _message(BuildContext context, Greeting g) {
    final l10n = AppLocalizations.of(context);
    final name = birdNames(g.birds);
    if (!g.weighedToday) {
      return switch (g.topic) {
        GreetingTopic.noBird => l10n.records_noBird,
        GreetingTopic.noEnergy => l10n.angbaksa_noEnergyAsk(name),
        GreetingTopic.weightLoss ||
        GreetingTopic.weightGain ||
        GreetingTopic.reweigh =>
          l10n.angbaksa_lastWeightDiffers(name),
        GreetingTopic.otherChange => l10n.angbaksa_lastRecordsDiffer(name),
        GreetingTopic.noWeight => l10n.angbaksa_firstWeight(name),
        _ => l10n.angbaksa_notWeighed(name),
      };
    }
    final trend = g.trend;
    final weight = g.weight?.toStringAsFixed(1);
    return switch (g.topic) {
      GreetingTopic.noEnergy => l10n.angbaksa_noEnergyAsk(name),
      GreetingTopic.reweigh => l10n.angbaksa_reweigh(name, weight!),
      GreetingTopic.weightLoss when trend != null => l10n.angbaksa_weightLess(
          name,
          trend.days,
          trend.grams.abs().toStringAsFixed(1),
        ),
      GreetingTopic.weightGain when trend != null => l10n.angbaksa_weightMore(
          name,
          trend.days,
          trend.grams.toStringAsFixed(1),
        ),
      GreetingTopic.weightLoss ||
      GreetingTopic.weightGain =>
        l10n.angbaksa_weightDiffers(name),
      GreetingTopic.otherChange => l10n.angbaksa_recordsDiffer(name),
      GreetingTopic.shelterWeighed => l10n.angbaksa_shelterWeighed(
          shelterTime(
            context,
            g.shelterRecord!.recordedHour!,
            g.shelterRecord!.recordedMinute!,
          ),
          name,
          weight!,
        ),
      // 두 마리면 체중을 하나로 말할 수 없다.
      _ => weight == null
          ? l10n.angbaksa_bothWeighed(name)
          : l10n.angbaksa_weighedToday(name, weight),
    };
  }

  /// 덧붙이는 말. 살펴볼 것이 있으면 오늘 안 쟀어도 무엇을 할지 말한다.
  static String? _status(AppLocalizations l10n, Greeting g) {
    if (g.health case final health? when g.topic != GreetingTopic.noEnergy) {
      return healthAdvice(l10n, health);
    }
    if (!g.weighedToday) return null;
    return switch (g.topic) {
      GreetingTopic.growing => l10n.health_trackingOnly,
      GreetingTopic.fewRecords => l10n.health_needRecords(g.recordsNeeded),
      GreetingTopic.usual => l10n.health_stable,
      _ => null,
    };
  }

  static String _actionLabel(AppLocalizations l10n, Greeting g) =>
      switch (g.action) {
        GreetingAction.register => l10n.a11y_addBird,
        GreetingAction.recordWeight =>
          g.weighedToday ? l10n.angbaksa_weighAgain : l10n.angbaksa_goRecord,
        GreetingAction.continueRecord => l10n.angbaksa_continueRecord,
        GreetingAction.viewRecords => l10n.angbaksa_viewRecords,
        GreetingAction.ask => l10n.angbaksa_lookTogether,
      };
}

class _Face extends StatelessWidget {
  const _Face();

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 24,
      height: 24,
      alignment: Alignment.center,
      decoration: const BoxDecoration(
        shape: BoxShape.circle,
        color: AppColors.textSecondary,
      ),
      child: const PerchIcon(
        PerchIconData.angbaksaFace,
        color: AppColors.white,
      ),
    );
  }
}
