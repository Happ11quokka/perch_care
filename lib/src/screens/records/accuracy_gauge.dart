import 'package:flutter/material.dart';

import '../../../l10n/app_localizations.dart';
import '../../models/health_state.dart';
import '../../theme/colors.dart';
import '../../theme/radius.dart';
import '../../theme/spacing.dart';
import '../../theme/typography.dart';
import '../../widgets/perch/perch.dart';
import 'record_graph.dart';

/// 분석 정확도의 네 칸. 건강 상태 API의 `accuracy`를 나눈다.
///
/// 한 주쯤 이어서 재면 높음, 열흘쯤이면 매우 높음이 된다. 마지막 체중이 일주일
/// 지나면 다시 낮음이다.
enum AccuracyLevel {
  low,
  medium,
  high,
  veryHigh;

  static AccuracyLevel of(double accuracy) => switch (accuracy) {
        < 0.4 => low,
        < 0.7 => medium,
        < 0.95 => high,
        _ => veryHigh,
      };
}

/// 분석 정확도 (Figma "ConfidenceGauge"). 기록이 얼마나 충분한지이고, 새가 얼마나
/// 건강한지가 아니다. 좋고 나쁨의 색을 쓰지 않는다.
class AccuracyGauge extends StatelessWidget {
  /// [health]는 화면의 기록까지 넣고 계산한 상태. 아직 없으면 null이다.
  AccuracyGauge({super.key, required HealthState? health})
      : accuracy = health?.accuracy,
        outlined = true,
        _waiting = health == null;

  /// 이미 계산한 값. null이면 그리지 않는다.
  const AccuracyGauge.of(this.accuracy, {super.key, this.outlined = true})
      : _waiting = false;

  final double? accuracy;

  /// 흰 면 위에 놓일 때의 테두리.
  final bool outlined;
  final bool _waiting;

  @override
  Widget build(BuildContext context) {
    final accuracy = this.accuracy;
    // 급성장기에는 평소와 비교하지 않아 정확도도 없다.
    if (!_waiting && accuracy == null) return const SizedBox.shrink();

    final l10n = AppLocalizations.of(context);
    final level = accuracy == null ? null : AccuracyLevel.of(accuracy);
    final (name, hint) = switch (level) {
      AccuracyLevel.low => (l10n.accuracy_low, l10n.accuracy_lowHint),
      AccuracyLevel.medium => (l10n.accuracy_medium, l10n.accuracy_mediumHint),
      AccuracyLevel.high => (l10n.accuracy_high, l10n.accuracy_highHint),
      AccuracyLevel.veryHigh => (
          l10n.accuracy_veryHigh,
          l10n.accuracy_veryHighHint,
        ),
      null => ('–', l10n.accuracy_waiting),
    };
    final caption = PerchText.caption.copyWith(color: AppColors.textSecondary);

    return MergeSemantics(
      child: PerchCard(
        outlined: outlined,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          spacing: AppSpacing.sm,
          children: [
            Wrap(
              alignment: WrapAlignment.spaceBetween,
              crossAxisAlignment: WrapCrossAlignment.center,
              spacing: AppSpacing.sm,
              children: [
                Text(l10n.accuracy_title, style: caption),
                Text(
                  name,
                  semanticsLabel: level == null ? '' : null,
                  style: PerchText.label.copyWith(color: AppColors.textPrimary),
                ),
              ],
            ),
            Row(
              spacing: AppSpacing.xs,
              children: [
                for (final step in AccuracyLevel.values)
                  Expanded(
                    child: Container(
                      height: 6,
                      decoration: BoxDecoration(
                        color: level != null && step.index <= level.index
                            ? AppColors.textSecondary
                            : AppColors.surfaceSunken,
                        borderRadius: AppRadius.radiusFull,
                      ),
                    ),
                  ),
              ],
            ),
            Text('$hint\n${l10n.accuracy_meaning}', style: caption),
          ],
        ),
      ),
    );
  }
}

/// 기록이 모자랄 때 몇 번 더 하면 되는지 (Figma "DataShortNotice"). 충분하면 없다.
class RecordsNeededNotice extends StatelessWidget {
  const RecordsNeededNotice({
    super.key,
    required this.weighedDays,
    required this.health,
  });

  /// 지금까지 체중을 잰 날 수.
  final int weighedDays;

  /// 화면의 기록까지 넣고 계산한 상태. 없어도 그래프에 모자란 것은 알 수 있다.
  final HealthState? health;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final forTrend = recordsForTrend - weighedDays;
    final forCompare = health?.message == HealthMessage.needRecords
        ? health!.recordsNeeded
        : 0;
    final needed = forTrend > 0 ? forTrend : forCompare;
    if (needed <= 0) return const SizedBox.shrink();

    return MergeSemantics(
      child: PerchCard(
        outlined: true,
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          spacing: AppSpacing.md,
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
                size: 19,
                color: AppColors.onBrandPrimary,
              ),
            ),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                spacing: AppSpacing.sm,
                children: [
                  Text(
                    forTrend > 0
                        ? l10n.graph_needForTrend(needed)
                        : l10n.health_needRecords(needed),
                    style:
                        PerchText.bodyS.copyWith(color: AppColors.textPrimary),
                  ),
                  Wrap(
                    spacing: AppSpacing.sm,
                    runSpacing: AppSpacing.xs,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    children: [
                      Row(
                        mainAxisSize: MainAxisSize.min,
                        spacing: AppSpacing.xs,
                        children: [
                          for (var i = 0; i < recordsForTrend; i++)
                            Container(
                              width: 6,
                              height: 6,
                              decoration: BoxDecoration(
                                shape: BoxShape.circle,
                                color: i < recordsForTrend - needed
                                    ? AppColors.textSecondary
                                    : AppColors.lineDefault,
                              ),
                            ),
                        ],
                      ),
                      Text(
                        l10n.graph_left(needed),
                        style: PerchText.caption.copyWith(
                          color: AppColors.textSecondary,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
