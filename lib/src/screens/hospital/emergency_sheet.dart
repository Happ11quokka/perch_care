import 'dart:async';

import 'package:flutter/material.dart';

import '../../../l10n/app_localizations.dart';
import '../../router/hospital_navigation.dart';
import '../../theme/colors.dart';
import '../../theme/radius.dart';
import '../../theme/spacing.dart';
import '../../theme/typography.dart';
import '../../widgets/perch/perch.dart';
import '../../widgets/pressable_scale.dart';

/// 위급 안내 시트를 연다 (Figma S16). 찾기를 누르면 응급 필터를 켠 병원 목록으로 간다.
///
/// 서버, 위치, 질문 한도와 상관없이 열린다. 증상과 처치는 수의사 검토(#47) 전이라 적지
/// 않는다.
Future<void> showEmergencySheet(BuildContext context) async {
  final find = await showPerchBottomSheet<bool>(
    context, keep: true,
    builder: (sheet) {
      final l10n = AppLocalizations.of(sheet);
      return PerchBottomSheet(
        title: l10n.emergency_title,
        actions: [
          PerchButton(
            label: l10n.angbaksa_findHospital,
            icon: const PerchIcon(
              PerchIconData.map,
              color: AppColors.onBrandPrimary,
            ),
            onPressed: () => Navigator.pop(sheet, true),
          ),
          PerchButton.text(
            label: l10n.common_close,
            onPressed: () => Navigator.pop(sheet),
          ),
        ],
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          spacing: AppSpacing.sm,
          children: [
            for (final text in [l10n.emergency_body, l10n.emergency_callBefore])
              Text(
                text,
                style:
                    PerchText.bodyS.copyWith(color: AppColors.textSecondary),
              ),
          ],
        ),
      );
    },
  );
  if (find == true && context.mounted) {
    await openHospitalSearch(context, emergency: true);
  }
}

/// 화면 머리 오른쪽의 "위급해요". 누르는 영역은 44다.
class EmergencyButton extends StatelessWidget {
  const EmergencyButton({super.key});

  @override
  Widget build(BuildContext context) {
    return Semantics(
      container: true,
      button: true,
      child: PressableScale(
        onTap: () => unawaited(showEmergencySheet(context)),
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: 44),
          child: Center(
            widthFactor: 1,
            heightFactor: 1,
            child: Container(
              constraints: const BoxConstraints(minHeight: 32),
              padding: const EdgeInsets.symmetric(
                horizontal: AppSpacing.md,
                vertical: AppSpacing.xs,
              ),
              decoration: const BoxDecoration(
                color: AppColors.surfaceCard,
                borderRadius: AppRadius.radiusFull,
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                spacing: AppSpacing.xs,
                children: [
                  const PerchIcon(
                    PerchIconData.emergency,
                    color: AppColors.statusDanger,
                  ),
                  Text(
                    AppLocalizations.of(context).emergency_button,
                    style: PerchText.label
                        .copyWith(color: AppColors.statusDangerText),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
