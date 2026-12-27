// 다이얼은 가운데에서 바늘까지 주황색으로 칠한다 (Figma "Scale · 체중").
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:perch_care/l10n/app_localizations.dart';
import 'package:perch_care/src/screens/records/weight_dial.dart';
import 'package:perch_care/src/theme/colors.dart';

void main() {
  Future<void> show(WidgetTester tester, int value) => tester.pumpWidget(
        MaterialApp(
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: Scaffold(
            body: WeightDial(center: 500, value: value, onStep: (_) {}),
          ),
        ),
      );

  final painted = find.byWidgetPredicate(
    (widget) => widget is CustomPaint && widget.size == const Size(200, 150),
  );

  for (final value in [497, 502, 600]) {
    testWidgets('달라졌으면 띠가 있다 ($value)', (tester) async {
      await show(tester, value);
      expect(
        painted,
        paints
          ..arc(color: AppColors.surfaceSunken)
          ..arc(color: AppColors.brandPrimary, strokeWidth: 10),
      );
    });
  }

  testWidgets('그대로면 띠가 없다', (tester) async {
    await show(tester, 500);
    expect(painted, isNot(paints..arc(color: AppColors.brandPrimary)));
  });
}
