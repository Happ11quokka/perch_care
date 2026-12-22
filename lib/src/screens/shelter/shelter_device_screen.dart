import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../l10n/app_localizations.dart';
import '../../providers/pet_providers.dart';
import '../../providers/service_providers.dart';
import '../../router/app_tab.dart';
import '../../router/navigation_extensions.dart';
import '../../services/shelter/virtual_shelter.dart';
import '../../theme/colors.dart';
import '../../theme/spacing.dart';
import '../../theme/typography.dart';
import '../../view_models/shelter/shelters_view_model.dart';
import '../../widgets/perch/perch.dart';
import 'shelter_step_layout.dart';
import 'virtual_shelter_panel.dart';

/// 쉼터 하나 (Figma D10의 머리와 첫 카드).
///
/// 자리: 새 바꾸기, 영점, 배터리와 연결 상태, 연결 해제, 기기 정보(#43).
class ShelterDeviceScreen extends ConsumerWidget {
  const ShelterDeviceScreen({super.key, required this.shelterId});

  final String shelterId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final shelters = ref.watch(sheltersViewModelProvider);
    final shelter = shelters.valueOrNull
        ?.where((shelter) => shelter.id == shelterId)
        .firstOrNull;
    final names = {
      for (final pet in ref.watch(petListViewModelProvider).valueOrNull ?? [])
        pet.id: pet.name,
    };
    final link = ref.watch(shelterLinkProvider);

    return Scaffold(
      backgroundColor: AppColors.surfacePage,
      body: SafeArea(
        child: ShelterStepLayout(
          onBack: () => context.popOrGo(AppTab.profile.path),
          centered: true,
          children: [
            if (shelter != null) ...[
              PerchCard(
                child: Column(
                  children: [
                    ShelterImage.full.build(width: 120),
                    const SizedBox(height: AppSpacing.sm),
                    Text(
                      l10n.shelter_nameWithCode(shelter.code),
                      textAlign: TextAlign.center,
                      style: PerchText.titleS.copyWith(
                        color: AppColors.textPrimary,
                      ),
                    ),
                    ShelterStepNote(
                      [for (final id in shelter.petIds) ?names[id]].join(' · '),
                    ),
                  ],
                ),
              ),
              if (shelter.isVirtual && link is VirtualShelter)
                VirtualShelterPanel(device: link),
            ] else if (shelters.isLoading)
              const SearchingDots()
            else if (shelters.hasError)
              PerchButton.secondary(
                label: l10n.hc_retry,
                onPressed: () => ref.invalidate(sheltersViewModelProvider),
              )
            else
              ShelterStepNote(l10n.shelter_notRegistered),
          ],
        ),
      ),
    );
  }
}
