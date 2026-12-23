import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../l10n/app_localizations.dart';
import '../../repositories/auth_repository.dart';
import '../../router/navigation_extensions.dart';
import '../../router/notification_navigation.dart';
import '../../router/route_paths.dart';
import '../../router/session_watcher.dart';
import '../../router/start_location.dart';
import '../../theme/colors.dart';
import '../../theme/spacing.dart';
import '../../theme/typography.dart';
import '../../view_models/auth/session_view_model.dart';
import '../../view_models/auth/start_destination.dart';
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
    this.onBack,
    this.canLeave = true,
  });

  final String title;
  final String? subtitle;

  /// 제목 아래 내용. 사이 간격은 16.
  final List<Widget> children;

  /// 아래에 쌓는 버튼. 사이 간격은 8.
  final List<Widget> actions;

  /// 뒤로 버튼. 주지 않으면 앞 화면이나 로그인 첫 화면으로 간다.
  final VoidCallback? onBack;

  /// 답을 기다리는 동안 나가면 로그인됐는데도 다음 화면으로 가지 못한다.
  final bool canLeave;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return PopScope(
      canPop: canLeave,
      child: Scaffold(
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
                    onPressed: canLeave
                        ? onBack ?? () => context.popOrGo(RoutePaths.login)
                        : null,
                    icon: const PerchIcon(PerchIconData.back),
                  ),
                ),
              ),
              Expanded(
                child: GestureDetector(
                  excludeFromSemantics: true,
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
/// 쓰던 중에 로그인이 풀렸고 같은 사람이면 덮어 둔 화면으로 돌아간다. 로그인 전에 알림을
/// 눌렀으면 그 화면을 연다. 새를 등록하기 전이면 첫 사용 흐름을 먼저 한다.
void goAfterLogin(BuildContext context, LoginAuthenticated outcome) {
  final destination =
      startDestination(isLoggedIn: true, firstUseStep: outcome.firstUseStep);
  final resumed = ProviderScope.containerOf(context, listen: false)
      .read(sessionViewModelProvider.notifier)
      .resumed;
  if (resumed &&
      destination != StartDestination.reagree &&
      !NotificationNavigation.hasPending &&
      returnToCovered(GoRouter.of(context))) {
    return;
  }
  context.go(startLocation(destination));
}
