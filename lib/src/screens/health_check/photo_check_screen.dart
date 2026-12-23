import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../l10n/app_localizations.dart';
import '../../models/photo_check.dart';
import '../../router/hospital_navigation.dart';
import '../../router/photo_check_navigation.dart';
import '../../theme/colors.dart';
import '../../theme/radius.dart';
import '../../theme/spacing.dart';
import '../../theme/typography.dart';
import '../../view_models/health_check/photo_check_view_model.dart';
import '../../widgets/perch/perch.dart';
import '../../widgets/photo_check_result_body.dart';
import '../../widgets/photo_steps.dart';
import '../../widgets/pressable_scale.dart';
import '../hospital/emergency_sheet.dart';

/// 사진 확인 (Figma H7a~H7d). `openPhotoCheck`로 열고 [PhotoCheckReturn]을 돌려준다.
class PhotoCheckScreen extends ConsumerStatefulWidget {
  const PhotoCheckScreen({super.key, required this.petId});

  final String petId;

  @override
  ConsumerState<PhotoCheckScreen> createState() => _PhotoCheckScreenState();
}

class _PhotoCheckScreenState extends ConsumerState<PhotoCheckScreen> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      ref.read(photoCheckViewModelProvider(widget.petId).notifier).resume(
            language: Localizations.localeOf(context).languageCode,
          );
    });
  }

  @override
  Widget build(BuildContext context) {
    final petId = widget.petId;
    final l10n = AppLocalizations.of(context);
    final state = ref.watch(photoCheckViewModelProvider(petId));
    final vm = ref.read(photoCheckViewModelProvider(petId).notifier);
    final language = Localizations.localeOf(context).languageCode;

    void close({bool askAngbaksa = false}) {
      // 부위를 바꾸는 중에 닫으면 앞의 결과를 돌려준다.
      final record = switch (state) {
        PhotoCheckDone(:final record) => record,
        PhotoCheckRunning(:final previous) => previous,
        _ => null,
      };
      Navigator.of(context).pop(
        record == null && !askAngbaksa
            ? null
            : PhotoCheckReturn(record: record, askAngbaksa: askAngbaksa),
      );
    }

    final view = switch (state) {
      PhotoCheckReady(:final accessDenied, :final pickFailed) =>
        PhotoCaptureView(
          title: l10n.photo_title,
          guide: l10n.photo_frameGuide,
          badge: l10n.photo_noNeedToPick,
          accessDenied: accessDenied,
          pickFailed: pickFailed,
          onPick: (fromCamera) =>
              vm.pick(fromCamera: fromCamera, language: language),
          onClose: close,
        ),
      PhotoCheckRunning(:final photo) => PhotoRunningView(
          title: l10n.photo_runningTitle,
          heading: l10n.photo_runningHeading,
          body: l10n.photo_runningBody,
          photo: photo,
          onClose: close,
        ),
      PhotoCheckDone(:final photo, :final record) => PhotoStepPage(
          title: l10n.photo_resultTitle,
          onClose: close,
          trailing: const EmergencyButton(),
          actions: [
            // 바로 전화할 점이면 묻기보다 병원이 먼저다.
            if (PhotoAdvice.of(record) == PhotoAdvice.callNow) ...[
              PerchButton(
                label: l10n.angbaksa_findHospital,
                icon: const PerchIcon(
                  PerchIconData.map,
                  color: AppColors.onBrandPrimary,
                ),
                onPressed: () => openHospitalSearch(context, emergency: true),
              ),
              PerchButton.secondary(
                label: l10n.photo_askMore,
                onPressed: () => close(askAngbaksa: true),
              ),
            ] else
              PerchButton(
                label: l10n.photo_askMore,
                onPressed: () => close(askAngbaksa: true),
              ),
            PerchButton.text(label: l10n.common_close, onPressed: close),
          ],
          children: [
            StepPhoto(photo),
            const SizedBox(height: AppSpacing.sm),
            Align(
              alignment: Alignment.centerRight,
              child: _TargetPill(
                target: PhotoTarget.of(record),
                onChange: () async {
                  final target = await _pickTarget(
                    context,
                    current: PhotoTarget.of(record),
                  );
                  if (target == null) return;
                  final failure =
                      await vm.changeTarget(target, language: language);
                  if (failure == null || !context.mounted) return;
                  PerchToast.show(
                    context,
                    failure == PhotoTargetChangeFailure.notVisible
                        ? l10n.photo_changeNotVisible
                        : l10n.photo_changeFailed,
                    duration: const Duration(seconds: 3),
                  );
                },
              ),
            ),
            const SizedBox(height: AppSpacing.lg),
            PhotoCheckResultBody(record: record),
          ],
        ),
      PhotoCheckRetake(:final photo, :final reason) => PhotoStepPage(
          title: l10n.photo_resultTitle,
          onClose: close,
          trailing: const EmergencyButton(),
          actions: [
            PerchButton(label: l10n.photo_retake, onPressed: vm.retake),
            PerchButton.secondary(
              label: l10n.photo_askInText,
              onPressed: () => close(askAngbaksa: true),
            ),
            // 흐린 사진은 부위를 골라도 볼 수 없으므로 다시 찍기만 권한다.
            if (reason != PhotoRetakeReason.blurry)
              PerchButton.text(
                label: l10n.photo_pickTarget,
                onPressed: () async {
                  final target = await _pickTarget(context);
                  if (target != null) {
                    await vm.checkAs(target, language: language);
                  }
                },
              ),
          ],
          children: [
            StepPhoto(photo),
            const SizedBox(height: AppSpacing.xl),
            StepMessage(
              title: switch (reason) {
                PhotoRetakeReason.blurry => l10n.photo_retakeBlurryTitle,
                PhotoRetakeReason.noSubject => l10n.photo_retakeNoSubjectTitle,
                PhotoRetakeReason.targetNotVisible =>
                  l10n.photo_retakeNotVisibleTitle,
              },
              body: reason == PhotoRetakeReason.blurry
                  ? l10n.photo_retakeBlurryBody
                  : l10n.photo_retakeNoSubjectBody,
            ),
            const SizedBox(height: AppSpacing.sm),
            Text(
              l10n.photo_retakeNotCounted,
              style: PerchText.caption.copyWith(color: AppColors.textSecondary),
            ),
          ],
        ),
      PhotoCheckLimit(:final limit) => PhotoStepPage(
          title: l10n.photo_title,
          onClose: close,
          trailing: const EmergencyButton(),
          actions: [
            PerchButton(
              label: l10n.photo_askInText,
              onPressed: () => close(askAngbaksa: true),
            ),
            PerchButton.text(label: l10n.common_close, onPressed: close),
          ],
          children: [
            PerchCard(
              child: StepMessage(
                title: l10n.photo_limitTitle(limit.monthlyLimit),
                body: l10n.photo_limitBody(limit.resetsAt),
              ),
            ),
          ],
        ),
      PhotoCheckFailed(:final photo, :final error) => PhotoStepPage(
          title: l10n.photo_title,
          onClose: close,
          trailing: const EmergencyButton(),
          actions: [
            // 사진이 문제면 같은 사진을 다시 보내도 같다.
            if (error.canResend) ...[
              PerchButton(
                label: l10n.photo_retry,
                onPressed: () => vm.retry(language: language),
              ),
              PerchButton.secondary(
                label: l10n.photo_retake,
                onPressed: vm.retake,
              ),
            ] else
              PerchButton(label: l10n.photo_retake, onPressed: vm.retake),
          ],
          children: [
            StepPhoto(photo),
            const SizedBox(height: AppSpacing.xl),
            StepMessage(
              title: l10n.photo_errorTitle,
              body: l10n.photoError(error),
            ),
          ],
        ),
    };

    // 뒤로 가기로 닫아도 결과를 돌려준다.
    return PopScope<PhotoCheckReturn>(
      canPop: switch (state) {
        PhotoCheckDone() => false,
        PhotoCheckRunning(:final previous) => previous == null,
        _ => true,
      },
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) close();
      },
      child: view,
    );
  }
}

