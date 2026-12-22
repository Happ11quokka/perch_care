import 'package:flutter/material.dart';

import '../../../l10n/app_localizations.dart';
import '../../router/navigation_extensions.dart';
import '../../router/route_paths.dart';
import '../../theme/colors.dart';
import '../../theme/durations.dart';
import '../../theme/radius.dart';
import '../../theme/spacing.dart';
import '../../theme/typography.dart';
import '../../widgets/perch/perch.dart';
import '../../widgets/pressable_scale.dart';

/// 새 프로필과 그 아래 화면들의 틀: 뒤로, 제목, 오른쪽 버튼 하나, 내용.
class BirdPage extends StatelessWidget {
  const BirdPage({
    super.key,
    required this.title,
    required this.child,
    this.trailing,
    this.canLeave = true,
  });

  final String title;
  final Widget child;
  final Widget? trailing;

  /// 되돌릴 수 없는 일을 하는 동안에는 나가지 못하게 한다.
  final bool canLeave;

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
                  padding: const EdgeInsets.symmetric(
                    horizontal: AppSpacing.xs,
                  ),
                  child: Row(
                    children: [
                      IconButton(
                        tooltip: AppLocalizations.of(context).a11y_goBack,
                        constraints: const BoxConstraints(
                          minWidth: 44,
                          minHeight: 44,
                        ),
                        onPressed: canLeave
                            ? () => context.popOrGo(RoutePaths.profile)
                            : null,
                        icon: const PerchIcon(PerchIconData.back),
                      ),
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
                      trailing ?? const SizedBox(width: AppSpacing.md),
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

/// 카드 위의 묶음 이름과 카드. [note]는 카드 아래 작은 글이다.
class BirdSection extends StatelessWidget {
  const BirdSection({
    super.key,
    required this.title,
    required this.rows,
    this.note,
  });

  final String title;

  /// 사이에 줄을 긋는다.
  final List<Widget> rows;
  final String? note;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: AppSpacing.sm,
      children: [
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: AppSpacing.xs),
          child: Semantics(
            header: true,
            child: Text(
              title,
              style: PerchText.chartValue.copyWith(
                color: AppColors.textSecondary,
              ),
            ),
          ),
        ),
        PerchCard(
          padding: const EdgeInsets.symmetric(horizontal: AppSpacing.lg),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              for (final (i, row) in rows.indexed) ...[
                if (i > 0)
                  const Divider(
                    height: 1,
                    thickness: 1,
                    color: AppColors.lineDefault,
                  ),
                row,
              ],
            ],
          ),
        ),
        if (note case final note?)
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: AppSpacing.xs),
            child: Text(
              note,
              style: PerchText.caption.copyWith(color: AppColors.textSecondary),
            ),
          ),
      ],
    );
  }
}

/// 누르면 다른 화면으로 가는 행.
class BirdLinkRow extends StatelessWidget {
  const BirdLinkRow({
    super.key,
    required this.label,
    required this.onTap,
    this.leading,
  });

  final String label;
  final VoidCallback onTap;
  final Widget? leading;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      container: true,
      button: true,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: onTap,
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: 56),
          child: Row(
            spacing: 10,
            children: [
              ?leading,
              Expanded(
                child: Padding(
                  padding: const EdgeInsets.symmetric(vertical: AppSpacing.sm),
                  child: Text(
                    label,
                    style: PerchText.label.copyWith(
                      color: AppColors.textPrimary,
                    ),
                  ),
                ),
              ),
              const PerchIcon(
                PerchIconData.chevronRight,
                color: AppColors.textSecondary,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// 누르면 제자리에서 펼쳐지는 행 (Figma "B1 · 사진 확인 행", "B1 · 사료 행").
class ExpandableRow extends StatefulWidget {
  const ExpandableRow({
    super.key,
    required this.title,
    this.subtitle,
    this.initiallyOpen = false,
    required this.child,
  });

  final String title;
  final String? subtitle;
  final bool initiallyOpen;
  final Widget child;

  @override
  State<ExpandableRow> createState() => _ExpandableRowState();
}

class _ExpandableRowState extends State<ExpandableRow> {
  late bool _open = widget.initiallyOpen;

  @override
  Widget build(BuildContext context) {
    final duration = AppDurations.of(context, AppDurations.quick);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Semantics(
          container: true,
          button: true,
          expanded: _open,
          child: GestureDetector(
            behavior: HitTestBehavior.opaque,
            onTap: () => setState(() => _open = !_open),
            child: ConstrainedBox(
              constraints: const BoxConstraints(minHeight: 56),
              child: Row(
                spacing: AppSpacing.sm,
                children: [
                  Expanded(
                    child: Padding(
                      padding: const EdgeInsets.symmetric(
                        vertical: AppSpacing.sm,
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            widget.title,
                            style: PerchText.body.copyWith(
                              color: AppColors.textPrimary,
                            ),
                          ),
                          if (widget.subtitle case final subtitle?)
                            Text(
                              subtitle,
                              style: PerchText.caption.copyWith(
                                color: AppColors.textSecondary,
                              ),
                            ),
                        ],
                      ),
                    ),
                  ),
                  AnimatedRotation(
                    turns: _open ? 0.5 : 0,
                    duration: duration,
                    child: const PerchIcon(
                      PerchIconData.chevronDown,
                      color: AppColors.textSecondary,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
        AnimatedSize(
          duration: duration,
          curve: AppCurves.enter,
          alignment: Alignment.topCenter,
          child: _open
              ? Container(
                  width: double.infinity,
                  margin: const EdgeInsets.only(bottom: AppSpacing.md),
                  padding: const EdgeInsets.all(AppSpacing.md),
                  decoration: const BoxDecoration(
                    color: AppColors.surfaceSunken,
                    borderRadius: AppRadius.radiusMd,
                  ),
                  child: widget.child,
                )
              : const SizedBox(width: double.infinity),
        ),
      ],
    );
  }
}

/// 펼친 칸 안의 작은 글자 버튼.
class InlineAction extends StatelessWidget {
  const InlineAction({
    super.key,
    required this.label,
    required this.onTap,
    this.destructive = false,
  });

  final String label;
  final VoidCallback? onTap;
  final bool destructive;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      container: true,
      button: true,
      enabled: onTap != null,
      child: PressableScale(
        onTap: onTap,
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: 44, minWidth: 44),
          child: Center(
            widthFactor: 1,
            heightFactor: 1,
            child: Text(
              label,
              style: PerchText.chartValue.copyWith(
                color: destructive
                    ? AppColors.statusDangerText
                    : AppColors.textPrimary,
              ),
            ),
          ),
        ),
      ),
    );
  }
}
