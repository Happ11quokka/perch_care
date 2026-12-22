import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:go_router/go_router.dart';

import '../../../l10n/app_localizations.dart';
import '../../models/pet.dart';
import '../../router/routes/bird_routes.dart';
import '../../router/routes/shelter_routes.dart';
import '../../theme/colors.dart';
import '../../theme/spacing.dart';
import '../../theme/typography.dart';
import '../../view_models/first_use/first_use_view_model.dart';
import '../../widgets/perch/perch.dart';

/// 첫 새를 등록한 뒤 쉼터가 있는지 묻는다 (Figma O11). 쉼터 기능이 켜졌을 때만 연다.
///
/// 저장하는 답이 아니라서 여기서 나가면 다시 묻지 않고 첫 체중으로 이어진다.
class ShelterQuestionScreen extends ConsumerWidget {
  const ShelterQuestionScreen({super.key, required this.bird});

  final Pet bird;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    void answer(void Function(BuildContext, Pet) next) {
      ref.read(firstUseViewModelProvider.notifier).birdRegistered();
      next(context, bird);
    }

    return Scaffold(
      backgroundColor: AppColors.surfacePage,
      body: SafeArea(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            SizedBox(
              height: 52,
              child: Padding(
                padding: const EdgeInsets.only(left: AppSpacing.xs),
                child: IconButton(
                  tooltip: l10n.a11y_goBack,
                  onPressed: () => context.pop(),
                  icon: const PerchIcon(PerchIconData.back),
                ),
              ),
            ),
            Expanded(
              child: Center(
                child: SingleChildScrollView(
                  padding: const EdgeInsets.all(AppSpacing.xl),
                  child: Column(
                    spacing: AppSpacing.lg,
                    children: [
                      SvgPicture.asset(
                        'assets/images/shelter_device.svg',
                        width: 160,
                        height: 252,
                        excludeFromSemantics: true,
                      ),
                      Semantics(
                        header: true,
                        child: Text(
                          l10n.shelterAsk_title,
                          textAlign: TextAlign.center,
                          style: PerchText.titleL
                              .copyWith(color: AppColors.textPrimary),
                        ),
                      ),
                      Text(
                        l10n.shelterAsk_body,
                        textAlign: TextAlign.center,
                        style: PerchText.body
                            .copyWith(color: AppColors.textSecondary),
                      ),
                    ],
                  ),
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(
                AppSpacing.xl,
                AppSpacing.sm,
                AppSpacing.xl,
                AppSpacing.xl,
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                spacing: AppSpacing.sm,
                children: [
                  PerchButton(
                    label: l10n.shelterAsk_yes,
                    onPressed: () => answer(connectFirstShelter),
                  ),
                  PerchButton.secondary(
                    label: l10n.shelterAsk_later,
                    onPressed: () => answer(openFirstWeight),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
