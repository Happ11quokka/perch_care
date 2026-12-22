import 'package:flutter/material.dart';

import '../../../l10n/app_localizations.dart';
import '../../theme/colors.dart';
import '../../theme/durations.dart';
import '../../theme/spacing.dart';
import '../../theme/typography.dart';
import '../../widgets/perch/perch.dart';
import '../settings/settings_page.dart';

/// 자주 묻는 질문 (Figma P5). 누르면 답이 펼쳐진다.
class FaqScreen extends StatelessWidget {
  const FaqScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final questions = [
      (l10n.faq_weightQ, l10n.faq_weightA),
      (l10n.faq_photoLimitQ, l10n.faq_photoLimitA),
      (l10n.faq_answerQ, l10n.faq_answerA),
      (l10n.faq_editQ, l10n.faq_editA),
      (l10n.faq_exportQ, l10n.faq_exportA),
      (l10n.faq_friendQ, l10n.faq_friendA),
      (l10n.faq_deleteBirdQ, l10n.faq_deleteBirdA),
      (l10n.faq_deleteAccountQ, l10n.faq_deleteAccountA),
    ];
    return SettingsPage(
      title: l10n.faq_title,
      child: ListView.separated(
        padding: const EdgeInsets.fromLTRB(
          AppSpacing.lg,
          AppSpacing.sm,
          AppSpacing.lg,
          AppSpacing.xxl,
        ),
        itemCount: questions.length,
        separatorBuilder: (_, _) => const SizedBox(height: AppSpacing.sm),
        itemBuilder: (_, i) =>
            _Question(question: questions[i].$1, answer: questions[i].$2),
      ),
    );
  }
}

class _Question extends StatefulWidget {
  const _Question({required this.question, required this.answer});

  final String question;
  final String answer;

  @override
  State<_Question> createState() => _QuestionState();
}

class _QuestionState extends State<_Question>
    with AutomaticKeepAliveClientMixin {
  bool _open = false;

  // 스크롤했다 돌아와도 펼친 채로 둔다.
  @override
  bool get wantKeepAlive => _open;

  @override
  Widget build(BuildContext context) {
    super.build(context);
    final duration = AppDurations.of(context, AppDurations.quick);
    return PerchCard(
      padding: EdgeInsets.zero,
      child: AnimatedSize(
        duration: duration,
        alignment: Alignment.topCenter,
        curve: AppCurves.enter,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Semantics(
              container: true,
              button: true,
              expanded: _open,
              child: GestureDetector(
                behavior: HitTestBehavior.opaque,
                onTap: () {
                  setState(() => _open = !_open);
                  updateKeepAlive();
                },
                child: Container(
                  constraints: const BoxConstraints(minHeight: 56),
                  padding: const EdgeInsets.all(AppSpacing.lg),
                  child: Row(
                    children: [
                      Expanded(
                        child: Text(
                          widget.question,
                          style: PerchText.button
                              .copyWith(color: AppColors.textPrimary),
                        ),
                      ),
                      const SizedBox(width: AppSpacing.sm),
                      AnimatedRotation(
                        turns: _open ? 0.5 : 0,
                        duration: duration,
                        child: const PerchIcon(
                          PerchIconData.chevronDown,
                          color: AppColors.textSecondary,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
            if (_open)
              Padding(
                padding: const EdgeInsets.fromLTRB(
                  AppSpacing.lg,
                  0,
                  AppSpacing.lg,
                  AppSpacing.lg,
                ),
                child: Text(
                  widget.answer,
                  style: PerchText.body
                      .copyWith(color: AppColors.textSecondary),
                ),
              ),
          ],
        ),
      ),
    );
  }
}
