import 'package:flutter/material.dart';

import '../../../l10n/app_localizations.dart';
import '../../router/navigation_extensions.dart';
import '../../router/route_paths.dart';
import '../../theme/colors.dart';
import '../../theme/large_text.dart';
import '../../theme/spacing.dart';
import '../../theme/typography.dart';
import '../../widgets/perch/perch.dart';

/// 프로필 아래 화면들의 틀: 뒤로, 제목, 내용.
class SettingsPage extends StatelessWidget {
  const SettingsPage({
    super.key,
    required this.title,
    required this.child,
    this.titleAtStart = false,
    this.canLeave = true,
    this.action,
  });

  final String title;
  final Widget child;

  /// 제목을 뒤로 아이콘 바로 옆에 둔다. 설정 화면들은 가운데, 친구 화면들은 옆이다.
  final bool titleAtStart;

  /// 되돌릴 수 없는 일을 하는 동안에는 나가지 못하게 한다.
  final bool canLeave;

  /// 제목 오른쪽의 버튼 (44x44).
  final Widget? action;

  @override
  Widget build(BuildContext context) {
    return PopScope(
      canPop: canLeave,
      child: Scaffold(
        backgroundColor: AppColors.surfacePage,
        body: SafeArea(
          child: Column(
            children: [
              ConstrainedBox(
                constraints: const BoxConstraints(minHeight: 56),
                child: Padding(
                  padding: EdgeInsetsDirectional.only(
                    start: titleAtStart ? AppSpacing.xs : AppSpacing.lg,
                    end: AppSpacing.lg,
                  ),
                  child: Row(
                    children: [
                      SizedBox.square(
                        dimension: 44,
                        child: IconButton(
                          tooltip: AppLocalizations.of(context).a11y_goBack,
                          onPressed: canLeave
                              ? () => context.popOrGo(RoutePaths.profile)
                              : null,
                          icon: const PerchIcon(PerchIconData.back),
                        ),
                      ),
                      Expanded(
                        child: PerchBarTitle(
                          title,
                          textAlign:
                              titleAtStart ? TextAlign.start : TextAlign.center,
                        ),
                      ),
                      SizedBox(width: 44, child: action),
                    ],
                  ),
                ),
              ),
              Expanded(child: child),
            ],
          ),
        ),
      ),
    );
  }
}

/// 흰 카드 안에 줄로 나눈 행들. [title]은 카드 위의 묶음 이름이다.
class SettingsGroup extends StatelessWidget {
  const SettingsGroup({
    super.key,
    this.title,
    required this.rows,
    this.dividerInset = 0,
  });

  final String? title;
  final List<Widget> rows;

  /// 구분선 좌우의 빈 자리.
  final double dividerInset;

  @override
  Widget build(BuildContext context) {
    final card = PerchCard(
      padding: EdgeInsets.zero,
      child: Column(
        children: [
          for (final (i, row) in rows.indexed) ...[
            if (i > 0)
              Divider(
                height: 1,
                thickness: 1,
                indent: dividerInset,
                endIndent: dividerInset,
                color: AppColors.surfaceDivider,
              ),
            row,
          ],
        ],
      ),
    );
    final title = this.title;
    if (title == null) return card;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      spacing: AppSpacing.sm,
      children: [
        Semantics(
          header: true,
          child: Text(
            title,
            style: PerchText.label.copyWith(color: AppColors.textSecondary),
          ),
        ),
        card,
      ],
    );
  }
}

/// [SettingsGroup]의 행. [onTap]이 있으면 누를 수 있고 오른쪽에 화살표가 붙는다.
class SettingsRow extends StatelessWidget {
  const SettingsRow({
    super.key,
    required this.label,
    this.hint,
    this.value,
    this.leading,
    this.trailing,
    this.onTap,
  });

  final String label;

  /// 이름 아래 작은 글.
  final String? hint;

