import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';

import '../../../l10n/app_localizations.dart';
import '../../models/shelter.dart';
import '../../theme/colors.dart';
import '../../theme/large_text.dart';
import '../../theme/radius.dart';
import '../../theme/spacing.dart';
import '../../theme/typography.dart';
import '../../widgets/perch/perch.dart';

/// 쉼터 연결 화면의 틀 (Figma D0~D8): 머리, 스크롤되는 본문, 바닥 버튼.
class ShelterStepLayout extends StatelessWidget {
  const ShelterStepLayout({
    super.key,
    required this.onBack,
    this.onClose,
    this.progress,
    this.centered = false,
    required this.children,
    this.actions = const [],
  });

  final VoidCallback onBack;

  /// 있으면 오른쪽에 닫기 버튼을 둔다.
  final VoidCallback? onClose;

  /// `(지금, 전체)` 단계.
  final (int, int)? progress;

  /// 그림이 있는 화면은 가운데로 맞춘다.
  final bool centered;
  final List<Widget> children;
  final List<Widget> actions;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    Widget headerButton(String tooltip, PerchIcon icon, VoidCallback tap) =>
        SizedBox.square(
          dimension: 44,
          child: IconButton(tooltip: tooltip, onPressed: tap, icon: icon),
        );

    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(
            AppSpacing.lg,
            0,
            AppSpacing.lg,
            AppSpacing.md,
          ),
          child: Row(
            children: [
              headerButton(
                l10n.a11y_goBack,
                const PerchIcon(PerchIconData.back, size: 20),
                onBack,
              ),
              const Spacer(),
              if (progress case (final step, final total))
                Text(
                  '$step/$total',
                  semanticsLabel: l10n.shelter_progress(step, total),
                  style: PerchText.caption.copyWith(
                    color: AppColors.textSecondary,
                  ),
                ),
              const SizedBox(width: AppSpacing.xs),
              if (onClose case final onClose?)
                headerButton(
                  l10n.a11y_close,
                  const PerchIcon(
                    PerchIconData.close,
                    color: AppColors.textSecondary,
                  ),
                  onClose,
                ),
            ],
          ),
        ),
        Expanded(
          child: SingleChildScrollView(
            padding: EdgeInsets.fromLTRB(
              AppSpacing.xl,
              centered ? AppSpacing.xxxl : AppSpacing.xxl,
              AppSpacing.xl,
              AppSpacing.lg,
            ),
            child: SizedBox(
              width: double.infinity,
              child: Column(
                crossAxisAlignment: centered
                    ? CrossAxisAlignment.center
                    : CrossAxisAlignment.stretch,
                spacing: AppSpacing.lg,
                children: children,
              ),
            ),
          ),
        ),
        if (actions.isNotEmpty)
          Padding(
            padding: const EdgeInsets.fromLTRB(
              AppSpacing.xl,
              AppSpacing.sm,
              AppSpacing.xl,
              AppSpacing.md,
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              spacing: AppSpacing.sm,
              children: actions,
            ),
          ),
      ],
    );
  }
}

/// 단계의 제목과 설명. 단계가 바뀌면 화면 읽기가 읽어 준다.
class ShelterStepTitle extends StatelessWidget {
  const ShelterStepTitle(
    this.title, {
    super.key,
    this.body,
    this.centered = false,
  });

  final String title;
  final String? body;
  final bool centered;

  @override
  Widget build(BuildContext context) {
    final align = centered ? TextAlign.center : TextAlign.start;
    return Column(
      crossAxisAlignment: centered
          ? CrossAxisAlignment.center
          : CrossAxisAlignment.start,
      spacing: AppSpacing.md,
      children: [
        Semantics(
          header: true,
          liveRegion: true,
          child: Text(
            title,
            textAlign: align,
            style: PerchText.titleL.copyWith(color: AppColors.textPrimary),
          ),
        ),
        if (body case final body?)
          Text(
            body,
            textAlign: align,
            style: PerchText.body.copyWith(color: AppColors.textSecondary),
          ),
      ],
    );
  }
}

/// 단계 안에서 생긴 문제. 무엇을 하면 되는지 적는다.
class ShelterStepError extends StatelessWidget {
  const ShelterStepError(this.message, {super.key});

