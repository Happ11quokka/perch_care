import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../l10n/app_localizations.dart';
import '../models/photo_check.dart';
import '../theme/app_theme.dart';
import '../theme/colors.dart';
import '../theme/durations.dart';
import '../theme/large_text.dart';
import '../theme/radius.dart';
import '../theme/spacing.dart';
import '../theme/typography.dart';
import 'perch/perch.dart';
import 'pressable_scale.dart';

// 사진 한 장을 받아 AI에게 보내는 화면의 단계들 (Figma CaptureFrame).
// 사진 확인과 사료 성분표 읽기가 함께 쓴다.

extension PhotoErrorText on AppLocalizations {
  /// 사진을 보내지 못한 까닭과 다음에 할 일.
  String photoError(PhotoCheckError error) => switch (error) {
        PhotoCheckError.tooLarge => photo_errorTooLarge,
        PhotoCheckError.unreadable => photo_errorUnreadable,
        PhotoCheckError.tooManyRequests => photo_errorTooMany,
        PhotoCheckError.failed => photo_errorFailed,
      };
}

// ── 촬영 ────────────────────────────────────────────────────────────────

class PhotoCaptureView extends StatelessWidget {
  const PhotoCaptureView({
    super.key,
    required this.title,
    required this.guide,
    required this.badge,
    required this.accessDenied,
    required this.pickFailed,
    required this.onPick,
    required this.onClose,
    this.otherWay,
  });

  final String title;

  /// 네모 안의 안내와 그 아래 알약.
  final String guide;
  final String badge;

  /// 카메라나 앨범 권한을 거부했다. 설정과 앨범으로 안내한다.
  final bool accessDenied;
  final bool pickFailed;
  final void Function(bool fromCamera) onPick;
  final VoidCallback onClose;

  /// 사진 없이 하는 방법.
  final ({String label, VoidCallback onTap})? otherWay;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final light = PerchText.bodyS.copyWith(color: AppColors.white);
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: AppTheme.lightStatusBar,
      child: Scaffold(
        backgroundColor: AppColors.textPrimary,
        body: SafeArea(
          child: Column(
            children: [
              _Header(
                title: title,
                color: AppColors.white,
                onClose: onClose,
              ),
              Expanded(
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(
                    AppSpacing.xxl,
                    AppSpacing.xxl,
                    AppSpacing.xxl,
                    0,
                  ),
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Flexible(
                        child: Container(
                          width: double.infinity,
                          height: 420,
                          decoration: BoxDecoration(
                            borderRadius: AppRadius.radiusLg,
                            border:
                                Border.all(color: AppColors.white, width: 1.5),
                          ),
                          child: Center(
                            child: SingleChildScrollView(
                              padding: const EdgeInsets.all(AppSpacing.lg),
                              child: Column(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  // 글자가 크면 안내 글이 틀에 다 들어가게 뺀다.
                                  if (!usesLargeText(context)) ...[
                                    const PerchIcon(
                                      PerchIconData.camera,
                                      size: 28,
                                      color: AppColors.white,
                                    ),
                                    const SizedBox(height: AppSpacing.md),
                                  ],
                                  ..._guide(l10n, light),
                                ],
                              ),
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(height: AppSpacing.lg),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: AppSpacing.lg,
                          vertical: AppSpacing.sm,
                        ),
                        decoration: const BoxDecoration(
                          color: AppColors.textSecondary,
                          borderRadius: AppRadius.radiusFull,
                        ),
                        child: Text(
                          badge,
                          textAlign: TextAlign.center,
                          style: PerchText.caption
                              .copyWith(color: AppColors.white),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: AppSpacing.xxl),
              Semantics(
                button: true,
                label: l10n.photo_shutter,
                child: PressableScale(
                  onTap: () => onPick(true),
                  child: Container(
                    width: 72,
                    height: 72,
                    padding: const EdgeInsets.all(5),
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      border: Border.all(color: AppColors.white, width: 3),
                    ),
                    child: const DecoratedBox(
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: AppColors.white,
                      ),
                    ),
                  ),
                ),
              ),
              const SizedBox(height: AppSpacing.md),
              Wrap(
                alignment: WrapAlignment.center,
                spacing: AppSpacing.xl,
                children: [
                  for (final (label, onTap) in [
                    (l10n.photo_album, () => onPick(false)),
                    if (otherWay case final other?) (other.label, other.onTap),
                  ])
                    TextButton(
                      onPressed: onTap,
                      style:
                          TextButton.styleFrom(minimumSize: const Size(44, 44)),
                      child: Text(label, style: light),
                    ),
                ],
              ),
              const SizedBox(height: AppSpacing.md),
            ],
          ),
        ),
      ),
    );
  }

  List<Widget> _guide(AppLocalizations l10n, TextStyle light) {
    if (accessDenied) {
      return [
        Semantics(
          liveRegion: true,
          child: Text(
            l10n.photo_accessDeniedTitle,
            textAlign: TextAlign.center,
            style: PerchText.titleS.copyWith(color: AppColors.white),
          ),
        ),
        const SizedBox(height: AppSpacing.sm),
        Text(
          l10n.photo_accessDeniedBody,
          textAlign: TextAlign.center,
          style: light,
        ),
        // 안드로이드는 카메라 앱을 빌려 써서 권한을 묻지 않는다. 설정에 켤 것도 없다.
        if (defaultTargetPlatform == TargetPlatform.iOS) ...[
          const SizedBox(height: AppSpacing.xl),
          PerchButton.secondary(
            label: l10n.photo_openSettings,
            size: PerchButtonSize.medium,
            onPressed: () => launchUrl(Uri.parse('app-settings:')),
          ),
        ],
      ];
    }
    return [
      Text(
        pickFailed ? l10n.photo_pickFailed : guide,
        textAlign: TextAlign.center,
        style: light,
      ),
    ];
  }
}

