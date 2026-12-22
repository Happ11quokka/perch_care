import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../l10n/app_localizations.dart';
import '../../router/app_tab.dart';
import '../../router/navigation_extensions.dart';
import '../../router/routes/shelter_routes.dart';
import '../../theme/colors.dart';
import '../../theme/spacing.dart';
import '../../theme/typography.dart';
import '../../widgets/perch/perch.dart';
import 'shelter_step_layout.dart';

/// Lopi 쉼터 소개 (Figma D0).
///
/// 디자인의 "Lopi 쉼터 알아보기"는 판매 페이지가 생기면 넣는다.
class ShelterIntroScreen extends StatelessWidget {
  const ShelterIntroScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return Scaffold(
      backgroundColor: AppColors.surfacePage,
      body: SafeArea(
        child: ShelterStepLayout(
          onBack: () => context.popOrGo(AppTab.profile.path),
          centered: true,
          actions: [
            PerchButton(
              label: l10n.shelter_introConnect,
              onPressed: () => context.pushNamed(ShelterRouteNames.connect),
            ),
          ],
          children: [
            ShelterImage.withBird.build(width: 200),
            ShelterStepTitle(l10n.shelter_introTitle, centered: true),
            Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              spacing: AppSpacing.md,
              children: [
                for (final line in [
                  l10n.shelter_introHandsFree,
                  l10n.shelter_introManyBirds,
                  l10n.shelter_introCarry,
                ])
                  Text(
                    line,
                    style: PerchText.body.copyWith(
                      color: AppColors.textSecondary,
                    ),
                  ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
