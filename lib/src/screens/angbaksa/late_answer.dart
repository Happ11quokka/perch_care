import 'dart:async';

import 'package:flutter/material.dart';

import '../../../l10n/app_localizations.dart';
import '../../router/hospital_navigation.dart';
import '../../theme/colors.dart';
import '../../theme/spacing.dart';
import '../../theme/typography.dart';
import '../../view_models/angbaksa/conversation_view_model.dart';
import '../../widgets/perch/perch.dart';

/// 답이 늦거나 오지 않았을 때 (A4). 얼마나 걸릴지는 말하지 않는다.
class LateAnswer extends StatelessWidget {
  const LateAnswer({super.key, required this.wait, required this.onResend});

  /// [AnswerWait.none]이면 답을 받지 못했다.
  final AnswerWait wait;
  final VoidCallback onResend;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final (title, body) = switch (wait) {
      AnswerWait.none => (l10n.angbaksa_failedTitle, l10n.angbaksa_failedBody),
      AnswerWait.offline => (
          l10n.angbaksa_lateTitle,
          l10n.angbaksa_offlineBody,
        ),
      _ => (l10n.angbaksa_lateTitle, l10n.angbaksa_lateBody),
    };
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: AppSpacing.md,
      children: [
        _Card(
          title: title,
          body: body,
          announce: true,
          button: PerchButton.secondary(
            label: l10n.angbaksa_resend,
            size: PerchButtonSize.medium,
            onPressed: onResend,
          ),
        ),
        // 증상은 적지 않는다. 수의사 검토(#47) 전이다.
        _Card(
          title: l10n.angbaksa_urgentTitle,
          body: l10n.angbaksa_urgentBody,
          button: PerchButton(
            label: l10n.angbaksa_findHospital,
            onPressed: () => unawaited(
              openHospitalSearch(context, emergency: true),
            ),
          ),
        ),
      ],
    );
  }
}

class _Card extends StatelessWidget {
  const _Card({
    required this.title,
    required this.body,
    required this.button,
    this.announce = false,
  });

  final String title;
  final String body;
  final Widget button;

  /// 나타나거나 바뀌면 화면 읽기가 읽는다.
  final bool announce;

  @override
  Widget build(BuildContext context) {
    return PerchCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: AppSpacing.md,
        children: [
          Semantics(
            container: true,
            liveRegion: announce,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              spacing: AppSpacing.xs,
              children: [
                Text(
                  title,
                  style:
                      PerchText.titleS.copyWith(color: AppColors.textPrimary),
                ),
                Text(
                  body,
                  style:
                      PerchText.bodyS.copyWith(color: AppColors.textSecondary),
                ),
              ],
            ),
          ),
          button,
        ],
      ),
    );
  }
}
