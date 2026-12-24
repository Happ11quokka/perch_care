import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../../l10n/app_localizations.dart';
import '../../models/hospital.dart';
import '../../theme/colors.dart';
import '../../theme/large_text.dart';
import '../../theme/spacing.dart';
import '../../theme/typography.dart';
import '../../view_models/hospital/hospital_search_view_model.dart';
import '../../widgets/perch/perch.dart';
import '../../widgets/pressable_scale.dart';
import 'hospital_parts.dart';
import 'hospital_text.dart';

/// 약도에서 도시의 자리. 가로는 0~1, 세로는 줄 번호다.
///
/// 이름이 겹치지 않게 옮긴 것이라 실제 위치가 아니다. 중국의 공개 지도는 국경선 표기를
/// 심사받으므로 국경선, 해안선, 바탕 지도를 더하지 않는다.
const _places = {
  HospitalRegion.beijing: (0.42, 0),
  HospitalRegion.shenyang: (0.9, 0),
  HospitalRegion.tianjin: (0.66, 1),
  HospitalRegion.zhengzhou: (0.3, 2),
  HospitalRegion.nanjing: (0.7, 2),
  HospitalRegion.suzhou: (0.56, 3),
  HospitalRegion.shanghai: (1.0, 3),
  HospitalRegion.chengdu: (0.0, 4),
  HospitalRegion.wuhan: (0.4, 4),
  HospitalRegion.hangzhou: (0.84, 4),
  HospitalRegion.guangzhou: (0.3, 5),
  HospitalRegion.taipei: (1.0, 5),
  HospitalRegion.dongguan: (0.4, 6),
  HospitalRegion.hongkong: (0.8, 6),
};

/// 중국어권 병원을 도시로 고른다. 지하철 노선도처럼 그린 약도이고, 도시가 적거나 글자가
/// 크면 칩으로 고른다.
class HospitalCityPicker extends StatelessWidget {
  const HospitalCityPicker({
    super.key,
    required this.state,
    required this.onSelected,
  });

  /// 이보다 적으면 그림으로 볼 것이 없다.
  static const _fewestOnDiagram = 3;

  final HospitalSearchState state;

  /// null이면 모든 도시.
  final ValueChanged<HospitalRegion?> onSelected;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final cities = state.regions;
    if (cities.length < _fewestOnDiagram || usesTightText(context)) {
      return HospitalRegionChips(state: state, onSelected: onSelected);
    }
    final selected = state.region;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: AppSpacing.md,
      children: [
        PerchCard(
          child: _Diagram(
            cities: cities,
            selected: selected,
            onSelected: (city) => onSelected(city == selected ? null : city),
          ),
        ),
        Text(
          l10n.hospital_cityNote,
          style: PerchText.caption.copyWith(color: AppColors.textSecondary),
        ),
        if (selected != null)
          Row(
            spacing: AppSpacing.md,
            children: [
              Expanded(
                child: Semantics(
                  header: true,
                  child: Text(
                    l10n.hospital_regionCount(
                      l10n.hospitalRegionName(selected),
                      '${state.countIn(selected)}',
                    ),
                    style: PerchText.titleS
                        .copyWith(color: AppColors.textPrimary),
                  ),
                ),
              ),
              PerchChip(
                label: l10n.hospital_cityAll,
                selected: false,
                onTap: () => onSelected(null),
              ),
            ],
          ),
      ],
    );
  }
}

class _Diagram extends StatelessWidget {
  const _Diagram({
    required this.cities,
    required this.selected,
    required this.onSelected,
  });

  static const _circle = 44.0;
  static const _cityWidth = 70.0;

  final List<({HospitalRegion region, int count})> cities;
  final HospitalRegion? selected;
  final ValueChanged<HospitalRegion> onSelected;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    // 병원이 없는 도시의 줄은 비워 두지 않는다.
    final rows = {for (final c in cities) _places[c.region]!.$2}.toList()
      ..sort();
    final nameHeight = MediaQuery.textScalerOf(context).scale(20);
    final rowHeight = _circle + nameHeight + AppSpacing.sm;

    return SizedBox(
      height: rowHeight * rows.length,
      child: LayoutBuilder(
        builder: (context, constraints) {
          final span = constraints.maxWidth - _cityWidth;
          final centers = {
            for (final (:region, count: _) in cities)
              region: Offset(
                _cityWidth / 2 + _places[region]!.$1 * span,
                rows.indexOf(_places[region]!.$2) * rowHeight + _circle / 2,
              ),
          };
          return Stack(
            children: [
              Positioned.fill(
                child: CustomPaint(
                  painter: _LinePainter(centers.values.toList()),
                ),
              ),
              for (final (:region, :count) in cities)
                Positioned(
                  left: centers[region]!.dx - _cityWidth / 2,
                  top: centers[region]!.dy - _circle / 2,
                  width: _cityWidth,
                  height: _circle + nameHeight,
                  child: _city(l10n, region, count),
                ),
            ],
          );
        },
      ),
    );
  }

  Widget _city(AppLocalizations l10n, HospitalRegion region, int count) {
    final isSelected = region == selected;
    final name = l10n.hospitalRegionName(region);
    return Semantics(
      container: true,
      button: true,
      selected: isSelected,
      label: l10n.hospital_regionCount(name, '$count'),
      excludeSemantics: true,
      onTap: () => onSelected(region),
      child: PressableScale(
        onTap: () => onSelected(region),
        child: Column(
          children: [
            Container(
              width: _circle,
              height: _circle,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color:
                    isSelected ? AppColors.brandPrimary : AppColors.surfaceCard,
                border: Border.all(
                  color: isSelected
                      ? AppColors.brandPrimary
                      : AppColors.textPrimary,
                  width: 2,
                ),
              ),
              child: Text(
                '$count',
                style: PerchText.label.copyWith(color: AppColors.textPrimary),
              ),
            ),
            Expanded(
              child: FittedBox(
                fit: BoxFit.scaleDown,
                child: ColoredBox(
                  // 이름 뒤로 지나가는 선을 가린다.
                  color: AppColors.surfaceCard,
                  child: Text(
                    name,
                    style: PerchText.label.copyWith(
                      color: isSelected
                          ? AppColors.brandTextOnLight
                          : AppColors.textPrimary,
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// 가까운 도시끼리 이어 모두 한 줄기로 만든다. 선은 곧거나 45도로만 꺾인다.
class _LinePainter extends CustomPainter {
  const _LinePainter(this.points);

  final List<Offset> points;

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = AppColors.surfaceDivider
      ..style = PaintingStyle.stroke
      ..strokeWidth = 5
      ..strokeJoin = StrokeJoin.round;
    final joined = [points.first];
    final left = points.skip(1).toList();
    while (left.isNotEmpty) {
      var (from, to) = (joined.first, left.first);
      for (final a in joined) {
        for (final b in left) {
          if ((a - b).distance < (from - to).distance) (from, to) = (a, b);
        }
      }
      final d = to - from;
      final diagonal = math.min(d.dx.abs(), d.dy.abs());
      final turn = to - Offset(diagonal * d.dx.sign, diagonal * d.dy.sign);
      canvas.drawPath(
        Path()
          ..moveTo(from.dx, from.dy)
          ..lineTo(turn.dx, turn.dy)
          ..lineTo(to.dx, to.dy),
        paint,
      );
      joined.add(to);
      left.remove(to);
    }
  }

  @override
  bool shouldRepaint(_LinePainter old) => old.points != points;
}