  final String message;

  @override
  Widget build(BuildContext context) => Semantics(
    liveRegion: true,
    child: Text(
      message,
      style: PerchText.bodyS.copyWith(color: AppColors.statusDangerText),
    ),
  );
}

/// 작은 안내 글.
class ShelterStepNote extends StatelessWidget {
  const ShelterStepNote(this.text, {super.key, this.align});

  final String text;
  final TextAlign? align;

  @override
  Widget build(BuildContext context) => Text(
    text,
    textAlign: align,
    style: PerchText.caption.copyWith(color: AppColors.textSecondary),
  );
}

/// 쉼터의 연결과 배터리. 할 일이 있으면 그것을 적는다.
String shelterStatusText(AppLocalizations l10n, Shelter shelter) {
  if (!shelter.connected) return l10n.shelter_connectionLost;
  final battery = shelter.batteryPercent;
  if (battery == null) return l10n.shelter_connected;
  return shelter.lowBattery
      ? l10n.shelter_batteryLow(battery)
      : '${l10n.shelter_connected} · ${l10n.shelter_battery(battery)}';
}

/// [Shelter.needsAttention]일 때 [shelterStatusText] 앞에 붙이는 주의 색 점.
class ShelterAttentionDot extends StatelessWidget {
  const ShelterAttentionDot({super.key});

  @override
  Widget build(BuildContext context) => const DecoratedBox(
    decoration: BoxDecoration(
      shape: BoxShape.circle,
      color: AppColors.statusCaution,
    ),
    child: SizedBox.square(dimension: 6),
  );
}

/// 구분선으로 나눈 카드 줄.
class ShelterRows extends StatelessWidget {
  const ShelterRows({
    super.key,
    required this.children,
    this.sunken = false,
    this.verticalPadding = AppSpacing.sm,
  });

  final List<Widget> children;

  /// 흰 시트 위에서는 들어간 면으로 구분한다.
  final bool sunken;
  final double verticalPadding;

  @override
  Widget build(BuildContext context) => Container(
    padding: EdgeInsets.symmetric(
      horizontal: AppSpacing.lg,
      vertical: verticalPadding,
    ),
    decoration: BoxDecoration(
      color: sunken ? AppColors.surfaceSunken : AppColors.surfaceCard,
      borderRadius: AppRadius.radiusLg,
    ),
    child: Column(
      children: [
        for (final (i, child) in children.indexed) ...[
          if (i > 0) const Divider(height: 1, color: AppColors.surfaceDivider),
          child,
        ],
      ],
    ),
  );
}

/// 누르는 줄: 제목, 설명, 오른쪽 값. [checked]가 있으면 화살표 대신 체크 표시다.
class ShelterRow extends StatelessWidget {
  const ShelterRow({
    super.key,
    required this.title,
    this.subtitle,
    this.value,
    this.checked,
    this.muted = false,
    this.danger = false,
    required this.onTap,
  });

  final String title;
  final String? subtitle;
  final String? value;
  final bool? checked;
  final bool muted;
  final bool danger;
  final VoidCallback? onTap;

  static final _valueStyle = PerchText.bodyS.copyWith(
    color: AppColors.textSecondary,
  );

  @override
  Widget build(BuildContext context) => MergeSemantics(
    child: Semantics(
      button: checked == null,
      checked: checked,
      enabled: onTap != null,
      child: InkWell(
        onTap: onTap,
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: 56),
          child: Row(
            spacing: AppSpacing.sm,
            children: [
              Expanded(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      style: PerchText.body.copyWith(
                        color: danger
                            ? AppColors.statusDangerText
                            : muted
                            ? AppColors.textSecondary
                            : AppColors.textPrimary,
                      ),
                    ),
                    if (subtitle case final subtitle?)
                      ShelterStepNote(subtitle),
                    if (value case final value? when usesLargeText(context))
                      Text(value, style: _valueStyle),
                  ],
                ),
              ),
              if (value case final value? when !usesLargeText(context))
                Expanded(
                  child: Text(
                    value,
                    textAlign: TextAlign.end,
                    style: _valueStyle,
                  ),
                ),
              if (checked case final checked?)
                PerchCheckCircle(selected: checked)
              else if (!danger)
                const PerchIcon(
                  PerchIconData.chevronRight,
                  color: AppColors.textSecondary,
                ),
            ],
          ),
        ),
      ),
    ),
  );
}

