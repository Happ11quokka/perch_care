import 'package:flutter/material.dart';

import '../../../l10n/app_localizations.dart';
import '../../theme/colors.dart';
import '../../theme/durations.dart';
import '../../theme/radius.dart';
import '../../theme/spacing.dart';
import '../../theme/typography.dart';
import 'perch_button.dart';

/// 되묻는 확인 창. 확인을 누르면 true, 취소하거나 바깥을 누르면 false.
///
/// 디자인의 확인 창은 모두 지우기·로그아웃이라 [destructive]가 기본이다.
Future<bool> showPerchConfirmDialog(
  BuildContext context, {
  required String title,
  String? message,
  required String confirmLabel,
  bool destructive = true,
}) async {
  final confirmed = await showDialog<bool>(
    context: context,
    barrierColor: AppColors.scrim,
    animationStyle: AnimationStyle(
      duration: AppDurations.of(context, AppDurations.quick),
      reverseDuration: AppDurations.of(context, AppDurations.feedback),
    ),
    builder: (_) => _PerchConfirmDialog(
      title: title,
      message: message,
      confirmLabel: confirmLabel,
      destructive: destructive,
    ),
  );
  return confirmed ?? false;
}

class _PerchConfirmDialog extends StatelessWidget {
  const _PerchConfirmDialog({
    required this.title,
    required this.message,
    required this.confirmLabel,
    required this.destructive,
  });

  final String title;
  final String? message;
  final String confirmLabel;
  final bool destructive;

  @override
  Widget build(BuildContext context) {
    final cancel = PerchButton.secondary(
      label: AppLocalizations.of(context).common_cancel,
      size: PerchButtonSize.medium,
      onPressed: () => Navigator.of(context).pop(false),
    );
    final confirm = PerchButton.secondary(
      label: confirmLabel,
      size: PerchButtonSize.medium,
      destructive: destructive,
      onPressed: () => Navigator.of(context).pop(true),
    );
    // 글자가 많이 커지면 반쪽 버튼에 들어가지 않으므로 세로로 쌓는다.
    final stacked = MediaQuery.textScalerOf(context).scale(16) > 24;

    return Dialog(
      backgroundColor: AppColors.surfaceCard,
      surfaceTintColor: Colors.transparent,
      elevation: 0,
      insetPadding: const EdgeInsets.all(AppSpacing.xxl),
      shape: const RoundedRectangleBorder(borderRadius: AppRadius.radiusLg),
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 400),
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(
            AppSpacing.lg,
            AppSpacing.lg,
            AppSpacing.lg,
            AppSpacing.xl,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                title,
                style: PerchText.titleM.copyWith(color: AppColors.textPrimary),
              ),
              if (message != null) ...[
                const SizedBox(height: AppSpacing.md),
                Text(
                  message!,
                  style:
                      PerchText.bodyS.copyWith(color: AppColors.textSecondary),
                ),
              ],
              const SizedBox(height: AppSpacing.md),
              if (stacked) ...[
                confirm,
                const SizedBox(height: AppSpacing.sm),
                cancel,
              ] else
                Row(
                  children: [
                    Expanded(child: cancel),
                    const SizedBox(width: AppSpacing.sm),
                    Expanded(child: confirm),
                  ],
                ),
            ],
          ),
        ),
      ),
    );
  }
}
