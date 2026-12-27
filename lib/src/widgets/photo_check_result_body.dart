import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../l10n/app_localizations.dart';
import '../models/answer_report.dart';
import '../models/app_feature.dart';
import '../models/health_check_record.dart';
import '../models/photo_check.dart';
import '../theme/colors.dart';
import '../theme/spacing.dart';
import '../theme/typography.dart';
import '../view_models/feature_switch/feature_switch_view_model.dart';
import 'answer_report.dart';
import 'perch/perch.dart';

/// 사진 확인 결과의 글. 지난 기록에도 쓴다.
///
/// 수의사 검토 전에 보이면 안 되는 글은 [PhotoResultText]가 가린다.
class PhotoCheckResultBody extends ConsumerWidget {
  const PhotoCheckResultBody({super.key, required this.record});

  final HealthCheckRecord record;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final text = PhotoResultText.of(
      record,
      assertiveAllowed:
          ref.watch(featureEnabledProvider(AppFeature.assertiveMedicalText)),
    );
    final callNow = PhotoAdvice.of(record) == PhotoAdvice.callNow;
    final nextStep = _Section(
      title: callNow ? l10n.photo_callNowTitle : l10n.photo_nextStep,
      lines: [
        if (text.vetReason case final reason?) reason,
        ...text.nextSteps,
      ],
      urgent: callNow,
    );
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (text.withheld)
          PerchCard(
            child: _Line(
              callNow
                  ? l10n.photo_noticeCallNow
                  : photoStatusNotice(l10n, record.status),
            ),
          )
        else ...[
          // 바로 전화할 점이면 할 일부터 보인다.
          if (callNow) nextStep,
          _Section(title: l10n.photo_seen, lines: text.observations),
          _Section(title: l10n.photo_possibleCauses, lines: text.causes),
          if (!callNow) nextStep,
        ],
        const SizedBox(height: AppSpacing.md),
        Text(
          l10n.photo_disclaimer,
          style: PerchText.caption.copyWith(color: AppColors.textSecondary),
        ),
        Align(
          alignment: AlignmentDirectional.centerEnd,
          child: ReportAnswerButton(ReportedAnswer.photoCheck(record.id)),
        ),
      ],
    );
  }
}

/// 검토 전에 AI의 글 대신 보여 주는 안내.
String photoStatusNotice(AppLocalizations l10n, String status) {
  if (PhotoResultText.isNotable(status)) return l10n.photo_noticeNotable;
  return status == 'normal'
      ? l10n.photo_noticeNothing
      : l10n.photo_noticeUnclear;
}

/// 검토 전에 "정상·주의·위험" 대신 쓰는 표시: 글자색, 바탕색, 이름.
(Color, Color, String) photoStatusStyle(
  AppLocalizations l10n,
  HealthCheckRecord record,
) {
  if (PhotoAdvice.of(record) == PhotoAdvice.callNow) {
    return (
      AppColors.statusDangerText,
      AppColors.surfaceSunken,
      l10n.photo_statusCallNow,
    );
  }
  final status = PhotoResultText.statusOf(record);
  if (PhotoResultText.isNotable(status)) {
    return (
      AppColors.statusCaution,
      AppColors.surfaceSunken,
      l10n.photo_statusNotable,
    );
  }
  return (
    AppColors.textSecondary,
    AppColors.surfaceSunken,
    status == 'normal' ? l10n.photo_statusNothing : l10n.photo_statusUnclear,
  );
}

class _Section extends StatelessWidget {
  const _Section({
    required this.title,
    required this.lines,
    this.urgent = false,
  });

  final String title;
  final List<String> lines;
  final bool urgent;

  @override
  Widget build(BuildContext context) {
    if (lines.isEmpty) return const SizedBox.shrink();
    return Padding(
      padding: const EdgeInsets.only(bottom: AppSpacing.md),
      child: PerchCard(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Semantics(
              header: true,
              child: Text(
                title,
                style: PerchText.label.copyWith(
                  color: urgent
                      ? AppColors.statusDangerText
                      : AppColors.textSecondary,
                ),
              ),
            ),
            for (final line in lines) ...[
              const SizedBox(height: AppSpacing.sm),
              _Line(line),
            ],
          ],
        ),
      ),
    );
  }
}

class _Line extends StatelessWidget {
  const _Line(this.text);

  final String text;

  @override
  Widget build(BuildContext context) {
    return Text(
      text,
      style: PerchText.body.copyWith(color: AppColors.textPrimary),
    );
  }
}
