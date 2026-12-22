import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../l10n/app_localizations.dart';
import '../../models/meal.dart';
import '../../models/registered_food.dart';
import '../../router/routes/food_routes.dart';
import '../../theme/colors.dart';
import '../../theme/spacing.dart';
import '../../theme/typography.dart';
import '../../view_models/food/registered_foods_view_model.dart';
import '../../widgets/app_loading.dart';
import '../../widgets/perch/perch.dart';
import '../food/nutrient_text.dart';
import 'gram_wheel.dart';

/// 사료 시트에서 고른 것.
sealed class FoodSheetResult {
  const FoodSheetResult();
}

class FoodPicked extends FoodSheetResult {
  const FoodPicked(this.food, this.grams);

  final RegisteredFood food;
  final double grams;
}

/// `건너뛰기`를 눌렀다. 사료 없이 다음 단계로 간다.
class FoodSkipped extends FoodSheetResult {
  const FoodSkipped();
}

/// 사료 시트(S2a)를 연다. 저장은 부른 쪽이 한다. 고르지 않고 닫으면 null.
///
/// [history]는 이 새의 지난 기록이다. [date]까지의 마지막 사료와 양에서 시작한다.
Future<FoodSheetResult?> showFoodSheet(
  BuildContext context, {
  required String title,
  required MealHistory history,
  required DateTime date,
}) {
  return showPerchBottomSheet<FoodSheetResult>(
    context,
    builder: (_) => _FoodSheet(title: title, history: history, date: date),
  );
}

class _FoodSheet extends ConsumerStatefulWidget {
  const _FoodSheet({
    required this.title,
    required this.history,
    required this.date,
  });

  final String title;
  final MealHistory history;
  final DateTime date;

  @override
  ConsumerState<_FoodSheet> createState() => _FoodSheetState();
}

class _FoodSheetState extends ConsumerState<_FoodSheet> {
  /// 처음 기록하는 사료의 시작값.
  static const int _firstGrams = 5;

  /// 고른 사료. 처음에는 마지막으로 먹인 사료다.
  late String? _foodId = widget.history.last(widget.date)?.foodId;

  late int _grams = _lastGrams(_foodId) ?? _firstGrams;
  late final _wheel = FixedExtentScrollController(initialItem: _grams);

  @override
  void dispose() {
    _wheel.dispose();
    super.dispose();
  }

  int? _lastGrams(String? foodId) => foodId == null
      ? null
      : widget.history
          .last(widget.date, foodId: foodId)
          ?.grams
          .round()
          .clamp(0, GramWheel.max);

  void _select(RegisteredFood food) {
    final last = _lastGrams(food.id);
    setState(() {
      _foodId = food.id;
      _grams = last ?? _grams;
    });
    if (last != null && _wheel.hasClients) _wheel.jumpToItem(last);
  }

  Future<void> _register() async {
    final food = await context.pushNamed<RegisteredFood>(foodRegisterRoute);
    if (food != null && mounted) _select(food);
  }

  /// 고른 사료. 지난 사료가 지워졌으면 목록의 첫 사료다.
  RegisteredFood _selectedIn(List<RegisteredFood> foods) =>
      foods.firstWhere((f) => f.id == _foodId, orElse: () => foods.first);

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final foods = ref.watch(registeredFoodsViewModelProvider);
    final list = foods.valueOrNull ?? const <RegisteredFood>[];
    final skip = PerchButton.text(
      label: l10n.birdRegister_skip,
      onPressed: () => Navigator.of(context).pop(const FoodSkipped()),
    );

    if (list.isEmpty) {
      final loading = foods.isLoading;
      return PerchBottomSheet(
        title: widget.title,
        actions: [
          if (!loading)
            PerchButton(label: l10n.foodSheet_addFood, onPressed: _register),
          skip,
        ],
        child: loading
            ? SizedBox(height: 200, child: AppLoading.fullPage())
            : Text(
                l10n.foodSheet_empty,
                style: PerchText.body.copyWith(color: AppColors.textSecondary),
              ),
      );
    }

    final selected = _selectedIn(list);
    if (selected.id != _foodId) {
      // 처음 기록하거나 지난 사료가 지워졌다. 이 사료의 지난 양으로 휠을 맞춘다.
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted && selected.id != _foodId) _select(selected);
      });
    }
    return PerchBottomSheet(
      title: widget.title,
      actions: [
        PerchButton(
          label: l10n.common_save,
          onPressed: () => Navigator.of(context)
              .pop(FoodPicked(selected, _grams.toDouble())),
        ),
        skip,
      ],
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Wrap(
            spacing: AppSpacing.sm,
            children: [
              for (final food in list)
                PerchChip(
                  label: food.name,
                  selected: food.id == selected.id,
                  onSheet: true,
                  onTap: () => _select(food),
                ),
              PerchChip(
                label: l10n.foodSheet_addFood,
                icon: PerchIconData.plus,
                selected: false,
                onTap: _register,
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.md),
          GramWheel(
            controller: _wheel,
            value: _grams,
            onChanged: (grams) => setState(() => _grams = grams),
          ),
          const SizedBox(height: AppSpacing.sm),
          Text(
            _caption(l10n, selected),
            textAlign: TextAlign.center,
            style: PerchText.caption.copyWith(color: AppColors.textSecondary),
          ),
        ],
      ),
    );
  }

  String _caption(AppLocalizations l10n, RegisteredFood food) {
    final last = widget.history.last(widget.date, foodId: food.id);
    if (last == null) return l10n.foodSheet_first(food.name);
    final grams = trimmedNumber(last.grams, 1);
    final day = DateUtils.dateOnly(widget.date);
    // 그때 적은 이름을 보여 준다.
    if (DateUtils.isSameDay(last.date, day)) {
      return l10n.foodSheet_today(grams, last.foodName);
    }
    if (DateUtils.isSameDay(last.date, DateUtils.addDaysToDate(day, -1))) {
      return l10n.foodSheet_yesterday(grams, last.foodName);
    }
    return l10n.foodSheet_last(
      MaterialLocalizations.of(context).formatShortMonthDay(last.date),
      grams,
      last.foodName,
    );
  }
}
