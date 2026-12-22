import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../l10n/app_localizations.dart';
import '../../router/app_tab.dart';
import '../../router/navigation_extensions.dart';
import 'food_form.dart';
import 'food_register_page.dart';

/// 사료를 직접 적어 등록한다 (FD7). 등록하면 그 사료를 돌려주며 닫힌다.
class FoodManualEntryScreen extends ConsumerWidget {
  const FoodManualEntryScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    return FoodRegisterPage(
      title: l10n.foodForm_manualTitle,
      onLeave: () => context.popOrGo(AppTab.records.path),
      child: FoodForm(
        nutrientsTitle: l10n.foodForm_nutrients,
        nutrientsNote: l10n.foodForm_nutrientsOptional,
        onSave: (draft) => registerFoodAndClose(context, ref, draft),
      ),
    );
  }
}
