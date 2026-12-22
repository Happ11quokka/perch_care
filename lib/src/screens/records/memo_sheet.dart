import 'package:flutter/material.dart';

import '../../../l10n/app_localizations.dart';
import '../../models/daily_record.dart';
import '../../theme/colors.dart';
import '../../theme/durations.dart';
import '../../theme/spacing.dart';
import '../../theme/typography.dart';
import '../../widgets/perch/perch.dart';
import '../../widgets/pressable_scale.dart';
import 'mood_text.dart';

/// 메모 시트에서 고른 것.
sealed class MemoSheetResult {
  const MemoSheetResult();
}

class MemoWritten extends MemoSheetResult {
  const MemoWritten({this.mood, this.notes, this.askAngbaksa = false});

  /// 둘 중 하나는 있다.
  final Mood? mood;
  final String? notes;

  /// 저장한 뒤 앵박사로 간다.
  final bool askAngbaksa;
}

/// `건너뛰기`를 눌렀다.
class MemoSkipped extends MemoSheetResult {
  const MemoSkipped();
}

/// 메모 시트(S3)를 연다. 저장은 부른 쪽이 한다. 고르지 않고 닫으면 null.
Future<MemoSheetResult?> showMemoSheet(
  BuildContext context, {
  required String title,
}) =>
    showPerchBottomSheet<MemoSheetResult>(
      context,
      builder: (_) => _MemoSheet(title: title),
    );

class _MemoSheet extends StatefulWidget {
  const _MemoSheet({required this.title});

  final String title;

  @override
  State<_MemoSheet> createState() => _MemoSheetState();
}

class _MemoSheetState extends State<_MemoSheet> {
  /// 서버는 2000자까지 받는다. 이모지 하나가 여러 자로 세어져 여유를 둔다.
  static const _maxLength = 500;

  final _notes = TextEditingController();
  Mood? _mood;

  @override
  void dispose() {
    _notes.dispose();
    super.dispose();
  }

  void _save({bool askAngbaksa = false}) {
    final notes = _notes.text.trim();
    Navigator.of(context).pop(
      MemoWritten(
        mood: _mood,
        notes: notes.isEmpty ? null : notes,
        askAngbaksa: askAngbaksa,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return PerchBottomSheet(
      title: widget.title,
      actions: [
        ValueListenableBuilder(
          valueListenable: _notes,
          builder: (_, notes, _) => PerchButton(
            label: l10n.common_save,
            onPressed: _mood == null && notes.text.trim().isEmpty
                ? null
                : _save,
          ),
        ),
        PerchButton.text(
          label: l10n.birdRegister_skip,
          onPressed: () => Navigator.of(context).pop(const MemoSkipped()),
        ),
      ],
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            l10n.memoSheet_mood,
            style: PerchText.label.copyWith(color: AppColors.textSecondary),
          ),
          const SizedBox(height: AppSpacing.sm),
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              for (final mood in Mood.values)
                Expanded(
                  child: _MoodChoice(
                    mood: mood,
                    selected: mood == _mood,
                    // 다시 누르면 고르지 않은 것으로 돌아간다.
                    onTap: () => setState(
                      () => _mood = mood == _mood ? null : mood,
                    ),
                  ),
                ),
            ],
          ),
          if (_mood == Mood.sick) ...[
            const SizedBox(height: AppSpacing.sm),
            _AskAngbaksa(onTap: () => _save(askAngbaksa: true)),
          ],
          const SizedBox(height: AppSpacing.lg),
          Semantics(
            label: l10n.memoSheet_notes,
            child: PerchTextField(
              controller: _notes,
              hint: l10n.memoSheet_hint,
              onSheet: true,
              maxLines: 6,
              maxLength: _maxLength,
              keyboardType: TextInputType.multiline,
            ),
          ),
        ],
      ),
    );
  }
}

/// 기운 하나 (Figma "MoodPicker"의 칸).
class _MoodChoice extends StatelessWidget {
  const _MoodChoice({
    required this.mood,
    required this.selected,
    required this.onTap,
  });

  final Mood mood;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      container: true,
      button: true,
      selected: selected,
      inMutuallyExclusiveGroup: true,
      child: PressableScale(
        onTap: onTap,
        child: Column(
          spacing: 6,
          children: [
            AnimatedContainer(
              duration: AppDurations.of(context, AppDurations.feedback),
              width: 60,
              height: 60,
              padding: const EdgeInsets.all(AppSpacing.xs),
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: selected
                    ? AppColors.surfaceSunken
                    : AppColors.surfaceSunken.withValues(alpha: 0),
              ),
              child: Image.asset(
                'assets/images/mood/${mood.value}.png',
                excludeFromSemantics: true,
              ),
            ),
            Text(
              AppLocalizations.of(context).moodLabel(mood),
              textAlign: TextAlign.center,
              style: PerchText.caption.copyWith(
                color:
                    selected ? AppColors.textPrimary : AppColors.textSecondary,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// "없어요"를 골랐을 때만 보이는 길.
class _AskAngbaksa extends StatelessWidget {
  const _AskAngbaksa({required this.onTap});

  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      container: true,
      button: true,
      child: PressableScale(
        onTap: onTap,
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: 44),
          child: Row(
            spacing: AppSpacing.xs,
            children: [
              Flexible(
                child: Text(
                  AppLocalizations.of(context).memoSheet_askAngbaksa,
                  style: PerchText.caption
                      .copyWith(color: AppColors.textSecondary),
                ),
              ),
              const PerchIcon(
                PerchIconData.chevronRight,
                color: AppColors.textSecondary,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
