import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../l10n/app_localizations.dart';
import '../../models/food_label.dart';
import '../../models/registered_food.dart';
import '../../router/app_tab.dart';
import '../../router/navigation_extensions.dart';
import '../../router/routes/food_routes.dart';
import '../../theme/colors.dart';
import '../../theme/radius.dart';
import '../../theme/spacing.dart';
import '../../theme/typography.dart';
import '../../view_models/food/food_label_view_model.dart';
import '../../widgets/perch/perch.dart';
import '../../widgets/photo_steps.dart';
import 'food_form.dart';
import 'food_register_page.dart';
import 'nutrient_text.dart';

/// 사료 성분표를 찍어 등록한다 (FD1~FD6). 등록하면 그 사료를 돌려주며 닫힌다.
/// 어느 단계에서든 직접 입력(FD7)으로 갈 수 있다.
class FoodLabelScreen extends ConsumerWidget {
  const FoodLabelScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final FoodLabelState(:step, :usage) = ref.watch(foodLabelViewModelProvider);
    final vm = ref.read(foodLabelViewModelProvider.notifier);

    void close() => context.popOrGo(AppTab.records.path);

    Future<void> typeIn() async {
      final food = await context.pushNamed<RegisteredFood>(foodManualRoute);
      if (food != null && context.mounted) closeWithFood(context, food);
    }

    final view = switch (step) {
      LabelIntro() => _Intro(
          usage: usage,
          onTake: vm.capture,
          onTypeIn: typeIn,
          onClose: close,
        ),
      LabelCapture(:final accessDenied, :final pickFailed) => PhotoCaptureView(
          title: l10n.foodLabel_take,
          guide: l10n.foodLabel_frameGuide,
          badge: l10n.foodLabel_badge,
          accessDenied: accessDenied,
          pickFailed: pickFailed,
          onPick: (fromCamera) => vm.pick(fromCamera: fromCamera),
          onClose: close,
          otherWay: (label: l10n.foodForm_manualTitle, onTap: typeIn),
        ),
      LabelRunning(:final photo) => PhotoRunningView(
          title: l10n.foodLabel_runningTitle,
          heading: l10n.foodLabel_runningHeading,
          body: l10n.foodLabel_runningBody,
          photo: photo,
          onClose: close,
          action: PerchButton.text(
            label: l10n.foodForm_manualTitle,
            onPressed: typeIn,
          ),
        ),
      LabelDone(:final nutrients) => FoodRegisterPage(
          title: l10n.foodLabel_confirmTitle,
          onLeave: vm.back,
          child: FoodForm(
            initial: (name: '', kind: FoodKind.pellet, nutrients: nutrients),
            nutrientsTitle: l10n.foodLabel_readValues,
            emptyHint: l10n.foodLabel_notRead,
            notes: [
              if (nutrients.length < Nutrient.values.length)
                l10n.foodLabel_someMissing,
              l10n.foodLabel_canEdit,
              l10n.foodLabel_compare,
            ],
            onSave: (draft) => registerFoodAndClose(context, ref, draft),
          ),
        ),
      LabelUnreadable(:final photo) => PhotoStepPage(
          title: l10n.foodLabel_take,
          onClose: close,
          actions: [
            PerchButton(label: l10n.photo_retake, onPressed: vm.capture),
            PerchButton.secondary(
              label: l10n.foodForm_manualTitle,
              onPressed: typeIn,
            ),
          ],
          children: [
            StepPhoto(photo),
            const SizedBox(height: AppSpacing.xl),
            StepMessage(
              title: l10n.foodLabel_unreadableTitle,
              body: l10n.foodLabel_unreadableBody,
            ),
            const SizedBox(height: AppSpacing.sm),
            Text(
              l10n.photo_retakeNotCounted,
              style: PerchText.caption.copyWith(color: AppColors.textSecondary),
            ),
          ],
        ),
      LabelBlocked(:final reason) => PhotoStepPage(
          title: l10n.foodLabel_take,
          onClose: close,
          actions: [
            PerchButton(label: l10n.foodForm_manualTitle, onPressed: typeIn),
            PerchButton.text(label: l10n.common_close, onPressed: close),
          ],
          children: [
            PerchCard(
              child: switch (reason) {
                FoodLabelBlock.dailyLimit => StepMessage(
                    title: l10n.foodLabel_limitTitle(usage?.dailyLimit ?? 0),
                    body: l10n.foodLabel_limitBody,
                  ),
                FoodLabelBlock.failures => StepMessage(
                    title: l10n.foodLabel_failuresTitle,
                    body: l10n.foodLabel_failuresBody,
                  ),
              },
            ),
          ],
        ),
      LabelFailed(:final photo, :final error) => PhotoStepPage(
          title: l10n.foodLabel_take,
          onClose: close,
          actions: [
            error.canResend
                ? PerchButton(label: l10n.photo_retry, onPressed: vm.retry)
                : PerchButton(label: l10n.photo_retake, onPressed: vm.capture),
            PerchButton.secondary(
              label: l10n.foodForm_manualTitle,
              onPressed: typeIn,
            ),
            if (error.canResend)
              PerchButton.text(label: l10n.photo_retake, onPressed: vm.capture),
          ],
          children: [
            StepPhoto(photo),
            const SizedBox(height: AppSpacing.xl),
            StepMessage(
              title: l10n.foodLabel_errorTitle,
              body: l10n.photoError(error),
            ),
          ],
        ),
    };

