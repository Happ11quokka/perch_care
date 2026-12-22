import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../../l10n/app_localizations.dart';
import '../../models/photo_check.dart';
import '../../router/photo_check_navigation.dart';
import '../../theme/colors.dart';
import '../../theme/durations.dart';
import '../../theme/radius.dart';
import '../../theme/spacing.dart';
import '../../theme/typography.dart';
import '../../view_models/health_check/photo_check_view_model.dart';
import '../../widgets/perch/perch.dart';
import '../../widgets/photo_check_result_body.dart';
import '../../widgets/pressable_scale.dart';

/// 사진 확인 (Figma H7a~H7d). `openPhotoCheck`로 열고 [PhotoCheckReturn]을 돌려준다.
class PhotoCheckScreen extends ConsumerWidget {
  const PhotoCheckScreen({super.key, required this.petId});

  final String petId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final state = ref.watch(photoCheckViewModelProvider(petId));
    final vm = ref.read(photoCheckViewModelProvider(petId).notifier);
    final language = Localizations.localeOf(context).languageCode;

    void close({bool askAngbaksa = false}) {
      // 부위를 바꾸는 중에 닫으면 앞의 결과를 돌려준다.
      final record = switch (state) {
        PhotoCheckDone(:final record) => record,
        PhotoCheckRunning(:final previous) => previous,
        _ => null,
      };
      Navigator.of(context).pop(
        record == null && !askAngbaksa
            ? null
            : PhotoCheckReturn(record: record, askAngbaksa: askAngbaksa),
      );
    }

    final view = switch (state) {
      PhotoCheckReady() => _CaptureView(
          state: state,
          onPick: (fromCamera) =>
              vm.pick(fromCamera: fromCamera, language: language),
          onClose: close,
        ),
      PhotoCheckRunning(:final photo) => _RunningView(
          photo: photo,
          onClose: close,
        ),
      PhotoCheckDone(:final photo, :final record) => _Page(
          title: l10n.photo_resultTitle,
          onClose: close,
          actions: [
            PerchButton(
              label: l10n.photo_askMore,
              onPressed: () => close(askAngbaksa: true),
            ),
            PerchButton.text(label: l10n.common_close, onPressed: close),
          ],
          children: [
            _Photo(photo),
            const SizedBox(height: AppSpacing.sm),
            Align(
              alignment: Alignment.centerRight,
              child: _TargetPill(
                target: PhotoTarget.of(record),
                onChange: () async {
                  final target = await _pickTarget(
                    context,
                    current: PhotoTarget.of(record),
                  );
                  if (target == null) return;
                  final failure =
                      await vm.changeTarget(target, language: language);
                  if (failure == null || !context.mounted) return;
                  PerchToast.show(
                    context,
                    failure == PhotoTargetChangeFailure.notVisible
                        ? l10n.photo_changeNotVisible
                        : l10n.photo_changeFailed,
                    duration: const Duration(seconds: 3),
                  );
                },
              ),
            ),
            const SizedBox(height: AppSpacing.lg),
            PhotoCheckResultBody(record: record),
          ],
        ),
      PhotoCheckRetake(:final photo, :final reason) => _Page(
          title: l10n.photo_resultTitle,
          onClose: close,
          actions: [
            PerchButton(label: l10n.photo_retake, onPressed: vm.retake),
            PerchButton.secondary(
              label: l10n.photo_askInText,
              onPressed: () => close(askAngbaksa: true),
            ),
            // 흐린 사진은 부위를 골라도 볼 수 없으므로 다시 찍기만 권한다.
            if (reason != PhotoRetakeReason.blurry)
              PerchButton.text(
                label: l10n.photo_pickTarget,
                onPressed: () async {
                  final target = await _pickTarget(context);
                  if (target != null) {
                    await vm.checkAs(target, language: language);
                  }
                },
              ),
          ],
          children: [
            _Photo(photo),
            const SizedBox(height: AppSpacing.xl),
            _Message(
              title: switch (reason) {
                PhotoRetakeReason.blurry => l10n.photo_retakeBlurryTitle,
                PhotoRetakeReason.noSubject => l10n.photo_retakeNoSubjectTitle,
                PhotoRetakeReason.targetNotVisible =>
                  l10n.photo_retakeNotVisibleTitle,
              },
              body: reason == PhotoRetakeReason.blurry
                  ? l10n.photo_retakeBlurryBody
                  : l10n.photo_retakeNoSubjectBody,
            ),
            const SizedBox(height: AppSpacing.sm),
            Text(
              l10n.photo_retakeNotCounted,
              style: PerchText.caption.copyWith(color: AppColors.textSecondary),
            ),
          ],
        ),
      PhotoCheckLimit(:final limit) => _Page(
          title: l10n.photo_title,
          onClose: close,
          actions: [
            PerchButton(
              label: l10n.photo_askInText,
              onPressed: () => close(askAngbaksa: true),
            ),
            PerchButton.text(label: l10n.common_close, onPressed: close),
          ],
          children: [
            PerchCard(
              child: _Message(
                title: l10n.photo_limitTitle(limit.monthlyLimit),
                body: l10n.photo_limitBody(limit.resetsAt),
              ),
            ),
          ],
        ),
      PhotoCheckFailed(:final photo, :final error) => _Page(
          title: l10n.photo_title,
          onClose: close,
          actions: [
            // 사진이 문제면 같은 사진을 다시 보내도 같다.
            if (error == PhotoCheckError.failed ||
                error == PhotoCheckError.tooManyRequests) ...[
              PerchButton(
                label: l10n.photo_retry,
                onPressed: () => vm.retry(language: language),
              ),
              PerchButton.secondary(
                label: l10n.photo_retake,
                onPressed: vm.retake,
              ),
            ] else
              PerchButton(label: l10n.photo_retake, onPressed: vm.retake),
          ],
          children: [
            _Photo(photo),
            const SizedBox(height: AppSpacing.xl),
            _Message(
              title: l10n.photo_errorTitle,
              body: switch (error) {
                PhotoCheckError.tooLarge => l10n.photo_errorTooLarge,
                PhotoCheckError.unreadable => l10n.photo_errorUnreadable,
                PhotoCheckError.tooManyRequests => l10n.photo_errorTooMany,
                PhotoCheckError.failed => l10n.photo_errorFailed,
              },
            ),
          ],
        ),
    };

