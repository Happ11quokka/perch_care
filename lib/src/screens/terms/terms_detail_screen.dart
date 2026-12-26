import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../l10n/app_localizations.dart';
import '../../data/terms_content.dart';
import '../../router/navigation_extensions.dart';
import '../../router/route_paths.dart';
import '../../theme/colors.dart';
import '../../theme/large_text.dart';
import '../../theme/spacing.dart';
import '../../theme/typography.dart';
import '../../widgets/perch/perch.dart';

/// 약관 본문 (Figma O4v). 가입할 때와 설정에서 같은 화면을 연다.
class TermsDetailScreen extends StatelessWidget {
  const TermsDetailScreen({super.key, required this.termsType});

  final TermsType termsType;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final title = switch (termsType) {
      TermsType.termsOfService => l10n.terms_termsOfService,
      TermsType.privacyPolicy => l10n.terms_privacyPolicy,
      TermsType.marketing => l10n.terms_marketing,
    };
    final articles = _splitArticles(
      TermsContent.getContent(
        termsType,
        locale: Localizations.localeOf(context).languageCode,
      ),
    );

    return Scaffold(
      backgroundColor: AppColors.surfaceCard,
      body: SafeArea(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            PerchTopBar(
              padding: const EdgeInsets.symmetric(horizontal: AppSpacing.xs),
              leading: IconButton(
                tooltip: l10n.a11y_goBack,
                constraints: const BoxConstraints(minWidth: 44, minHeight: 44),
                onPressed: () => _leave(context),
                icon: const PerchIcon(PerchIconData.back),
              ),
              title: title,
              actions: const [],
            ),
            Expanded(
              child: SingleChildScrollView(
                padding: const EdgeInsets.symmetric(
                  horizontal: AppSpacing.xl,
                  vertical: AppSpacing.lg,
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  spacing: AppSpacing.xxl,
                  children: [
                    for (final article in articles) _Article(article),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  /// 가입 쪽(/terms/detail)과 프로필 아래(/profile/terms/detail)가 함께 쓰므로,
  /// 돌아갈 화면이 없으면 지금 위치를 보고 갈 곳을 정한다.
  void _leave(BuildContext context) {
    final location = GoRouterState.of(context).matchedLocation;
    context.popOrGo(
      location.startsWith(RoutePaths.profile)
          ? RoutePaths.profile
          : RoutePaths.login,
    );
  }
}

typedef _ArticleText = ({String heading, String body});

/// 조 제목의 첫머리. 방침과 소식 수신 동의는 "1. "처럼 번호로 나뉜다.
final _headingStart =
    RegExp(r'제\d+조|부칙|Article \d+|Addendum|第.+?条|附则|\d+\. ');

/// 글을 조로 나눈다. 글자는 바꾸지 않고 조 사이의 빈 줄만 간격으로 바꾼다.
///
/// 영어 약관은 본문 항목도 "1. "로 시작하므로 빈 줄 다음에 오는 줄만 제목으로 본다.
/// 글의 첫 줄(첫 조나 글 이름)은 늘 제목이다.
List<_ArticleText> _splitArticles(String content) {
  final lines = content.split('\n');
  final starts = [
    for (final (i, line) in lines.indexed)
      if (i == 0 ||
          (lines[i - 1].isEmpty && _headingStart.matchAsPrefix(line) != null))
        i,
  ];
  return [
    for (final (n, start) in starts.indexed)
      (
        heading: lines[start],
        body: lines
            .sublist(
              start + 1,
              n + 1 < starts.length ? starts[n + 1] : lines.length,
            )
            .join('\n')
            .replaceAll(RegExp(r'^\n+|\n+$'), ''),
      ),
  ];
}

class _Article extends StatelessWidget {
  const _Article(this.article);

  final _ArticleText article;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: AppSpacing.md,
      children: [
        Semantics(
          header: true,
          child: Text(
            article.heading,
            // 큰 글씨에서는 긴 영어 낱말이 줄 가운데서 끊기지 않게 한 단계 줄인다.
            style: (usesLargeText(context)
                    ? PerchText.button
                    : PerchText.titleS)
                .copyWith(color: AppColors.textPrimary),
          ),
        ),
        Text(
          article.body,
          style: PerchText.bodyS.copyWith(color: AppColors.textSecondary),
        ),
      ],
    );
  }
}
