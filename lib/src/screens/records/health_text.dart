import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../../../l10n/app_localizations.dart';
import '../../models/body_shape.dart';
import '../../models/health_state.dart';
import '../../models/weight_history.dart';
import '../../theme/large_text.dart';

/// 건강 상태를 말로 옮긴 것. [status]는 아직 말할 수 없으면 null이다.
///
/// [health]는 화면의 [weights]까지 넣고 계산한 상태일 때만 준다. `advice`는 무엇이 달라졌고
/// 무엇을 하면 좋은지다.
({String? status, String line, String? advice, String? note}) healthText(
  BuildContext context,
  WeightHistory weights,
  HealthState? health,
) {
  final l10n = AppLocalizations.of(context);
  final status = _title(l10n, health) ?? switch (health?.message) {
    HealthMessage.stable => l10n.health_stable,
    HealthMessage.plannedLoss => l10n.healthNotice_plannedLoss,
    HealthMessage.changed => l10n.health_changed,
    HealthMessage.reweigh => l10n.health_reweigh,
    HealthMessage.tracking ||
    HealthMessage.needRecords ||
    HealthMessage.slightlyLighter ||
    null =>
      null,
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
    advice: healthAdvice(l10n, health),
    note: switch (health?.message) {
      HealthMessage.stable => l10n.health_stableNote,
      HealthMessage.plannedLoss => l10n.healthNotice_plannedLossNote,
      HealthMessage.slightlyLighter =>
        _lighterThanBefore(l10n, health!) ?? l10n.health_notDiagnosis,
      HealthMessage.tracking => l10n.health_trackingOnly,
      HealthMessage.needRecords =>
        l10n.health_needRecords(health!.recordsNeeded),
      null => null,
      _ => l10n.health_notDiagnosis,
    },
  );
}

/// 알림의 제목. 따로 없으면 null이고 [HealthMessage]의 말을 쓴다.
String? _title(AppLocalizations l10n, HealthState? health) =>
    switch (health?.notice) {
      HealthNotice.noEnergy ||
      HealthNotice.noEnergyLaying =>
        l10n.healthNotice_noEnergy,
      // 조금 돌아온 새에게 "10% 이상 줄었어요"와 "7% 가벼워요"를 함께 말하지 않는다.
      HealthNotice.bigDrop => switch (health!.changeFromUsual) {
          final change? when _percent(change) < 10 =>
            l10n.healthNotice_bigDropPartly,
          _ => l10n.healthNotice_bigDrop,
        },
      HealthNotice.bigDropHeld => l10n.healthNotice_bigDropHeld,
      HealthNotice.checkWeight => l10n.healthNotice_checkWeight,
      HealthNotice.afterWeaning => l10n.healthNotice_afterWeaning,
      HealthNotice.notGaining => l10n.healthNotice_notGaining,
      HealthNotice.losing ||
      HealthNotice.losingWeaning =>
        l10n.healthNotice_losing,
      HealthNotice.slowlyLosing => l10n.healthNotice_slowlyLosing,
      HealthNotice.lighterThanBefore => l10n.healthNotice_lighter,
      HealthNotice.fastGain ||
      HealthNotice.fastGainMaybeEgg =>
        l10n.healthNotice_fastGain,
      _ => null,
    };

/// 알림에 덧붙여 권하는 말. 병 이름은 쓰지 않는다.
String? healthAdvice(AppLocalizations l10n, HealthState? health) {
  final advice = switch (health?.notice) {
    HealthNotice.noEnergy => l10n.healthNotice_noEnergyAdvice,
    HealthNotice.noEnergyLaying => l10n.healthNotice_noEnergyLayingAdvice,
    HealthNotice.bigDrop => l10n.healthNotice_bigDropAdvice,
    HealthNotice.bigDropFirst => l10n.healthNotice_bigDropFirstAdvice,
    HealthNotice.bigDropReturning => l10n.healthNotice_returningAdvice,
    HealthNotice.bigDropHeld => switch ((
        health!.droppedOn,
        health.changeFromUsual,
      )) {
        (final on?, final change?) => l10n.healthNotice_bigDropHeldAdvice(
            DateFormat.yMMMM(l10n.localeName).format(on),
            _percent(change),
          ),
        _ => l10n.healthNotice_askVet,
      },
    HealthNotice.checkWeight => switch (health!.checkWeight) {
        final wrong? => [
            l10n.healthNotice_checkWeightAdvice(
              DateFormat.MMMd(l10n.localeName).format(wrong.date),
              trimmedWeight(wrong.weight),
            ),
            // 그 뒤에 다시 재지 않았으면 정말 그 체중일 수도 있다.
            if (health.message == HealthMessage.reweigh)
              l10n.healthNotice_checkWeightCall,
          ].join(' '),
        null => l10n.healthNotice_askVet,
      },
    HealthNotice.notGaining => l10n.healthNotice_notGainingAdvice,
    HealthNotice.losing => l10n.healthNotice_losingAdvice,
    HealthNotice.losingWeaning => l10n.healthNotice_losingWeaningAdvice,
    HealthNotice.slowlyLosing => switch (health!.changeFromMonthsAgo) {
        final change? =>
          l10n.healthNotice_slowlyLosingAdvice(_percent(change)),
        null => l10n.healthNotice_losingAdvice,
      },
    HealthNotice.lighterThanBefore => switch (_lighterThanBefore(l10n, health!)) {
        final fact? => '$fact ${l10n.healthNotice_nextVisit}',
        null => l10n.healthNotice_askVet,
      },
    HealthNotice.fastGainMaybeEgg => l10n.healthNotice_fastGainEggAdvice,
    HealthNotice.afterWeaning ||
    HealthNotice.fastGain ||
    HealthNotice.unknown =>
      l10n.healthNotice_askVet,
    HealthNotice.plannedLoss || null => null,
  };
  return [
    if (health?.eatingButLosing ?? false) l10n.healthNotice_eatingButLosing,
    ?advice,
  ].join(' ').nullIfEmpty;
}