    // 뒤로 가기로 닫아도 결과를 돌려준다.
    return PopScope<PhotoCheckReturn>(
      canPop: switch (state) {
        PhotoCheckDone() => false,
        PhotoCheckRunning(:final previous) => previous == null,
        _ => true,
      },
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) close();
      },
      child: view,
    );
  }
}

Future<PhotoTarget?> _pickTarget(BuildContext context, {PhotoTarget? current}) {
  final l10n = AppLocalizations.of(context);
  return showPerchBottomSheet<PhotoTarget>(
    context,
    builder: (sheet) => PerchBottomSheet(
      title: l10n.photo_changeTitle,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          for (final target in PhotoTarget.values)
            Semantics(
              button: true,
              selected: target == current,
              child: InkWell(
                onTap: () => Navigator.of(sheet).pop(target),
                child: ConstrainedBox(
                  constraints: const BoxConstraints(minHeight: 52),
                  child: Row(
                    children: [
                      Expanded(
                        child: Text(
                          l10n.photo_targetName(target.key),
                          style: PerchText.body
                              .copyWith(color: AppColors.textPrimary),
                        ),
                      ),
                      if (target == current)
                        const PerchCheckCircle(selected: true),
                    ],
                  ),
                ),
              ),
            ),
          const SizedBox(height: AppSpacing.md),
          Text(
            l10n.photo_changeNotice,
            style: PerchText.caption.copyWith(color: AppColors.textSecondary),
          ),
        ],
      ),
    ),
  );
}

// ── H7a 촬영 ────────────────────────────────────────────────────────────

class _CaptureView extends StatelessWidget {
  const _CaptureView({
    required this.state,
    required this.onPick,
    required this.onClose,
  });

