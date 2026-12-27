import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../l10n/app_localizations.dart';
import '../models/answer_report.dart';
import '../theme/colors.dart';
import '../theme/spacing.dart';
import '../theme/typography.dart';
import '../view_models/angbaksa/answer_report_view_model.dart';
import 'perch/perch.dart';

/// AI가 만든 글마다 두는 "신고". 앱을 나가지 않고 신고할 수 있어야 한다(Google Play 정책).
class ReportAnswerButton extends StatelessWidget {
  const ReportAnswerButton(this.target, {super.key});

  final ReportedAnswer target;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return Semantics(
      button: true,
      label: l10n.answerReport_buttonLabel,
      excludeSemantics: true,
      onTap: () => _open(context),
      child: InkWell(
        onTap: () => _open(context),
        child: ConstrainedBox(
          constraints: const BoxConstraints(minWidth: 44, minHeight: 44),
          child: Align(
            widthFactor: 1,
            heightFactor: 1,
            alignment: AlignmentDirectional.centerEnd,
            child: Text(
              l10n.answerReport_button,
              style: PerchText.caption.copyWith(color: AppColors.textSecondary),
            ),
          ),
        ),
      ),
    );
  }

  void _open(BuildContext context) => showPerchBottomSheet<void>(
        context,
        keep: true,
        builder: (_) => _AnswerReportSheet(target),
      );
}

class _AnswerReportSheet extends ConsumerStatefulWidget {
  const _AnswerReportSheet(this.target);

  final ReportedAnswer target;

  @override
  ConsumerState<_AnswerReportSheet> createState() => _AnswerReportSheetState();
}

class _AnswerReportSheetState extends ConsumerState<_AnswerReportSheet> {
  final _detail = TextEditingController();
  AnswerReportKind? _kind;
  bool _detailMissing = false;

  @override
  void dispose() {
    _detail.dispose();
    super.dispose();
  }

  Future<void> _send(AnswerReportKind kind) async {
    final l10n = AppLocalizations.of(context);
    final detail = _detail.text.trim();
    if (kind == AnswerReportKind.other && detail.isEmpty) {
      setState(() => _detailMissing = true);
      return;
    }
    final outcome = await ref.read(answerReportViewModelProvider.notifier).send(
          widget.target,
          kind: kind,
          detail: detail.isEmpty ? null : detail,
        );
    if (!mounted) return;
    PerchToast.show(
      context,
      switch (outcome) {
        AnswerReportOutcome.sent => l10n.answerReport_sent,
        AnswerReportOutcome.dailyLimit => l10n.answerReport_limit,
        AnswerReportOutcome.failed => l10n.answerReport_failed,
      },
      duration: const Duration(seconds: 3),
    );
    // 실패하면 적은 글이 사라지지 않게 시트를 남긴다.
    if (outcome != AnswerReportOutcome.failed) Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final sending = ref.watch(answerReportViewModelProvider);
    final kind = _kind;
    return PerchBottomSheet(
      title: l10n.answerReport_title,
      actions: [
        PerchButton(
          label: l10n.answerReport_send,
          onPressed: kind == null || sending ? null : () => _send(kind),
        ),
        PerchButton.text(
          label: l10n.common_cancel,
          onPressed: () => Navigator.pop(context),
        ),
      ],
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: AppSpacing.lg,
        children: [
          Wrap(
            spacing: AppSpacing.sm,
            children: [
              for (final option in AnswerReportKind.values)
                PerchChip(
                  label: switch (option) {
                    AnswerReportKind.harmful => l10n.answerReport_harmful,
                    AnswerReportKind.offensive => l10n.answerReport_offensive,
                    AnswerReportKind.wrong => l10n.answerReport_wrong,
                    AnswerReportKind.other => l10n.answerReport_other,
                  },
                  selected: option == kind,
                  onSheet: true,
                  onTap: sending
                      ? null
                      : () => setState(() {
                            _kind = option;
                            _detailMissing = false;
                          }),
                ),
            ],
          ),
          PerchTextField(
            controller: _detail,
            hint: l10n.answerReport_detail,
            errorText: _detailMissing ? l10n.answerReport_detailRequired : null,
            onSheet: true,
            maxLines: 3,
            maxLength: 500,
            onChanged: (_) {
              if (_detailMissing) setState(() => _detailMissing = false);
            },
          ),
          Text(
            widget.target.answerId == null
                ? l10n.answerReport_notePhoto
                : l10n.answerReport_noteAnswer,
            style: PerchText.caption.copyWith(color: AppColors.textSecondary),
          ),
        ],
      ),
    );
  }
}
