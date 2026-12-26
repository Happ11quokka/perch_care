import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../l10n/app_localizations.dart';
import '../../models/app_feature.dart';
import '../../models/body_shape.dart';
import '../../models/health_state.dart';
import '../../models/pet.dart';
import '../../models/weight_history.dart';
import '../../theme/colors.dart';
import '../../theme/durations.dart';
import '../../theme/radius.dart';
import '../../theme/spacing.dart';
import '../../theme/typography.dart';
import '../../view_models/feature_switch/feature_switch_view_model.dart';
import '../../widgets/bird_art.dart';
import '../../widgets/perch/perch.dart';
import 'health_text.dart';

/// 체형 단계와 계산 방법 (Figma B1 "체형 카드"의 내용).
///
/// 단계를 보여 줄 수 없는 새(자라는 새, 품종이나 나이를 모르는 새)는 체중 추이만
/// 보여 준다. 단계의 이름과 범위 비교는 수의사 검토(#47) 전이라 [AppFeature.bodyShapeNames]
/// 가 꺼져 있고, 그동안은 새 그림과 다섯 칸의 자리만 보인다. 바탕은 없다. 카드로 쓸 때는 `PerchCard`로 감싼다.
class BodyShapePanel extends ConsumerStatefulWidget {
  const BodyShapePanel({
    super.key,
    required this.pet,
    required this.weights,
    required this.health,
    this.todayMood,
  });

  final Pet pet;
  final WeightHistory weights;

  /// 오늘 고른 기운. 아직 이것을 넣고 계산하지 않은 상태는 보여 주지 않는다.
  final String? todayMood;

  /// 받은 그대로 준다. 다른 새나 앞선 기록의 상태인지는 여기서 가린다.
  final HealthState? health;

  @override
  ConsumerState<BodyShapePanel> createState() => _BodyShapePanelState();
}

class _BodyShapePanelState extends ConsumerState<BodyShapePanel> {
  bool _open = false;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final weights = widget.weights;
    final named = ref.watch(featureEnabledProvider(AppFeature.bodyShapeNames));
    final health =
        widget.health?.petId == widget.pet.id ? widget.health : null;
    // 체중을 모두 지웠는데 서버의 앞선 답이 남아 있을 수 있다.
    final shape = weights.isEmpty ? null : health?.bodyShape;
    final step = shape?.step;
    final current =
        health != null && health.includes(weights, todayMood: widget.todayMood)
            ? health
            : null;
    final text = healthText(context, weights, current);
    // 상태를 따로 말할 때 오늘 체중은 아래의 추이가 말한다.
    final line =
        step == null && text.status != null ? text.status! : text.line;
    final fromUsual = weights.isEmpty ? null : fromUsualText(l10n, current);
    final reason = switch (health?.bodyShape.unavailable) {
      BodyShapeUnavailable.growing => l10n.bodyShape_growing,
      BodyShapeUnavailable.noReference => l10n.bodyShape_noReference,
      BodyShapeUnavailable.referenceUnderReview => l10n.bodyShape_underReview,
      BodyShapeUnavailable.ageUnknown => l10n.bodyShape_ageUnknown,
      BodyShapeUnavailable.noRecentWeight when !weights.isEmpty =>
        l10n.bodyShape_noRecentWeight,
      _ => null,
    };

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      spacing: AppSpacing.md,
      children: [
        BirdArt(
          breedKey: widget.pet.breedKey,
          step: step,
          faint: weights.isEmpty,
          width: 92,
        ),
        // 품종의 범위보다 이 새의 평소가 먼저다.
        if (fromUsual != null)
          Text(
            fromUsual,
            style: PerchText.titleS.copyWith(color: AppColors.textPrimary),
          ),
        Text(
          step == null
              ? l10n.bodyShape_trend
              : named
                  ? l10n.bodyShape_step(step.number, _name(l10n, step))
                  : l10n.bodyShape_title,
          semanticsLabel: step == null || named
              ? null
              : l10n.bodyShape_position(step.number),
          style: PerchText.titleS.copyWith(color: AppColors.textPrimary),
        ),
        if (step != null) _StepBar(step),
        Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          spacing: AppSpacing.xs,
          children: [
            Text(
              line,
              semanticsLabel: spokenHealthText(line),
              style: PerchText.body.copyWith(color: AppColors.textSecondary),
            ),
            // 상태만 말한 줄에는 추이가 없다.
            if (step == null && text.status != null)
              _Caption(weightChangeText(context, weights)),
            if (text.advice case final advice?)
              Text(
                advice,
                style: PerchText.body.copyWith(color: AppColors.textPrimary),
              ),
            if (step == null && reason != null) _Caption(reason),
            if (text.status != null) _Caption(text.note!),
          ],
        ),
        if (step != null) ...[
          _Toggle(
            label: named ? l10n.bodyShape_howTo : l10n.bodyShape_howToMethod,
            open: _open,
            onTap: () => setState(() => _open = !_open),
          ),
          AnimatedSize(
            duration: AppDurations.of(context, AppDurations.quick),
            curve: AppCurves.enter,
            alignment: Alignment.topCenter,
            child: _open
                ? _Details(step: step, shape: shape!, named: named)
                : const SizedBox(width: double.infinity),
          ),
        ],
      ],
    );
  }
}