Future<PhotoTarget?> _pickTarget(BuildContext context, {PhotoTarget? current}) {
  final l10n = AppLocalizations.of(context);
  return showPerchBottomSheet<PhotoTarget>(
    context,
    builder: (sheet) => PerchBottomSheet(
      title: l10n.photo_changeTitle,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          for (final target in PhotoTarget.values)
            Semantics(
              button: true,
              selected: target == current,
              child: InkWell(
                onTap: () => Navigator.of(sheet).pop(target),
                child: ConstrainedBox(
                  constraints: const BoxConstraints(minHeight: 52),
                  child: Row(
                    children: [
                      Expanded(
                        child: Text(
                          l10n.photo_targetName(target.key),
                          style: PerchText.body
                              .copyWith(color: AppColors.textPrimary),
                        ),
                      ),
                      if (target == current)
                        const PerchCheckCircle(selected: true),
                    ],
                  ),
                ),
              ),
            ),
          const SizedBox(height: AppSpacing.md),
          Text(
            l10n.photo_changeNotice,
            style: PerchText.caption.copyWith(color: AppColors.textSecondary),
          ),
        ],
      ),
    ),
  );
}

/// `배설물로 분석했어요 · 바꾸기`
class _TargetPill extends StatelessWidget {
  const _TargetPill({required this.target, required this.onChange});

  final PhotoTarget? target;
  final VoidCallback onChange;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final style = PerchText.caption.copyWith(color: AppColors.textSecondary);
    return Semantics(
      container: true,
      button: true,
      child: PressableScale(
        onTap: onChange,
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: 44),
          child: Center(
            widthFactor: 1,
            heightFactor: 1,
            child: Container(
              padding: const EdgeInsets.symmetric(
                horizontal: AppSpacing.md,
                vertical: AppSpacing.sm,
              ),
              decoration: const BoxDecoration(
                color: AppColors.surfaceSunken,
                borderRadius: AppRadius.radiusFull,
              ),
              child: Text.rich(
                TextSpan(
                  text: '${l10n.photo_checkedAs(target?.key ?? '')}  ·  ',
                  children: [
                    TextSpan(
                      text: l10n.photo_change,
                      style: const TextStyle(
                        color: AppColors.textPrimary,
                        decoration: TextDecoration.underline,
                      ),
                    ),
                  ],
                ),
                style: style,
              ),
            ),
          ),
        ),
      ),
    );
  }
}
