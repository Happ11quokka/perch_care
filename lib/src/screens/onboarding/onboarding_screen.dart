import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:go_router/go_router.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../../l10n/app_localizations.dart';
import '../../router/route_names.dart';
import '../../theme/colors.dart';
import '../../theme/durations.dart';
import '../../theme/radius.dart';
import '../../theme/spacing.dart';
import '../../theme/typography.dart';
import '../../widgets/perch/perch.dart';

/// 앱 소개 3장 (Figma O2a~c). 넘겨 보거나 건너뛰면 로그인으로 간다.
class OnboardingScreen extends StatefulWidget {
  const OnboardingScreen({super.key});

  @override
  State<OnboardingScreen> createState() => _OnboardingScreenState();
}

class _OnboardingScreenState extends State<OnboardingScreen> {
  static const int _pageCount = 3;

  final _pages = PageController();
  int _page = 0;

  @override
  void dispose() {
    _pages.dispose();
    super.dispose();
  }

  void _next() {
    if (_page == _pageCount - 1) {
      _finish();
      return;
    }
    final duration = AppDurations.of(context, AppDurations.normal);
    if (duration == Duration.zero) {
      _pages.jumpToPage(_page + 1);
    } else {
      _pages.nextPage(duration: duration, curve: AppCurves.enter);
    }
  }

  /// 건너뛰어도 본 것으로 친다. 다음부터는 로그인 화면으로 바로 간다.
  Future<void> _finish() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool('has_completed_onboarding', true);
    if (mounted) context.goNamed(RouteNames.login);
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return Scaffold(
      backgroundColor: AppColors.surfacePage,
      body: SafeArea(
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsetsDirectional.only(end: AppSpacing.xs),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.end,
                children: [
                  PerchButton.text(label: l10n.intro_skip, onPressed: _finish),
                ],
              ),
            ),
            Expanded(
              child: PageView(
                controller: _pages,
                onPageChanged: (page) => setState(() => _page = page),
                children: [
                  _IntroPage(
                    illustration: SvgPicture.asset(
                      'assets/images/bird_cockatiel_lv3.svg',
                      height: 180,
                    ),
                    title: l10n.intro_weightTitle,
                    body: l10n.intro_weightBody,
                  ),
                  _IntroPage(
                    illustration: SvgPicture.asset(
                      'assets/images/angbaksa_circle.svg',
                      width: 96,
                      height: 96,
                    ),
                    title: l10n.intro_askTitle,
                    body: l10n.intro_askBody,
                  ),
                  _IntroPage(
                    illustration: const _StreakSample(),
                    title: l10n.intro_friendTitle,
                    body: l10n.intro_friendBody,
                  ),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.all(AppSpacing.xl),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  _PageDots(
                    page: _page,
                    count: _pageCount,
                    label: l10n.intro_page(_page + 1, _pageCount),
                  ),
                  const SizedBox(height: AppSpacing.xl),
                  PerchButton(
                    label: _page == _pageCount - 1
                        ? l10n.btn_start
                        : l10n.intro_next,
                    onPressed: _next,
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _IntroPage extends StatelessWidget {
  const _IntroPage({
    required this.illustration,
    required this.title,
    required this.body,
  });

  final Widget illustration;
  final String title;
  final String body;

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.xxl,
        vertical: AppSpacing.sm,
      ),
      child: Column(
        children: [
          ExcludeSemantics(child: illustration),
          const SizedBox(height: AppSpacing.xl),
          Semantics(
            header: true,
            child: Text(
              title,
              textAlign: TextAlign.center,
              style: PerchText.titleL.copyWith(color: AppColors.textPrimary),
            ),
          ),
          const SizedBox(height: AppSpacing.xl),
          Text(
            body,
            textAlign: TextAlign.center,
            style: PerchText.body.copyWith(color: AppColors.textSecondary),
          ),
        ],
      ),
    );
  }
}

class _PageDots extends StatelessWidget {
  const _PageDots({
    required this.page,
    required this.count,
    required this.label,
  });

  final int page;
  final int count;
  final String label;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      label: label,
      child: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          for (var i = 0; i < count; i++) ...[
            if (i > 0) const SizedBox(width: 6),
            AnimatedContainer(
              duration: AppDurations.of(context, AppDurations.quick),
              width: i == page ? 20 : 6,
              height: 6,
              decoration: BoxDecoration(
                color: i == page ? AppColors.textPrimary : AppColors.lineDefault,
                borderRadius: BorderRadius.circular(3),
              ),
            ),
          ],
        ],
      ),
    );
  }
}

/// 연속 기록과 친구 줄의 예시 그림. 실제 데이터가 아니므로 화면 읽기에서 뺀다.
class _StreakSample extends StatelessWidget {
  const _StreakSample();

  static const double _width = 320;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final label = PerchText.label.copyWith(color: AppColors.textPrimary);
    // 그림이므로 글자 크기 설정을 따라 커지지 않고, 좁은 화면에서는 통째로 줄어든다.
    return MediaQuery.withNoTextScaling(
      child: FittedBox(
        fit: BoxFit.scaleDown,
        child: Column(
          children: [
            _card(
              Row(
                children: [
                  const PerchIcon(
                    PerchIconData.feather,
                    size: 18,
                    color: AppColors.brandPrimary,
                  ),
                  const SizedBox(width: AppSpacing.sm),
                  Expanded(
                    child: Text.rich(
                      TextSpan(
                        text: '${l10n.intro_sampleStreak}  ',
                        children: [
                          const TextSpan(
                            text: '+1',
                            style: TextStyle(color: AppColors.brandTextOnLight),
                          ),
                          TextSpan(text: '  ${l10n.intro_sampleToday}'),
                        ],
                      ),
                      style: label,
                    ),
                  ),
                ],
              ),
              outlined: true,
            ),
            const SizedBox(height: 10),
            _card(
              Row(
                children: [
                  const DecoratedBox(
                    decoration: BoxDecoration(
                      color: AppColors.surfaceSunken,
                      shape: BoxShape.circle,
                    ),
                    child: SizedBox.square(
                      dimension: 40,
                      child: Center(
                        child: PerchIcon(
                          PerchIconData.birdThumb,
                          size: 18,
                          color: AppColors.textSecondary,
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: AppSpacing.md),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(l10n.intro_sampleFriend, style: label),
                        Text(
                          l10n.intro_sampleTogether,
                          style: PerchText.caption
                              .copyWith(color: AppColors.textSecondary),
                        ),
                      ],
                    ),
                  ),
                  const PerchIcon(
                    PerchIconData.feather,
                    size: 14,
                    color: AppColors.textSecondary,
                  ),
                  const SizedBox(width: AppSpacing.xs),
                  Text(l10n.intro_sampleFriendStreak, style: label),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _card(Widget child, {bool outlined = false}) {
    return Container(
      width: _width,
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.lg,
        vertical: AppSpacing.md,
      ),
      decoration: BoxDecoration(
        color: AppColors.surfaceCard,
        borderRadius: AppRadius.radiusLg,
        border: outlined ? Border.all(color: AppColors.lineDefault) : null,
      ),
      child: child,
    );
  }
}