String _name(AppLocalizations l10n, BodyStep step) => switch (step) {
      BodyStep.thin => l10n.bodyShape_thin,
      BodyStep.slightlyLight => l10n.bodyShape_slightlyLight,
      BodyStep.justRight => l10n.bodyShape_justRight,
      BodyStep.slightlyPlump => l10n.bodyShape_slightlyPlump,
      BodyStep.overweight => l10n.bodyShape_overweight,
    };

/// 다섯 칸 중 지금 단계만 진하다. 화면 읽기에는 제목이 자리를 말한다.
class _StepBar extends StatelessWidget {
  const _StepBar(this.step);

  final BodyStep step;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: 240,
      height: 8,
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: AppSpacing.xs,
        children: [
          for (final s in BodyStep.values)
            Expanded(
              child: DecoratedBox(
                decoration: BoxDecoration(
                  color: s == step
                      ? AppColors.textPrimary
                      : AppColors.surfaceSunken,
                  borderRadius: AppRadius.radiusFull,
                ),
              ),
            ),
        ],
      ),
    );
  }
}

class _Toggle extends StatelessWidget {
  const _Toggle({required this.label, required this.open, required this.onTap});

  final String label;
  final bool open;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      expanded: open,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: onTap,
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: 44),
          child: Row(
            children: [
              Expanded(
                child: Text(
                  label,
                  style:
                      PerchText.button.copyWith(color: AppColors.textPrimary),
                ),
              ),
              AnimatedRotation(
                turns: open ? 0.5 : 0,
                duration: AppDurations.of(context, AppDurations.quick),
                child: const PerchIcon(
                  PerchIconData.chevronDown,
                  color: AppColors.textSecondary,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// 계산 방법. [named]면 이 품종의 다섯 구간과 지금 체중과의 비교도 보여 준다.
class _Details extends StatelessWidget {
  const _Details({
    required this.step,
    required this.shape,
    required this.named,
  });

  final BodyStep step;
  final BodyShape shape;
  final bool named;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final range = shape.reference!;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: 10,
      children: [
        const Divider(height: 1, thickness: 1, color: AppColors.surfaceDivider),
        if (named) ...[
          Column(
            spacing: AppSpacing.xs,
            children: [
              for (final (s, grams) in [
                (BodyStep.thin, l10n.bodyShape_below(trimmedWeight(range.min))),
                (
                  BodyStep.slightlyLight,
                  l10n.bodyShape_range(trimmedWeight(range.min), trimmedWeight(range.idealMin)),
                ),
                (
                  BodyStep.justRight,
                  l10n.bodyShape_range(trimmedWeight(range.idealMin), trimmedWeight(range.idealMax)),
                ),
                (
                  BodyStep.slightlyPlump,
                  l10n.bodyShape_range(trimmedWeight(range.idealMax), trimmedWeight(range.max)),
                ),
                (BodyStep.overweight, l10n.bodyShape_above(trimmedWeight(range.max))),
              ])
                _StepRow(
                  label: l10n.bodyShape_row(s.number, _name(l10n, s)),
                  grams: grams,
                  current: s == step,
                ),
            ],
          ),
          Text(
            _comparison(l10n, range),
            style: PerchText.body.copyWith(color: AppColors.textPrimary),
          ),
        ],
        _Caption(l10n.bodyShape_method),
        _Caption(
          shape.weightsUsed < 3
              ? l10n.bodyShape_fewWeights(shape.weightsUsed)
              : l10n.bodyShape_median(shape.weightsUsed),
        ),
      ],
    );
  }

  String _comparison(AppLocalizations l10n, WeightReference range) {
    final weight = shape.weight!;
    final grams = weight.toStringAsFixed(1);
    if (step == BodyStep.justRight) return l10n.bodyShape_similar(grams);

    final light = step.index < BodyStep.justRight.index;
    final off = light
        ? 1 - weight / range.idealMin
        : weight / range.idealMax - 1;
    final percent = (off * 100).round();
    // 경계에서 단계를 유지하는 동안에는 체중이 범위 안일 수도 있다.
    if (percent <= 0) return l10n.bodyShape_edge(grams);
    return light
        ? l10n.bodyShape_lighter(grams, percent)
        : l10n.bodyShape_heavier(grams, percent);
  }
}

class _StepRow extends StatelessWidget {
  const _StepRow({
    required this.label,
    required this.grams,
    required this.current,
  });

  final String label;
  final String grams;
  final bool current;

  @override
  Widget build(BuildContext context) {
    return MergeSemantics(
      child: Semantics(
        selected: current,
        child: Container(
          width: double.infinity,
          constraints: const BoxConstraints(minHeight: 30),
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
          decoration: BoxDecoration(
            color: current ? AppColors.surfaceSunken : null,
            borderRadius: AppRadius.radiusSm,
          ),
          // 글자가 커서 한 줄에 들어가지 않으면 범위가 아래로 내려간다.
          child: Wrap(
            alignment: WrapAlignment.spaceBetween,
            crossAxisAlignment: WrapCrossAlignment.center,
            spacing: AppSpacing.sm,
            children: [
              Text(
                label,
                style: PerchText.chartValue
                    .copyWith(color: AppColors.textPrimary),
              ),
              Text(
                grams,
                style: PerchText.caption.copyWith(
                  color: current
                      ? AppColors.textPrimary
                      : AppColors.textSecondary,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _Caption extends StatelessWidget {
  const _Caption(this.text);

  final String text;

  @override
  Widget build(BuildContext context) => Text(
        text,
        semanticsLabel: spokenHealthText(text),
        style: PerchText.caption.copyWith(color: AppColors.textSecondary),
      );
}