// ── 확인 중 ──────────────────────────────────────────────────────────────

class PhotoRunningView extends StatelessWidget {
  const PhotoRunningView({
    super.key,
    required this.title,
    required this.heading,
    required this.body,
    required this.photo,
    required this.onClose,
    this.action,
  });

  final String title;
  final String heading;
  final String body;
  final Uint8List photo;
  final VoidCallback onClose;

  /// 아래에 붙는 버튼.
  final Widget? action;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.surfacePage,
      body: SafeArea(
        child: Column(
          children: [
            _Header(title: title, onClose: onClose),
            Expanded(
              child: Center(
                child: SingleChildScrollView(
                  padding: const EdgeInsets.all(AppSpacing.lg),
                  child: Column(
                    children: [
                      StepPhoto(photo, height: 260),
                      const SizedBox(height: AppSpacing.xxl),
                      const _Dots(),
                      const SizedBox(height: AppSpacing.md),
                      Semantics(
                        liveRegion: true,
                        child: Text(
                          heading,
                          textAlign: TextAlign.center,
                          style: PerchText.titleM
                              .copyWith(color: AppColors.textPrimary),
                        ),
                      ),
                      const SizedBox(height: AppSpacing.sm),
                      Text(
                        body,
                        textAlign: TextAlign.center,
                        style: PerchText.bodyS
                            .copyWith(color: AppColors.textSecondary),
                      ),
                    ],
                  ),
                ),
              ),
            ),
            if (action case final action?)
              Padding(
                padding: const EdgeInsets.fromLTRB(
                  AppSpacing.lg,
                  AppSpacing.sm,
                  AppSpacing.lg,
                  AppSpacing.md,
                ),
                child: action,
              ),
          ],
        ),
      ),
    );
  }
}

/// 점 세 개가 차례로 켜진다. 동작 줄이기를 켜면 첫 점에 멈춘다.
class _Dots extends StatefulWidget {
  const _Dots();

  @override
  State<_Dots> createState() => _DotsState();
}