/// "1년 전보다 12% 가벼워요."
String? _lighterThanBefore(AppLocalizations l10n, HealthState health) =>
    switch ((health.changeFromMonthsAgo, health.comparedMonths)) {
      (final change?, final months?) => l10n.healthNotice_lighterFact(
          months == 12
              ? l10n.healthNotice_yearAgo
              : l10n.healthNotice_monthsAgo(months),
          _percent(change),
        ),
      _ => null,
    };

int _percent(double change) => (change.abs() * 100).round();

/// 30.0 → 30, 62.5 → 62.5
String trimmedWeight(double grams) =>
    grams.toStringAsFixed(grams == grams.roundToDouble() ? 0 : 1);

extension on String {
  String? get nullIfEmpty => isEmpty ? null : this;
}

/// 이 새의 평소와 견준 말. 자라는 동안에는 평소가 날마다 달라져 말하지 않는다.
String? fromUsualText(AppLocalizations l10n, HealthState? health) {
  final change = health?.changeFromUsual;
  if (change == null || health!.growthStage == 'rapid_growth') return null;
  final percent = _percent(change);
  if (percent == 0) return l10n.health_sameAsUsual;
  return change < 0
      ? l10n.health_belowUsual(percent)
      : l10n.health_aboveUsual(percent);
}

/// 오늘 체중, 없으면 어제 체중이나 지난 체중과 그 날짜. "오늘 38.6g"은 갈라지지 않는다.
String _weight(BuildContext context, WeightHistory weights) {
  final l10n = AppLocalizations.of(context);
  final now = DateTime.now();
  final today = weights.on(now);
  if (today != null) {
    return _unbroken(
      context,
      l10n.records_weightToday(today.weight.toStringAsFixed(1)),
    );
  }
  final last = weights.before(now);
  if (last == null) return l10n.records_weightNone;
  final weight = last.weight.toStringAsFixed(1);
  return WeightHistory.isDayBefore(last.date, now)
      ? _unbroken(context, l10n.records_weightYesterday(weight))
      : l10n.records_weightLast(
          weight,
          _unbroken(
            context,
            MaterialLocalizations.of(context).formatShortMonthDay(last.date),
          ),
        );
}

const _noBreakSpace = '\u00A0';
const _wordJoiner = '\u2060';

/// 줄이 바뀔 때 통째로 내려가는 말. 한국어와 중국어는 글자 사이 어디서나 줄이 바뀐다.
///
/// 큰 글씨에서 한 줄에 들어가지 않을 만큼 길면("Yesterday 38.9g") 빈칸에서는 바뀐다.
/// 그러지 않으면 "g"만 떨어진다.
String _unbroken(BuildContext context, String text) => [
      for (final word in text.split(' ')) word.split('').join(_wordJoiner),
    ].join(
      usesLargeText(context) && text.length > 12
          ? ' '
          : '$_wordJoiner$_noBreakSpace$_wordJoiner',
    );

/// [healthText]와 [weightChangeText]의 말을 화면 읽기에 줄 때 쓴다. 줄바꿈을 막는
/// 글자가 "12월"을 끊어 읽게 하지 않도록 뺀다.
String spokenHealthText(String text) =>
    text.replaceAll(_noBreakSpace, ' ').replaceAll(_wordJoiner, '');

/// 체중과 앞선 기록과의 차이, 첫 기록이면 그 말. 좋고 나쁨은 말하지 않는다.
String weightChangeText(BuildContext context, WeightHistory weights) {
  final l10n = AppLocalizations.of(context);
  final now = DateTime.now();
  final text = _weight(context, weights);
  final today = weights.on(now);
  final last = weights.before(now);
  if (today == null) return text;
  if (last == null) {
    // 이력을 받지 못했으면 다른 휴대폰에서 적은 앞선 기록이 있을 수 있다.
    final first = weights.complete && weights.allOn(now).length == 1;
    return first ? '${l10n.weightSheet_first} · $text' : text;
  }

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
