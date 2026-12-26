import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../../l10n/app_localizations.dart';
import '../../models/daily_record.dart';
import '../../theme/colors.dart';
import '../../theme/durations.dart';
import '../../theme/large_text.dart';
import '../../theme/spacing.dart';
import '../../theme/typography.dart';
import '../../widgets/bird_art.dart';
import '../../widgets/perch/perch.dart';
import '../../widgets/pressable_scale.dart';
import 'mood_text.dart';

/// 메모 시트에서 고른 것.
sealed class MemoSheetResult {
  const MemoSheetResult();
}

class MemoWritten extends MemoSheetResult {
  const MemoWritten({this.mood, this.notes, this.askAngbaksa = false});

  /// 저장할 때 시트에 있던 값. 비웠으면 null이고, 새로 적을 때는 둘 중 하나는 있다.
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
/// 기운은 [breedKey] 종의 얼굴로 보인다.
///
/// 이미 적은 [mood]와 [notes]에서 시작하고, 모두 비워 저장하면 지우는 것이다.
/// [isToday]가 아니면 "오늘"이라고 하지 않는다. [canSkip]이면 건너뛰기가 보인다.
Future<MemoSheetResult?> showMemoSheet(
  BuildContext context, {
  required String title,
  required String? breedKey,
  Mood? mood,
  String? notes,
  bool isToday = true,
  bool canSkip = true,
}) =>
    showPerchBottomSheet<MemoSheetResult>(
      context, keep: true,
      builder: (_) => _MemoSheet(
        title: title,
        breedKey: breedKey,
        mood: mood,
        notes: notes ?? '',
        isToday: isToday,
        canSkip: canSkip,
      ),
    );

class _MemoSheet extends StatefulWidget {
  const _MemoSheet({
    required this.title,
    required this.breedKey,
    required this.mood,
    required this.notes,
    required this.isToday,
    required this.canSkip,
  });

  final String title;
  final String? breedKey;
  final Mood? mood;
  final String notes;
  final bool isToday;
  final bool canSkip;

  @override
  State<_MemoSheet> createState() => _MemoSheetState();
}

class _MemoSheetState extends State<_MemoSheet> {
  /// 서버는 2000자까지 받는다. 이모지 하나가 여러 자로 세어져 여유를 둔다.
  static const _maxLength = 500;

  late final _notes = TextEditingController(text: widget.notes);
  late Mood? _mood = widget.mood;

  bool get _changed =>
      _mood != widget.mood || _notes.text.trim() != widget.notes.trim();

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

  Widget _choice(Mood mood) => _MoodChoice(
        breedKey: widget.breedKey,
        mood: mood,
        selected: mood == _mood,
        // 다시 누르면 고르지 않은 것으로 돌아간다.
        onTap: () => setState(() => _mood = mood == _mood ? null : mood),
      );

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return PerchBottomSheet(
      title: widget.title,
      actions: [
        ValueListenableBuilder(
          valueListenable: _notes,
          builder: (_, _, _) => PerchButton(
            label: l10n.common_save,
            onPressed: _changed ? _save : null,
          ),
        ),
        if (widget.canSkip)
          PerchButton.text(
            label: l10n.birdRegister_skip,
            onPressed: () => Navigator.of(context).pop(const MemoSkipped()),
          ),
      ],
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            widget.isToday
                ? l10n.memoSheet_mood
                : l10n.memoSheet_moodOnDay,
            style: PerchText.label.copyWith(color: AppColors.textSecondary),
          ),
          const SizedBox(height: AppSpacing.sm),
          if (usesLargeText(context))
            LayoutBuilder(
              builder: (context, constraints) => Wrap(
                runSpacing: AppSpacing.sm,
                children: [
                  for (final mood in Mood.values)
                    SizedBox(
                      width: constraints.maxWidth / 3,
                      child: _choice(mood),
                    ),
                ],
              ),
            )
          else
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                for (final mood in Mood.values) Expanded(child: _choice(mood)),
              ],
            ),
          const SizedBox(height: AppSpacing.sm),
          Text(
            l10n.memoSheet_noEnergyMeaning,
            style: PerchText.caption.copyWith(color: AppColors.textSecondary),
          ),
          if (_mood == Mood.sick) ...[
            const SizedBox(height: AppSpacing.sm),
            if (widget.isToday)
              Semantics(
                liveRegion: true,
                child: Text(
                  l10n.healthNotice_noEnergyAdvice,
                  style: PerchText.label.copyWith(color: AppColors.textPrimary),
                ),
              ),
            _AskAngbaksa(onTap: () => _save(askAngbaksa: true)),
          ],
          const SizedBox(height: AppSpacing.lg),
          Semantics(
            label: l10n.memoSheet_notes,
            child: PerchTextField(
              controller: _notes,
              hint: widget.isToday
                  ? l10n.memoSheet_hint
                  : l10n.memoSheet_hintOnDay,
              onSheet: true,
              maxLines: 6,
              // 출시된 앱에서 더 길게 적은 메모를 고칠 때 잘리지 않게 한다.
              maxLength: math.max(
                _maxLength,
                widget.notes.characters.length,
              ),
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
    required this.breedKey,
    required this.mood,
    required this.selected,
    required this.onTap,
  });

  final String? breedKey;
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
              child: MoodArt(breedKey: breedKey, mood: mood),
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
