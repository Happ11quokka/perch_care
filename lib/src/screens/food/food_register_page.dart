import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../l10n/app_localizations.dart';
import '../../models/registered_food.dart';
import '../../router/app_tab.dart';
import '../../theme/colors.dart';
import '../../theme/spacing.dart';
import '../../theme/typography.dart';
import '../../view_models/food/registered_foods_view_model.dart';
import '../../widgets/perch/perch.dart';

/// 사료 등록 화면(FD1, FD4, FD7)의 틀: 왼쪽 버튼과 제목, 그 아래 내용.
class FoodRegisterPage extends StatelessWidget {
  const FoodRegisterPage({
    super.key,
    required this.title,
    required this.onLeave,
    this.closes = false,
    required this.child,
  });

  final String title;
  final VoidCallback onLeave;

  /// 뒤로 가기 대신 닫기 모양을 쓴다.
  final bool closes;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return Scaffold(
      backgroundColor: AppColors.surfacePage,
      body: SafeArea(
        child: Column(
          children: [
            ConstrainedBox(
              constraints: const BoxConstraints(minHeight: 56),
              child: Row(
                children: [
                  const SizedBox(width: AppSpacing.xs),
                  IconButton(
                    tooltip: closes ? l10n.common_close : l10n.a11y_goBack,
                    onPressed: onLeave,
                    icon: PerchIcon(
                      closes ? PerchIconData.close : PerchIconData.back,
                    ),
                  ),
                  const SizedBox(width: AppSpacing.xs),
                  Expanded(
                    child: Semantics(
                      header: true,
                      child: Text(
                        title,
                        style: PerchText.titleS.copyWith(
                          color: AppColors.textPrimary,
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: AppSpacing.lg),
                ],
              ),
            ),
            Expanded(child: child),
          ],
        ),
      ),
    );
  }
}

/// 등록한 사료를 앞 화면에 돌려준다. 앞 화면이 없으면 기록 탭으로 간다.
void closeWithFood(BuildContext context, RegisteredFood food) {
  if (context.canPop()) {
    context.pop(food);
  } else {
    context.go(AppTab.records.path);
  }
}

/// 사료를 등록하고, 그 사료를 돌려주며 화면을 닫는다. 실패하면 알리고 그대로 둔다.
Future<void> registerFoodAndClose(
  BuildContext context,
  WidgetRef ref,
  FoodDraft draft,
) async {
  final l10n = AppLocalizations.of(context);
  try {
    final food = await ref
        .read(registeredFoodsViewModelProvider.notifier)
        .register(draft);
    if (!context.mounted) return;
    PerchToast.show(context, l10n.foodForm_saved);
    closeWithFood(context, food);
  } catch (_) {
    if (!context.mounted) return;
    PerchToast.show(
      context,
      l10n.foodForm_saveFailed,
      duration: const Duration(seconds: 3),
    );
  }
}
