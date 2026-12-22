import '../../../l10n/app_localizations.dart';
import '../../models/registered_food.dart';

/// 사료 종류와 성분을 화면에 쓰는 말.
extension FoodText on AppLocalizations {
  String foodKind(FoodKind kind) => switch (kind) {
        FoodKind.pellet => foodForm_kindPellet,
        FoodKind.seed => foodForm_kindSeed,
        FoodKind.formula => foodForm_kindFormula,
        FoodKind.treat => foodForm_kindTreat,
      };

  String nutrient(Nutrient nutrient) => switch (nutrient) {
        Nutrient.protein => foodForm_protein,
        Nutrient.fat => foodForm_fat,
        Nutrient.fiber => foodForm_fiber,
        Nutrient.ash => foodForm_ash,
        Nutrient.calcium => foodForm_calcium,
        Nutrient.phosphorus => foodForm_phosphorus,
        Nutrient.moisture => foodForm_moisture,
        Nutrient.energy => foodForm_energy,
      };

  /// 봉지에 적힌 대로: `18% 이상`, `3.5kcal/g`.
  String nutrientLabel(Nutrient nutrient, NutrientAmount amount) {
    final unit = nutrient == Nutrient.energy ? 'kcal/g' : '%';
    final text = '${trimmedNumber(amount.value, 3)}$unit';
    return switch (amount.bound) {
      NutrientBound.min => foodForm_atLeast(text),
      NutrientBound.max => foodForm_atMost(text),
      null => text,
    };
  }
}

/// 사료 1g에 든 양: `0.18g`, `8mg`, `3.5kcal`.
String nutrientPerGram(Nutrient nutrient, NutrientAmount amount) =>
    switch (nutrient) {
      Nutrient.energy => '${trimmedNumber(amount.value, 3)}kcal',
      Nutrient.calcium ||
      Nutrient.phosphorus =>
        '${trimmedNumber(amount.value * 10, 2)}mg',
      _ => '${_atLeastTwoDecimals(amount.value / 100)}g',
    };

/// 뒤의 0을 뺀 숫자: 18.0 → 18, 0.80 → 0.8.
String trimmedNumber(double value, int decimals) => value
    .toStringAsFixed(decimals)
    .replaceFirst(RegExp(r'0+$'), '')
    .replaceFirst(RegExp(r'\.$'), '');

String _atLeastTwoDecimals(double value) {
  final text = trimmedNumber(value, 5);
  final dot = text.indexOf('.');
  final decimals = dot < 0 ? 0 : text.length - dot - 1;
  return decimals < 2 ? value.toStringAsFixed(2) : text;
}
