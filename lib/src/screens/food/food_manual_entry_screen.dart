import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../l10n/app_localizations.dart';
import '../../models/registered_food.dart';
import '../../router/app_tab.dart';
import '../../router/navigation_extensions.dart';
import '../../theme/colors.dart';
import '../../theme/spacing.dart';
import '../../theme/typography.dart';
import '../../view_models/food/registered_foods_view_model.dart';
import '../../widgets/perch/perch.dart';
import 'food_form.dart';

/// 사료를 직접 적어 등록한다 (FD7). 등록하면 그 사료를 돌려주며 닫힌다.
class FoodManualEntryScreen extends ConsumerWidget {
  const FoodManualEntryScreen({super.key});

  Future<void> _register(
    BuildContext context,
    WidgetRef ref,
    FoodDraft draft,
  ) async {
    final l10n = AppLocalizations.of(context);
    try {
      final food = await ref
          .read(registeredFoodsViewModelProvider.notifier)
          .register(draft);
      if (!context.mounted) return;
      PerchToast.show(context, l10n.foodForm_saved);
      if (context.canPop()) {
        context.pop(food);
      } else {
        context.go(AppTab.records.path);
      }
    } catch (_) {
      if (!context.mounted) return;
      PerchToast.show(
        context,
        l10n.foodForm_saveFailed,
        duration: const Duration(seconds: 3),
      );
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    return Scaffold(
      backgroundColor: AppColors.surfacePage,
      body: SafeArea(
        child: Column(
          children: [
            ConstrainedBox(
              constraints: const BoxConstraints(minHeight: 56),
              child: Row(
                children: [
                  const SizedBox(width: AppSpacing.xs),
                  IconButton(
                    tooltip: l10n.a11y_goBack,
                    onPressed: () => context.popOrGo(AppTab.records.path),
                    icon: const PerchIcon(PerchIconData.back),
                  ),
                  const SizedBox(width: AppSpacing.xs),
                  Expanded(
                    child: Semantics(
                      header: true,
                      child: Text(
                        l10n.foodForm_manualTitle,
                        style: PerchText.titleS.copyWith(
                          color: AppColors.textPrimary,
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: AppSpacing.lg),
                ],
              ),
            ),
            Expanded(
              child: FoodForm(
                nutrientsTitle: l10n.foodForm_nutrients,
                nutrientsNote: l10n.foodForm_nutrientsOptional,
                onSave: (draft) => _register(context, ref, draft),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