class _DotsState extends State<_Dots> with SingleTickerProviderStateMixin {
  late final _controller =
      AnimationController(vsync: this, duration: AppDurations.analyzing);

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (MediaQuery.disableAnimationsOf(context)) {
      _controller.value = 0;
    } else if (!_controller.isAnimating) {
      _controller.repeat();
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _controller,
      builder: (context, _) {
        final active = (_controller.value * 3).floor().clamp(0, 2);
        return Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            for (var i = 0; i < 3; i++)
              Container(
                width: 8,
                height: 8,
                margin: const EdgeInsets.symmetric(horizontal: AppSpacing.xs),
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: i == active
                      ? AppColors.brandPrimary
                      : AppColors.lineDefault,
                ),
              ),
          ],
        );
      },
    );
  }
}

// ── 공통 ────────────────────────────────────────────────────────────────

/// 닫기와 제목, 스크롤되는 내용, 아래에 붙은 버튼.
class PhotoStepPage extends StatelessWidget {
  const PhotoStepPage({
    super.key,
    required this.title,
    required this.onClose,
    required this.children,
    required this.actions,
    this.trailing,
  });

  final String title;
  final VoidCallback onClose;
  final List<Widget> children;
  final List<Widget> actions;

  /// 제목 오른쪽의 버튼.
  final Widget? trailing;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.surfacePage,
      body: SafeArea(
        child: Column(
          children: [
            _Header(title: title, onClose: onClose, trailing: trailing),
            Expanded(
              child: SingleChildScrollView(
                padding: const EdgeInsets.all(AppSpacing.lg),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: children,
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(
                AppSpacing.lg,
                AppSpacing.sm,
                AppSpacing.lg,
                AppSpacing.md,
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  for (final (i, action) in actions.indexed) ...[
                    if (i > 0) const SizedBox(height: AppSpacing.sm),
                    action,
                  ],
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _Header extends StatelessWidget {
  const _Header({
    required this.title,
    required this.onClose,
    this.color = AppColors.textPrimary,
    this.trailing,
  });

  final String title;
  final VoidCallback onClose;
  final Color color;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) {
    final close = IconButton(
      tooltip: AppLocalizations.of(context).common_close,
      constraints: const BoxConstraints(minWidth: 44, minHeight: 44),
      onPressed: onClose,
      icon: PerchIcon(PerchIconData.close, color: color),
    );
    final trailing = this.trailing;
    if (trailing != null && usesLargeText(context)) {
      return PerchTopBar(
        padding: const EdgeInsets.symmetric(horizontal: AppSpacing.lg),
        leading: close,
        title: title,
        color: color,
        actions: [trailing],
      );
    }
    return ConstrainedBox(
      constraints: const BoxConstraints(minHeight: 56),
      child: Row(
        children: [
          const SizedBox(width: AppSpacing.lg),
          close,
          Expanded(
            child: PerchBarTitle(
              title,
              textAlign: TextAlign.center,
              color: color,
            ),
          ),
          trailing ?? const SizedBox(width: 44),
          const SizedBox(width: AppSpacing.lg),
        ],
      ),
    );
  }
}

class StepPhoto extends StatelessWidget {
  const StepPhoto(this.photo, {super.key, this.height = 200});

  final Uint8List photo;
  final double height;

  @override
  Widget build(BuildContext context) {
    final placeholder = Container(
      height: height,
      color: AppColors.surfaceSunken,
      alignment: Alignment.center,
      child: const PerchIcon(
        PerchIconData.camera,
        color: AppColors.textSecondary,
      ),
    );
    return ClipRRect(
      borderRadius: AppRadius.radiusLg,
      child: Image.memory(
        photo,
        height: height,
        width: double.infinity,
        fit: BoxFit.cover,
        excludeFromSemantics: true,
        errorBuilder: (_, __, ___) => placeholder,
      ),
    );
  }
}

class StepMessage extends StatelessWidget {
  const StepMessage({super.key, required this.title, required this.body});

  final String title;
  final String body;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      liveRegion: true,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            title,
            style: PerchText.titleM.copyWith(color: AppColors.textPrimary),
          ),
          const SizedBox(height: AppSpacing.sm),
          Text(
            body,
            style: PerchText.bodyS.copyWith(color: AppColors.textSecondary),
          ),
        ],
      ),
    );
  }
}