    return PopScope<Object?>(
      canPop: step is! LabelCapture && step is! LabelDone,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) vm.back();
      },
      child: view,
    );
  }
}

/// FD1. 봉지의 어느 표를 찍는지 보여 준다.
class _Intro extends StatelessWidget {
  const _Intro({
    required this.usage,
    required this.onTake,
    required this.onTypeIn,
    required this.onClose,
  });

  final FoodLabelUsage? usage;
  final VoidCallback onTake;
  final VoidCallback onTypeIn;
  final VoidCallback onClose;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return FoodRegisterPage(
      title: l10n.foodSheet_addFood,
      closes: true,
      onLeave: onClose,
      child: Column(
        children: [
          Expanded(
            child: SingleChildScrollView(
              padding: const EdgeInsets.fromLTRB(
                AppSpacing.lg,
                AppSpacing.md,
                AppSpacing.lg,
                AppSpacing.lg,
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text(
                    l10n.foodLabel_heading,
                    style:
                        PerchText.titleL.copyWith(color: AppColors.textPrimary),
                  ),
                  const SizedBox(height: AppSpacing.xl),
                  const _ExampleLabel(),
                  const SizedBox(height: AppSpacing.xl),
                  Text(
                    l10n.foodLabel_aiNote,
                    style:
                        PerchText.body.copyWith(color: AppColors.textPrimary),
                  ),
                  if (usage case final usage?) ...[
                    const SizedBox(height: 6),
                    Text(
                      l10n.foodLabel_remaining(
                        usage.dailyLimit,
                        usage.remaining,
                      ),
                      style: PerchText.bodyS
                          .copyWith(color: AppColors.textSecondary),
                    ),
                  ],
                ],
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(
              AppSpacing.lg,
              AppSpacing.sm,
              AppSpacing.lg,
              AppSpacing.md,
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              spacing: AppSpacing.sm,
              children: [
                PerchButton(label: l10n.foodLabel_take, onPressed: onTake),
                PerchButton.text(
                  label: l10n.foodForm_manualTitle,
                  onPressed: onTypeIn,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// 성분표 예시 그림. 숫자는 예시다.
class _ExampleLabel extends StatelessWidget {
  const _ExampleLabel();

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final caption = PerchText.caption.copyWith(color: AppColors.textSecondary);
    String amount(Nutrient nutrient, double value) => l10n.nutrientLabel(
          nutrient,
          NutrientAmount(value, nutrient.usualBound),
        );
    return PerchCard(
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.xxl,
        AppSpacing.xl,
        AppSpacing.xxl,
        AppSpacing.lg,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: AppSpacing.md,
        children: [
          ExcludeSemantics(
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
              decoration: BoxDecoration(
                color: AppColors.surfacePage,
                borderRadius: AppRadius.radiusMd,
                border:
                    Border.all(color: AppColors.textSecondary, width: 1.25),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                spacing: AppSpacing.sm,
                children: [
                  Text(
                    l10n.foodLabel_exampleTitle,
                    style:
                        PerchText.label.copyWith(color: AppColors.textPrimary),
                  ),
                  for (final (name, value) in [
                    (l10n.foodForm_protein, amount(Nutrient.protein, 18)),
                    (l10n.foodForm_fat, amount(Nutrient.fat, 6)),
                    (l10n.foodForm_fiber, amount(Nutrient.fiber, 4)),
                    (l10n.foodForm_ash, amount(Nutrient.ash, 7)),
                    (
                      '${l10n.foodForm_calcium} · ${l10n.foodForm_phosphorus}',
                      '0.8% · 0.6%',
                    ),
                    (l10n.foodForm_moisture, amount(Nutrient.moisture, 10)),
                  ])
                    Row(
                      spacing: AppSpacing.sm,
                      children: [
                        Expanded(child: Text(name, style: caption)),
                        Text(value, style: caption),
                      ],
                    ),
                ],
              ),
            ),
          ),
          Text(l10n.foodLabel_exampleNote, style: caption),
        ],
      ),
    );
  }
}