  final PhotoCheckReady state;
  final void Function(bool fromCamera) onPick;
  final VoidCallback onClose;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final light = PerchText.bodyS.copyWith(color: AppColors.white);
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.light,
      child: Scaffold(
        backgroundColor: AppColors.textPrimary,
        body: SafeArea(
          child: Column(
            children: [
              _Header(
                title: l10n.photo_title,
                color: AppColors.white,
                onClose: onClose,
              ),
              Expanded(
                child: Padding(
                  padding: const EdgeInsets.all(AppSpacing.xxl),
                  child: Center(
                    child: Container(
                      width: double.infinity,
                      height: 420,
                      decoration: BoxDecoration(
                        borderRadius: AppRadius.radiusLg,
                        border: Border.all(color: AppColors.white, width: 1.5),
                      ),
                      child: Center(
                        child: SingleChildScrollView(
                          padding: const EdgeInsets.all(AppSpacing.lg),
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              const PerchIcon(
                                PerchIconData.camera,
                                size: 28,
                                color: AppColors.white,
                              ),
                              const SizedBox(height: AppSpacing.md),
                              ..._guide(l10n, light),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              ),
              Container(
                margin: const EdgeInsets.symmetric(horizontal: AppSpacing.xxl),
                padding: const EdgeInsets.symmetric(
                  horizontal: AppSpacing.lg,
                  vertical: AppSpacing.sm,
                ),
                decoration: const BoxDecoration(
                  color: AppColors.textSecondary,
                  borderRadius: AppRadius.radiusFull,
                ),
                child: Text(
                  l10n.photo_noNeedToPick,
                  style: PerchText.caption.copyWith(color: AppColors.white),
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
              TextButton(
                onPressed: () => onPick(false),
                style: TextButton.styleFrom(minimumSize: const Size(44, 44)),
                child: Text(l10n.photo_album, style: light),
              ),
              const SizedBox(height: AppSpacing.md),
            ],
          ),
        ),
      ),
    );
  }

  List<Widget> _guide(AppLocalizations l10n, TextStyle light) {
    if (state.accessDenied) {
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
        state.pickFailed ? l10n.photo_pickFailed : l10n.photo_frameGuide,
        textAlign: TextAlign.center,
        style: light,
      ),
    ];
  }
}

// ── H7b 확인 중 ─────────────────────────────────────────────────────────

class _RunningView extends StatelessWidget {
  const _RunningView({required this.photo, required this.onClose});

  final Uint8List photo;
  final VoidCallback onClose;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return Scaffold(
      backgroundColor: AppColors.surfacePage,
      body: SafeArea(
        child: Column(
          children: [
            _Header(title: l10n.photo_runningTitle, onClose: onClose),
            Expanded(
              child: Center(
                child: SingleChildScrollView(
                  padding: const EdgeInsets.all(AppSpacing.lg),
                  child: Column(
                    children: [
                      _Photo(photo, height: 260),
                      const SizedBox(height: AppSpacing.xxl),
                      const _Dots(),
                      const SizedBox(height: AppSpacing.md),
                      Semantics(
                        liveRegion: true,
                        child: Text(
                          l10n.photo_runningHeading,
                          textAlign: TextAlign.center,
                          style: PerchText.titleM
                              .copyWith(color: AppColors.textPrimary),
                        ),
                      ),
                      const SizedBox(height: AppSpacing.sm),
                      Text(
                        l10n.photo_runningBody,
                        textAlign: TextAlign.center,
                        style: PerchText.bodyS
                            .copyWith(color: AppColors.textSecondary),
                      ),
                    ],
                  ),
                ),
              ),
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
class _Page extends StatelessWidget {
  const _Page({
    required this.title,
    required this.onClose,
    required this.children,
    required this.actions,
  });

  final String title;
  final VoidCallback onClose;
  final List<Widget> children;
  final List<Widget> actions;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.surfacePage,
      body: SafeArea(
        child: Column(
          children: [
            _Header(title: title, onClose: onClose),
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
  });

  final String title;
  final VoidCallback onClose;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return ConstrainedBox(
      constraints: const BoxConstraints(minHeight: 56),
      child: Row(
        children: [
          const SizedBox(width: AppSpacing.lg),
          IconButton(
            tooltip: AppLocalizations.of(context).common_close,
            constraints: const BoxConstraints(minWidth: 44, minHeight: 44),
            onPressed: onClose,
            icon: PerchIcon(PerchIconData.close, color: color),
          ),
          Expanded(
            child: Semantics(
              header: true,
              child: Text(
                title,
                textAlign: TextAlign.center,
                style: PerchText.titleS.copyWith(color: color),
              ),
            ),
          ),
          const SizedBox(width: 44 + AppSpacing.lg),
        ],
      ),
    );
  }
}

class _Photo extends StatelessWidget {
  const _Photo(this.photo, {this.height = 200});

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

class _Message extends StatelessWidget {
  const _Message({required this.title, required this.body});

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

/// `배설물로 분석했어요 · 바꾸기`
class _TargetPill extends StatelessWidget {
  const _TargetPill({required this.target, required this.onChange});

  final PhotoTarget? target;
  final VoidCallback onChange;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final style = PerchText.caption.copyWith(color: AppColors.textSecondary);
    return Semantics(
      container: true,
      button: true,
      child: PressableScale(
        onTap: onChange,
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: 44),
          child: Center(
            widthFactor: 1,
            heightFactor: 1,
            child: Container(
              padding: const EdgeInsets.symmetric(
                horizontal: AppSpacing.md,
                vertical: AppSpacing.sm,
              ),
              decoration: const BoxDecoration(
                color: AppColors.surfaceSunken,
                borderRadius: AppRadius.radiusFull,
              ),
              child: Text.rich(
                TextSpan(
                  text: '${l10n.photo_checkedAs(target?.key ?? '')}  ·  ',
                  children: [
                    TextSpan(
                      text: l10n.photo_change,
                      style: const TextStyle(
                        color: AppColors.textPrimary,
                        decoration: TextDecoration.underline,
                      ),
                    ),
                  ],
                ),
                style: style,
              ),
            ),
          ),
        ),
      ),
    );
  }
}
