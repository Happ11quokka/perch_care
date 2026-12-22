import 'package:flutter/material.dart';

import '../../../l10n/app_localizations.dart';
import '../../models/consultation.dart';
import '../../router/hospital_navigation.dart';
import '../../theme/colors.dart';
import '../../theme/radius.dart';
import '../../theme/spacing.dart';
import '../../theme/typography.dart';
import '../../widgets/perch/perch.dart';

/// 판단 카드 (Figma TriageCard). 단계와 이름은 서버가 정하고, 근거는 세 줄로 나눈다.
/// `AppFeature.judgmentCard`가 켜져 있을 때만 그린다.
class JudgmentCard extends StatelessWidget {
  const JudgmentCard({
    super.key,
    required this.judgment,
    required this.answer,
    required this.photo,
    required this.twoBirds,
    required this.onVisitSummary,
  });

  final Judgment judgment;

  /// 근거를 가져올 답.
  final ConsultationMessage answer;

  /// 그 질문에 붙인 사진 결과.
  final AttachedPhoto? photo;
  final bool twoBirds;

  /// null이면 요약을 볼 새가 없다.
  final VoidCallback? onVisitSummary;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final urgent = judgment.step == judgment.steps;
    final watching = judgment.step == 1;
    final (title, bar) = watching
        ? (AppColors.textPrimary, AppColors.textSecondary)
        : urgent
            ? (AppColors.statusDangerText, AppColors.statusDanger)
            : (AppColors.statusCaution, AppColors.statusCaution);
    final said = answer.ownerSaid.join(', ');
    final seen = photo?.lines.join(', ') ?? '';
    final recorded = [
      for (final bird in answer.recordsShow)
        '${twoBirds ? '${bird.name} ' : ''}${bird.lines.join(', ')}',
    ].join(' · ');
    final primary = PerchText.bodyS.copyWith(color: AppColors.textPrimary);

    return PerchCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: AppSpacing.md,
        children: [
          Row(
            spacing: AppSpacing.sm,
            children: [
              Expanded(
                child: Text(
                  judgment.title,
                  style: PerchText.titleS.copyWith(color: title),
                ),
              ),
              Row(
                mainAxisSize: MainAxisSize.min,
                spacing: AppSpacing.xs,
                children: [
                  for (var i = 0; i < judgment.steps; i++)
                    Container(
                      width: 16,
                      height: 4,
                      decoration: BoxDecoration(
                        color: i < judgment.step ? bar : AppColors.surfaceSunken,
                        borderRadius: AppRadius.radiusFull,
                      ),
                    ),
                ],
              ),
            ],
          ),
          if (said.isNotEmpty || seen.isNotEmpty || recorded.isNotEmpty)
            Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              spacing: AppSpacing.sm,
              children: [
                if (said.isNotEmpty)
                  Text(l10n.angbaksa_judgmentOwner(said), style: primary),
                if (seen.isNotEmpty)
                  Text(l10n.angbaksa_judgmentPhoto(seen), style: primary),
                if (recorded.isNotEmpty)
                  Text(
                    l10n.angbaksa_judgmentRecords(recorded),
                    style: PerchText.bodyS
                        .copyWith(color: AppColors.textSecondary),
                  ),
              ],
            ),
          if (!watching)
            Wrap(
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                // 글자만큼만 차지해 나란히 두고, 자리가 모자라면 아래로 내린다.
                IntrinsicWidth(
                  child: PerchButton.secondary(
                    label: l10n.angbaksa_nearbyHospital,
                    size: PerchButtonSize.small,
                    icon: const PerchIcon(PerchIconData.map, size: 20),
                    onPressed: () =>
                        openHospitalSearch(context, emergency: urgent),
                  ),
                ),
                if (onVisitSummary != null)
                  IntrinsicWidth(
                    child: PerchButton.text(
                      label: l10n.angbaksa_visitSummary,
                      onPressed: onVisitSummary,
                    ),
                  ),
              ],
            ),
        ],
      ),
    );
  }
}