  /// 오른쪽에 보이는 지금 값.
  final String? value;
  final Widget? leading;

  /// 화살표 대신 넣는 것. 스스로 누를 수 있는 버튼이면 [onTap]을 주지 않는다.
  final Widget? trailing;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final trailing = this.trailing ??
        (onTap == null
            ? null
            : const PerchIcon(
                PerchIconData.chevronRight,
                color: AppColors.textSecondary,
              ));
    // 큰 글씨에서는 값을 이름 아래로 내린다.
    final stacked = usesLargeText(context);
    final value = this.value == null
        ? null
        : Text(
            this.value!,
            textAlign: stacked ? TextAlign.start : TextAlign.end,
            style: PerchText.bodyS.copyWith(color: AppColors.textSecondary),
          );
    final row = Container(
      constraints: const BoxConstraints(minHeight: 56),
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.lg,
        vertical: AppSpacing.sm,
      ),
      child: LayoutBuilder(
        builder: (context, constraints) => Row(
          children: [
            if (leading case final leading?) ...[
              leading,
              const SizedBox(width: AppSpacing.sm),
            ],
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    label,
                    style:
                        PerchText.bodyS.copyWith(color: AppColors.textPrimary),
                  ),
                  if (hint case final hint?)
                    Text(
                      hint,
                      style: PerchText.caption
                          .copyWith(color: AppColors.textSecondary),
                    ),
                  if (stacked) ?value,
                ],
              ),
            ),
            if (value != null && !stacked) ...[
              const SizedBox(width: AppSpacing.md),
              ConstrainedBox(
                // 값이 길어도 이름이 보일 자리를 남긴다.
                constraints:
                    BoxConstraints(maxWidth: constraints.maxWidth * 0.55),
                child: value,
              ),
            ],
            if (trailing != null) ...[
              const SizedBox(width: AppSpacing.xs),
              trailing,
            ],
          ],
        ),
      ),
    );
    if (onTap == null) return row;
    return Semantics(
      container: true,
      button: true,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: onTap,
        child: row,
      ),
    );
  }
}

/// [SettingsGroup]의 켜고 끄는 행.
class SettingsToggleRow extends StatelessWidget {
  const SettingsToggleRow({
    super.key,
    required this.label,
    this.hint,
    required this.value,
    required this.onChanged,
  });

  final String label;
  final String? hint;
  final bool value;
  final ValueChanged<bool> onChanged;

  @override
  Widget build(BuildContext context) {
    return Container(
      constraints: const BoxConstraints(minHeight: 56),
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.lg,
        vertical: AppSpacing.xs,
      ),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // 이름은 스위치가 읽으므로 두 번 읽지 않게 한다.
                ExcludeSemantics(
                  child: Text(
                    label,
                    style:
                        PerchText.bodyS.copyWith(color: AppColors.textPrimary),
                  ),
                ),
                if (hint case final hint?)
                  Text(
                    hint,
                    style: PerchText.caption
                        .copyWith(color: AppColors.textSecondary),
                  ),
              ],
            ),
          ),
          const SizedBox(width: AppSpacing.md),
          PerchToggle(value: value, semanticLabel: label, onChanged: onChanged),
        ],
      ),
    );
  }
}

/// 내용을 받지 못했을 때.
class SettingsLoadFailed extends StatelessWidget {
  const SettingsLoadFailed({
    super.key,
    required this.message,
    required this.onRetry,
  });

  final String message;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(AppSpacing.xl),
        child: Column(
          children: [
            Text(
              message,
              textAlign: TextAlign.center,
              style: PerchText.body.copyWith(color: AppColors.textSecondary),
            ),
            const SizedBox(height: AppSpacing.lg),
            PerchButton.secondary(
              label: AppLocalizations.of(context).hc_retry,
              size: PerchButtonSize.small,
              onPressed: onRetry,
            ),
          ],
        ),
      ),
    );
  }
}
