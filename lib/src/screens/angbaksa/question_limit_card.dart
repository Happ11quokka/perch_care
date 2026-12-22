import 'dart:async';

import 'package:flutter/material.dart';

import '../../../l10n/app_localizations.dart';
import '../../router/hospital_navigation.dart';
import '../../theme/colors.dart';
import '../../theme/spacing.dart';
import '../../theme/typography.dart';
import '../../widgets/perch/perch.dart';

/// 이번 달 질문을 다 썼을 때 (A7).
class QuestionLimitCard extends StatelessWidget {
  const QuestionLimitCard({
    super.key,
    required this.limit,
    required this.resetsAt,
    this.onViewRecords,
  });

  /// 한 달에 물을 수 있는 수.
  final int limit;
  final DateTime resetsAt;
  final VoidCallback? onViewRecords;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return PerchCard(
      child: Column(
        spacing: AppSpacing.md,
        children: [
          const PerchIcon(
            PerchIconData.limit,
            color: AppColors.textSecondary,
          ),
          Text(
            l10n.angbaksa_limitTitle(limit),
            textAlign: TextAlign.center,
            style: PerchText.titleL.copyWith(color: AppColors.textPrimary),
          ),
          Text(
            l10n.photo_limitBody(resetsAt),
            textAlign: TextAlign.center,
            style: PerchText.bodyS.copyWith(color: AppColors.textSecondary),
          ),
          PerchButton(
            label: l10n.angbaksa_findHospital,
            onPressed: () => unawaited(openHospitalSearch(context)),
          ),
          if (onViewRecords != null)
            PerchButton.text(
              label: l10n.angbaksa_viewRecords,
              onPressed: onViewRecords,
            ),
        ],
      ),
    );
  }
}
