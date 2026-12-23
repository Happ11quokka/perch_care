import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../../l10n/app_localizations.dart';
import '../../models/consultation.dart';
import '../../models/health_state.dart';
import '../../theme/colors.dart';
import '../../theme/spacing.dart';
import '../../theme/typography.dart';
import '../../widgets/perch/perch.dart';
import 'question_attachments.dart';

/// 답에 붙인 한 마리의 기록 (A3). AI에 실제로 보낸 것만 보여 준다.
class RecordsCard extends StatelessWidget {
  const RecordsCard({super.key, required this.records});

  final BirdRecords records;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final weights = records.weights;
    final change = records.weightChange;
    final others = [
      if (records.mealDays > 0) l10n.angbaksa_recordsMeals(records.mealDays),
      if (records.noteDays > 0) l10n.angbaksa_recordsNotes(records.noteDays),
      if (records.photoChecks > 0)
        l10n.angbaksa_recordsPhotos(records.photoChecks),
    ];
    final compared = records.isEmpty
        ? null
        : switch (records.comparedWithUsual) {
            final key when key == HealthMessage.stable.key => l10n.health_stable,
            final key when key == HealthMessage.changed.key =>
              l10n.health_changed,
            final key when key == HealthMessage.reweigh.key =>
              l10n.health_reweigh,
            final key when key == HealthMessage.tracking.key =>
              l10n.health_trackingOnly,
            final key when key == HealthMessage.needRecords.key =>
              l10n.angbaksa_recordsFew,
            final key when key == HealthMessage.plannedLoss.key =>
              l10n.healthNotice_plannedLoss,
            final key when key == HealthMessage.slightlyLighter.key =>
              l10n.healthNotice_lighter,
            null => null,
            // 이 앱이 모르는 말은 더 조심스럽게 읽는다.
            _ => l10n.health_changed,
          };

    return PerchCard(
      child: MergeSemantics(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          spacing: AppSpacing.sm,
          children: [
            Text(
              l10n.angbaksa_recordsTitle(records.name, records.days),
              style: PerchText.label.copyWith(color: AppColors.textPrimary),
            ),
            if (records.isEmpty && records.askedDay == null)
              _caption(l10n.angbaksa_recordsNone),
            if (records.askedDay case final day?)
              _caption(
                day.hasRecords
                    ? l10n.angbaksa_recordsDay(attachedDay(l10n, day.date))
                    : l10n.angbaksa_recordsDayNone(attachedDay(l10n, day.date)),
              ),
            if (change != null) ...[
              _caption(
                l10n.angbaksa_recordsWeight(
                  '${change > 0 ? '+' : ''}${change.toStringAsFixed(1)}',
                ),
              ),
              ExcludeSemantics(
                child: SizedBox(
                  width: double.infinity,
                  height: 56,
                  child: CustomPaint(painter: _WeightLine(records)),
                ),
              ),
            ],
            if (weights.isNotEmpty)
              SizedBox(
                width: double.infinity,
                child: Wrap(
                  alignment: WrapAlignment.spaceBetween,
                  spacing: AppSpacing.sm,
                  children: [
                    for (final day in {weights.first, weights.last})
                      _caption(
                        '${day.date.month}/${day.date.day} · '
                        '${day.weight.toStringAsFixed(1)}g',
                      ),
                  ],
                ),
              ),
            if (others.isNotEmpty) _caption(others.join(' · ')),
            if (compared != null) _caption(compared),
          ],
        ),
      ),
    );
  }

  static Widget _caption(String text) => Text(
        text,
        style: PerchText.caption.copyWith(color: AppColors.textSecondary),
      );
}

/// 가로는 실제 날짜 간격, 세로 범위는 적어도 체중의 10%다. 작은 변동을 크게 보이지 않는다.
class _WeightLine extends CustomPainter {
  _WeightLine(this.records);

  final BirdRecords records;

  static const double _dot = 5;

  @override
  void paint(Canvas canvas, Size size) {
    final days = records.weights;
    final weights = days.map((day) => day.weight);
    final low = weights.reduce(math.min);
    final high = weights.reduce(math.max);
    final middle = (low + high) / 2;
    final half = math.max((high - low) / 2, middle * 0.05);
    int at(DateTime day) => DateTime.utc(day.year, day.month, day.day)
        .difference(DateTime.utc(2000))
        .inDays;
    final from = at(days.first.date);
    final span = math.max(at(days.last.date) - from, 1);
    final points = [
      for (final day in days)
        Offset(
          _dot + (at(day.date) - from) / span * (size.width - _dot * 2),
          _dot + (middle + half - day.weight) / (2 * half) *
              (size.height - _dot * 2),
        ),
    ];

    final line = Paint()
      ..color = AppColors.textSecondary
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2
      ..strokeCap = StrokeCap.round;
    final path = Path()..addPolygon(points, false);
    for (final metric in path.computeMetrics()) {
      for (var start = 0.0; start < metric.length; start += 9) {
        canvas.drawPath(metric.extractPath(start, start + 4), line);
      }
    }
    canvas.drawCircle(
      points.last,
      _dot,
      Paint()..color = AppColors.brandPrimary,
    );
  }

  @override
  bool shouldRepaint(_WeightLine old) =>
      old.records.fingerprint != records.fingerprint;
}