/// 쉼터 관리 화면의 머리: 뒤로 가기와 제목.
class ShelterHeader extends StatelessWidget {
  const ShelterHeader({super.key, required this.title, required this.onBack});

  final String title;
  final VoidCallback onBack;

  @override
  Widget build(BuildContext context) => ConstrainedBox(
    constraints: const BoxConstraints(minHeight: 56),
    child: Padding(
      padding: const EdgeInsets.symmetric(horizontal: AppSpacing.lg),
      child: Row(
        children: [
          SizedBox.square(
            dimension: 44,
            child: IconButton(
              tooltip: AppLocalizations.of(context).a11y_goBack,
              onPressed: onBack,
              icon: const PerchIcon(PerchIconData.back),
            ),
          ),
          Expanded(
            child: PerchBarTitle(title, textAlign: TextAlign.center),
          ),
          const SizedBox(width: 44),
        ],
      ),
    ),
  );
}

/// 쉼터 그림 (Figma "Device · 쉼터").
enum ShelterImage {
  /// 허브와 와이어까지 전체
  full('full', 196, 309),
  open('open', 196, 193),
  withBird('with_bird', 196, 193);

  const ShelterImage(this._file, this._width, this._height);

  final String _file;
  final double _width;
  final double _height;

  Widget build({required double width}) => SvgPicture.asset(
    'assets/images/shelter/$_file.svg',
    width: width,
    height: width * _height / _width,
    excludeFromSemantics: true,
  );
}

/// 초록 불이 깜박이는 허브. 동작 줄이기를 켜면 켜진 채로 멈춘다.
class BlinkingHub extends StatelessWidget {
  const BlinkingHub({super.key});

  @override
  Widget build(BuildContext context) {
    Widget hub(String file) => SvgPicture.asset(
      'assets/images/shelter/$file.svg',
      width: 187,
      height: 79,
      excludeFromSemantics: true,
    );
    return Stack(
      children: [
        hub('hub'),
        LoopingAnimation(
          period: const Duration(milliseconds: 1200),
          stillValue: 1,
          builder: (value) => Opacity(
            // 반은 켜지고 반은 꺼진다.
            opacity: value < 0.5 && value > 0 ? 0 : 1,
            child: hub('hub_ready'),
          ),
        ),
      ],
    );
  }
}

/// 찾는 동안 차례로 진해지는 점 세 개.
class SearchingDots extends StatelessWidget {
  const SearchingDots({super.key});

  @override
  Widget build(BuildContext context) => LoopingAnimation(
    period: const Duration(milliseconds: 1200),
    stillValue: 0.5,
    builder: (value) => Row(
      mainAxisSize: MainAxisSize.min,
      spacing: AppSpacing.sm,
      children: [
        for (var i = 0; i < 3; i++)
          Container(
            width: 8,
            height: 8,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: (value * 3).floor() == i
                  ? AppColors.textPrimary
                  : AppColors.textTertiary,
            ),
          ),
      ],
    ),
  );
}

/// 0에서 1까지 되풀이하는 값으로 그린다. 동작 줄이기를 켜면 [stillValue]에 멈춘다.
class LoopingAnimation extends StatefulWidget {
  const LoopingAnimation({
    super.key,
    required this.period,
    required this.stillValue,
    required this.builder,
  });

  final Duration period;
  final double stillValue;
  final Widget Function(double value) builder;

  @override
  State<LoopingAnimation> createState() => _LoopingAnimationState();
}

class _LoopingAnimationState extends State<LoopingAnimation>
    with SingleTickerProviderStateMixin {
  late final _controller = AnimationController(
    vsync: this,
    duration: widget.period,
  );

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (MediaQuery.disableAnimationsOf(context)) {
      _controller
        ..stop()
        ..value = widget.stillValue;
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
  Widget build(BuildContext context) => AnimatedBuilder(
    animation: _controller,
    builder: (_, _) => widget.builder(_controller.value),
  );
}
