import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../l10n/app_localizations.dart';
import '../../router/app_tab.dart';
import '../../router/navigation_extensions.dart';
import '../../router/notification_navigation.dart';
import '../../router/route_names.dart';
import '../../router/route_paths.dart';
import '../../theme/colors.dart';
import '../../theme/spacing.dart';
import '../../theme/typography.dart';
import '../../view_models/auth/post_login_destination.dart';
import '../../widgets/perch/perch.dart';

/// 이메일 로그인·가입·재설정 화면의 공통 틀 (Figma E1~E4): 뒤로, 제목, 내용, 아래 버튼.
///
/// 내용이 짧으면 버튼이 화면 아래에 붙고, 글자가 크거나 키보드가 올라와 넘치면
/// 전체가 함께 스크롤된다.
class AuthPage extends StatelessWidget {
  const AuthPage({
    super.key,
    required this.title,
    this.subtitle,
    required this.children,
    required this.actions,
  });

  final String title;
  final String? subtitle;

  /// 제목 아래 내용. 사이 간격은 16.
  final List<Widget> children;

  /// 아래에 쌓는 버튼. 사이 간격은 8.
  final List<Widget> actions;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return Scaffold(
      backgroundColor: AppColors.surfacePage,
      body: SafeArea(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            SizedBox(
              height: 52,
              child: Padding(
                padding: const EdgeInsets.only(left: AppSpacing.xs),
                child: IconButton(
                  tooltip: l10n.a11y_goBack,
                  onPressed: () => context.popOrGo(RoutePaths.login),
                  icon: const PerchIcon(PerchIconData.back),
                ),
              ),
            ),
            Expanded(
              child: GestureDetector(
                onTap: () => FocusScope.of(context).unfocus(),
                child: CustomScrollView(
                  slivers: [
                    SliverPadding(
                      padding: const EdgeInsets.all(AppSpacing.xl),
                      sliver: SliverToBoxAdapter(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            Semantics(
                              header: true,
                              child: Text(
                                title,
                                style: PerchText.titleL
                                    .copyWith(color: AppColors.textPrimary),
                              ),
                            ),
                            if (subtitle != null) ...[
                              const SizedBox(height: AppSpacing.lg),
                              Text(
                                subtitle!,
                                style: PerchText.bodyS
                                    .copyWith(color: AppColors.textSecondary),
                              ),
                            ],
                            for (final child in children) ...[
                              const SizedBox(height: AppSpacing.lg),
                              child,
                            ],
                          ],
                        ),
                      ),
                    ),
                    SliverFillRemaining(
                      hasScrollBody: false,
                      child: Padding(
                        padding: const EdgeInsets.fromLTRB(
                          AppSpacing.xl,
                          0,
                          AppSpacing.xl,
                          AppSpacing.xl,
                        ),
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.end,
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            for (final (i, action) in actions.indexed) ...[
                              if (i > 0) const SizedBox(height: AppSpacing.sm),
                              action,
                            ],
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// 비밀번호 입력란 아래에 규칙을 붙인다.
class WithPasswordRule extends StatelessWidget {
  const WithPasswordRule({super.key, required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        child,
        const SizedBox(height: 6),
        Text(
          AppLocalizations.of(context).email_passwordRule,
          style: PerchText.caption.copyWith(color: AppColors.textSecondary),
        ),
      ],
    );
  }
}

/// 로그인·가입 화면의 오류. 두 줄이 되는 문구가 있어 기본 토스트보다 오래 보여 준다.
void showAuthError(BuildContext context, String message) => PerchToast.show(
      context,
      message,
      duration: const Duration(seconds: 3),
    );

/// 로그인·가입에 성공한 뒤 이동.
///
/// 로그인 전에 알림을 눌렀으면 그 화면을 연다. 새로 가입한 사람은 설정을 먼저 한다.
void goAfterLogin(BuildContext context, bool? hasPets) {
  final notified = NotificationNavigation.takePendingLocation();
  switch (destinationForHasPets(hasPets)) {
    case PostLoginDestination.onboarding:
      context.goNamed(RouteNames.profileSetup);
    case PostLoginDestination.home:
      context.go(notified ?? AppTab.start.path);
  }
}
