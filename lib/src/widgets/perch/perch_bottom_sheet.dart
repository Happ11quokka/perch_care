import 'dart:math' as math;

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';

import '../../theme/colors.dart';
import '../../theme/durations.dart';
import '../../theme/radius.dart';
import '../../theme/spacing.dart';
import '../../theme/typography.dart';

/// 열려 있는 시트 중 앱이 저절로 닫으면 안 되는 것의 수. 적던 내용이 있거나 급할 때
/// 쓰는 시트다.
ValueListenable<int> get openKeptSheets => _openKeptSheets;
final _openKeptSheets = ValueNotifier<int>(0);

/// 개편 바텀 시트를 연다. [builder]는 보통 [PerchBottomSheet]를 돌려준다.
///
/// 하단 탭바까지 덮도록 최상위 Navigator에 띄운다. 입력하는 시트면 [keep]을 켠다.
/// 알림을 누르거나 로그인이 풀려도 사용자가 닫을 때까지 남는다.
Future<T?> showPerchBottomSheet<T>(
  BuildContext context, {
  required WidgetBuilder builder,
  bool keep = false,
}) async {
  if (keep) _openKeptSheets.value++;
  try {
    return await _show<T>(context, builder, keep: keep);
  } finally {
    if (keep) _openKeptSheets.value--;
  }
}

/// [route]가 `keep`을 켠 시트인지.
bool isKeptSheet(Route<dynamic> route) => route.settings.arguments == _kept;
const _kept = #keptSheet;

Future<T?> _show<T>(
  BuildContext context,
  WidgetBuilder builder, {
  required bool keep,
}) {
  return showModalBottomSheet<T>(
    context: context,
    routeSettings: keep ? const RouteSettings(arguments: _kept) : null,
    useRootNavigator: true,
    isScrollControlled: true,
    useSafeArea: true,
    backgroundColor: Colors.transparent,
    elevation: 0,
    barrierColor: AppColors.scrim,
    sheetAnimationStyle: AnimationStyle(
      duration: AppDurations.of(context, AppDurations.sheet),
      reverseDuration: AppDurations.of(context, AppDurations.quick),
      curve: AppCurves.enter,
    ),
    builder: builder,
  );
}

/// 공통 바텀 시트 틀: 손잡이 · 제목 · 내용 · 버튼.
///
/// 내용이 길거나 글자가 커서 화면을 넘으면 손잡이 아래가 스크롤된다.
/// 키보드가 올라오면 그만큼 위로 밀린다.
class PerchBottomSheet extends StatelessWidget {
  const PerchBottomSheet({
    super.key,
    this.title,
    required this.child,
    this.actions = const [],
    this.pinnedAction,
  });

  final String? title;
  final Widget child;

  /// 아래에 세로로 쌓는 버튼. 보통 주 버튼 하나와 `PerchButton.text` 하나.
  final List<Widget> actions;

  /// 내용을 내려도 시트 아래에 남는 버튼. 내용이 길어도 늘 보여야 할 때만 쓴다.
  final Widget? pinnedAction;

  @override
  Widget build(BuildContext context) {
    final media = MediaQuery.of(context);
    final bottom =
        math.max(AppSpacing.xxl, media.padding.bottom + AppSpacing.lg);
    return Padding(
      padding: EdgeInsets.only(bottom: media.viewInsets.bottom),
      child: Material(
        color: AppColors.surfaceCard,
        borderRadius: AppRadius.sheet,
        clipBehavior: Clip.antiAlias,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const SheetHandle(),
            Flexible(
              child: SingleChildScrollView(
                padding: EdgeInsets.fromLTRB(
                  AppSpacing.xl,
                  AppSpacing.xl,
                  AppSpacing.xl,
                  pinnedAction == null ? bottom : AppSpacing.lg,
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    if (title != null) ...[
                      Semantics(
                        header: true,
                        child: Text(
                          title!,
                          style: PerchText.titleM
                              .copyWith(color: AppColors.textPrimary),
                        ),
                      ),
                      const SizedBox(height: AppSpacing.xl),
                    ],
                    child,
                    for (final (i, action) in actions.indexed) ...[
                      SizedBox(height: i == 0 ? AppSpacing.xl : AppSpacing.sm),
                      action,
                    ],
                  ],
                ),
              ),
            ),
            if (pinnedAction case final action?)
              DecoratedBox(
                decoration: const BoxDecoration(
                  border: Border(top: BorderSide(color: AppColors.lineDefault)),
                ),
                child: Padding(
                  padding: EdgeInsets.fromLTRB(
                    AppSpacing.xl,
                    AppSpacing.sm,
                    AppSpacing.xl,
                    bottom,
                  ),
                  child: action,
                ),
              ),
          ],
        ),
      ),
    );
  }
}

/// 시트 위 손잡이 (Figma "SheetHandle").
class SheetHandle extends StatelessWidget {
  const SheetHandle({super.key});

  @override
  Widget build(BuildContext context) {
    return const SizedBox(
      height: 20,
      child: Center(
        child: DecoratedBox(
          decoration: BoxDecoration(
            color: AppColors.lineDefault,
            borderRadius: AppRadius.radiusFull,
          ),
          child: SizedBox(width: 36, height: 4),
        ),
      ),
    );
  }
}
