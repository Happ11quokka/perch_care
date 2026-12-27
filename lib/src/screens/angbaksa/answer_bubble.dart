import 'package:flutter/material.dart';
import 'package:flutter_markdown/flutter_markdown.dart';

import '../../../l10n/app_localizations.dart';
import '../../models/answer_report.dart';
import '../../models/consultation.dart';
import '../../theme/colors.dart';
import '../../theme/radius.dart';
import '../../theme/spacing.dart';
import '../../theme/typography.dart';
import '../../widgets/answer_report.dart';
import '../../widgets/expanding_size.dart';
import '../../widgets/perch/perch.dart';

/// 앵박사의 답 (A2). 결론과 병원에 갈 때를 먼저 보여 주고 나머지는 접어 둔다.
class AnswerBubble extends StatefulWidget {
  const AnswerBubble({super.key, required this.message, this.twoBirds = false});

  final ConsultationMessage message;

  /// 두 마리 대화면 새마다 이름을 붙인다.
  final bool twoBirds;

  @override
  State<AnswerBubble> createState() => _AnswerBubbleState();
}

class _AnswerBubbleState extends State<AnswerBubble> {
  bool _expanded = false;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final answer = widget.message.answer;
    final (content, canExpand) = answer == null
        ? _plain(widget.message.text)
        : _sections(l10n, answer);

    return AngbaksaBubble(
      child: ExpandingSize(
        curve: Curves.linear,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              l10n.angbaksa_aiAnswer,
              style: PerchText.caption.copyWith(color: AppColors.textSecondary),
            ),
            const SizedBox(height: AppSpacing.xs),
            ...content,
            Row(
              children: [
                Expanded(
                  child: canExpand
                      ? Semantics(
                          button: true,
                          expanded: _expanded,
                          child: InkWell(
                            onTap: () =>
                                setState(() => _expanded = !_expanded),
                            child: ConstrainedBox(
                              constraints: const BoxConstraints(minHeight: 44),
                              child: Align(
                                alignment: AlignmentDirectional.centerStart,
                                child: Text(
                                  _expanded
                                      ? l10n.common_collapse
                                      : l10n.angbaksa_more,
                                  style: PerchText.bodyS.copyWith(
                                    color: AppColors.textSecondary,
                                  ),
                                ),
                              ),
                            ),
                          ),
                        )
                      : const SizedBox.shrink(),
                ),
                ReportAnswerButton(ReportedAnswer.answer(widget.message.id)),
              ],
            ),
          ],
        ),
      ),
    );
  }

  (List<Widget>, bool) _sections(
    AppLocalizations l10n,
    ConsultationAnswer answer,
  ) {
    return (
      [
        Text(
          answer.headline,
          style: PerchText.label.copyWith(color: AppColors.textPrimary),
        ),
        if (_expanded) ...[
          for (final (i, bird) in answer.fromRecords.indexed)
            _Section(
              title: i == 0 ? l10n.angbaksa_fromRecords : null,
              name: widget.twoBirds ? bird.name : null,
              lines: bird.lines,
            ),
          if (answer.care.isNotEmpty)
            _Section(title: l10n.angbaksa_care, lines: answer.care),
        ],
        // 접어도 숨기지 않는다.
        if (answer.seeVet.isNotEmpty)
          _Section(title: l10n.angbaksa_seeVet, lines: answer.seeVet),
      ],
      answer.fromRecords.isNotEmpty || answer.care.isNotEmpty,
    );
  }

  /// 나눠 쓰지 않은 답은 첫 문단까지 보여 준다.
  (List<Widget>, bool) _plain(String text) {
    final whole = text.trim();
    final end = whole.indexOf(RegExp(r'\n\s*\n'));
    final canExpand = end > 0;
    final style = PerchText.bodyS.copyWith(color: AppColors.textPrimary);
    return (
      [
        MarkdownBody(
          data: canExpand && !_expanded ? whole.substring(0, end) : whole,
          // 답에 든 주소로 그림을 받아 오지 않는다.
          sizedImageBuilder: (_) => const SizedBox.shrink(),
          styleSheet: MarkdownStyleSheet(
            p: style,
            listBullet: style,
            strong: style.copyWith(fontWeight: FontWeight.w700),
          ),
        ),
      ],
      canExpand,
    );
  }
}

/// 이번 달 질문을 다 썼어도 위급한 질문에 보이는 정해 둔 안내. AI가 쓰지 않았고, 접지 않는다.
class GuidanceBubble extends StatelessWidget {
  const GuidanceBubble({super.key, required this.guidance});

  final ConsultationAnswer guidance;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return AngbaksaBubble(
      child: Padding(
        padding: const EdgeInsets.only(bottom: AppSpacing.sm),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              guidance.headline,
              style: PerchText.label.copyWith(color: AppColors.textPrimary),
            ),
            if (guidance.care.isNotEmpty)
              _Section(title: l10n.angbaksa_care, lines: guidance.care),
            if (guidance.seeVet.isNotEmpty)
              _Section(title: l10n.angbaksa_seeVet, lines: guidance.seeVet),
          ],
        ),
      ),
    );
  }
}

class _Section extends StatelessWidget {
  const _Section({this.title, this.name, required this.lines});

  final String? title;
  final String? name;
  final List<String> lines;

  @override
  Widget build(BuildContext context) {
    final body = PerchText.bodyS.copyWith(color: AppColors.textPrimary);
    return Padding(
      padding: const EdgeInsets.only(top: AppSpacing.md),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        spacing: AppSpacing.xs,
        children: [
          if (title != null)
            Text(
              title!,
              style:
                  PerchText.caption.copyWith(color: AppColors.textSecondary),
            ),
          if (name != null)
            Text(
              name!,
              style: PerchText.label.copyWith(color: AppColors.textPrimary),
            ),
          for (final line in lines)
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              spacing: 6,
              children: [
                ExcludeSemantics(child: Text('•', style: body)),
                Expanded(child: Text(line, style: body)),
              ],
            ),
        ],
      ),
    );
  }
}

/// 앵박사 얼굴과 흰 말풍선.
class AngbaksaBubble extends StatelessWidget {
  const AngbaksaBubble({super.key, required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      spacing: AppSpacing.sm,
      children: [
        Container(
          width: 28,
          height: 28,
          alignment: Alignment.center,
          decoration: const BoxDecoration(
            shape: BoxShape.circle,
            gradient: AppColors.brandGradient,
          ),
          child: const PerchIcon(
            PerchIconData.angbaksaFace,
            color: AppColors.onBrandPrimary,
          ),
        ),
        Expanded(
          child: Container(
            padding: const EdgeInsets.fromLTRB(
              AppSpacing.lg,
              AppSpacing.md,
              AppSpacing.lg,
              AppSpacing.xs,
            ),
            decoration: const BoxDecoration(
              color: AppColors.surfaceCard,
              borderRadius: BorderRadius.only(
                topLeft: Radius.circular(AppRadius.sm),
                topRight: Radius.circular(AppRadius.lg),
                bottomLeft: Radius.circular(AppRadius.lg),
                bottomRight: Radius.circular(AppRadius.lg),
              ),
            ),
            child: child,
          ),
        ),
      ],
    );
  }
}
