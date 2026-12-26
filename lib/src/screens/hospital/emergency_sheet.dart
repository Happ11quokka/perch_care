import 'dart:async';

import 'package:flutter/material.dart';

import '../../../l10n/app_localizations.dart';
import '../../router/hospital_navigation.dart';
import '../../services/analytics/button_tap.dart';
import '../../theme/colors.dart';
import '../../theme/large_text.dart';
import '../../theme/radius.dart';
import '../../theme/spacing.dart';
import '../../theme/typography.dart';
import '../../widgets/perch/perch.dart';
import '../../widgets/pressable_scale.dart';

/// 위급 안내 시트를 연다 (Figma S16). 찾기를 누르면 응급 필터를 켠 병원 목록으로 간다.
///
/// 서버, 위치, 질문 한도와 상관없이 열린다. 증상과 할 일은 서버 `judgment_signs`,
/// `first_aid`의 표와 같은 글이다(서버 테스트가 맞춘다). 문헌을 읽고 쓴 것이고 수의사
/// 검토(#47) 전이다. 보온과 먹이는 증상에 따라 달라 여기에는 적지 않는다.
Future<void> showEmergencySheet(BuildContext context) async {
  final find = await showPerchBottomSheet<bool>(
    context, keep: true,
    builder: (sheet) {
      final l10n = AppLocalizations.of(sheet);
      final findHospital = PerchButton(
        label: l10n.angbaksa_findHospital,
        icon: const PerchIcon(
          PerchIconData.map,
          color: AppColors.onBrandPrimary,
        ),
        onPressed: () => Navigator.pop(sheet, true),
      );
      // 글자가 크면 안내 글만으로 화면이 차서 버튼을 그 위에 둔다.
      final buttonFirst = usesTightText(sheet);
      return PerchBottomSheet(
        title: l10n.emergency_title,
        // 아래 목록이 길어도 어떻게 나가는지 늘 보이게 한다.
        pinnedAction: PerchButton.text(
          label: l10n.common_close,
          onPressed: () => Navigator.pop(sheet),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          spacing: AppSpacing.sm,
          children: [
            if (buttonFirst) ...[
              findHospital,
              const SizedBox(height: AppSpacing.xs),
            ],
            for (final text in [l10n.emergency_body, l10n.emergency_callBefore])
              Text(
                text,
                style:
                    PerchText.bodyS.copyWith(color: AppColors.textSecondary),
              ),
            // 증상 목록이 길어 병원 찾기를 그 위에 둔다.
            if (!buttonFirst) ...[
              const SizedBox(height: AppSpacing.xs),
              findHospital,
            ],
            const SizedBox(height: AppSpacing.sm),
            _Lines(
              title: l10n.emergency_signsTitle,
              lines: l10n.emergency_signs.split('\n'),
            ),
            Text(
              l10n.emergency_notListed,
              style: PerchText.bodyS.copyWith(color: AppColors.textPrimary),
            ),
            const SizedBox(height: AppSpacing.sm),
            _Lines(
              title: l10n.emergency_onTheWayTitle,
              lines: l10n.emergency_onTheWay.split('\n'),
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

class _Lines extends StatelessWidget {
  const _Lines({required this.title, required this.lines});

  final String title;
  final List<String> lines;

  @override
  Widget build(BuildContext context) {
    final style = PerchText.bodyS.copyWith(color: AppColors.textPrimary);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: AppSpacing.xs,
      children: [
        Semantics(
          header: true,
          child: Text(
            title,
            style: PerchText.label.copyWith(color: AppColors.textSecondary),
          ),
        ),
        for (final line in lines)
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            spacing: AppSpacing.sm,
            children: [
              ExcludeSemantics(child: Text('•', style: style)),
              Expanded(child: Text(line, style: style)),
            ],
          ),
      ],
    );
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
        onTap: () {
          logButtonTap(context, 'emergency_open');
          unawaited(showEmergencySheet(context));
        },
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
