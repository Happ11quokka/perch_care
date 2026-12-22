import 'package:flutter/material.dart';

import '../../../l10n/app_localizations.dart';
import '../../models/body_shape.dart';
import '../../models/health_state.dart';
import '../../models/weight_history.dart';

/// 건강 상태를 말로 옮긴 것. [status]는 아직 말할 수 없으면 null이다.
///
/// [health]는 화면의 [weights]까지 넣고 계산한 상태일 때만 준다.
({String? status, String line, String? note}) healthText(
  BuildContext context,
  WeightHistory weights,
  HealthState? health,
) {
  final l10n = AppLocalizations.of(context);
  final status = switch (health?.message) {
    HealthMessage.stable => l10n.health_stable,
    HealthMessage.changed => l10n.health_changed,
    HealthMessage.reweigh => l10n.health_reweigh,
    HealthMessage.tracking || HealthMessage.needRecords || null => null,
  };
  // 체중만 있으면 체형을 알 수 있는 새의 첫 기록 전.
  final awaitsShape = weights.isEmpty &&
      health?.bodyShape.unavailable == BodyShapeUnavailable.noRecentWeight;
  return (
    status: status,
    line: status != null
        ? '$status · ${_weight(context, weights)}'
        : awaitsShape
            ? l10n.bodyShape_firstWeight
            : weightChangeText(context, weights),
    note: switch (health?.message) {
      HealthMessage.tracking => l10n.health_trackingOnly,
      HealthMessage.needRecords =>
        l10n.health_needRecords(health!.recordsNeeded),
      null => null,
      _ => l10n.health_notDiagnosis,
    },
  );
}

/// 오늘 체중, 없으면 지난 체중과 그 날짜.
String _weight(BuildContext context, WeightHistory weights) {
  final l10n = AppLocalizations.of(context);
  final now = DateTime.now();
  final today = weights.on(now);
  if (today != null) {
    return l10n.records_weightToday(today.weight.toStringAsFixed(1));
  }
  final last = weights.before(now);
  return last == null
      ? l10n.records_weightNone
      : l10n.records_weightLast(
          last.weight.toStringAsFixed(1),
          MaterialLocalizations.of(context).formatShortMonthDay(last.date),
        );
}

/// 체중과 앞선 기록과의 차이. 좋고 나쁨은 말하지 않는다.
String weightChangeText(BuildContext context, WeightHistory weights) {
  final l10n = AppLocalizations.of(context);
  final now = DateTime.now();
  final text = _weight(context, weights);
  final today = weights.on(now);
  final last = weights.before(now);
  if (today == null || last == null) return text;

  // 화면에 보이는 0.1g 단위로 비교해야 숫자와 말이 어긋나지 않는다.
  final tenths = (today.weight * 10).round() - (last.weight * 10).round();
  final diff = (tenths.abs() / 10).toStringAsFixed(1);
  final fromYesterday = WeightHistory.isDayBefore(last.date, now);
  final change = switch (tenths.sign) {
    0 => fromYesterday ? l10n.records_sameAsYesterday : l10n.records_sameAsLast,
    1 => fromYesterday
        ? l10n.records_moreThanYesterday(diff)
        : l10n.records_moreThanLast(diff),
    _ => fromYesterday
        ? l10n.records_lessThanYesterday(diff)
        : l10n.records_lessThanLast(diff),
  };
  return '$text · $change';
}
