import 'package:flutter/material.dart';

import '../../theme/colors.dart';
import '../../theme/radius.dart';
import '../../theme/spacing.dart';
import '../../theme/typography.dart';
import '../../widgets/perch/perch.dart';

/// 디자인 토큰과 공통 부품 견본 화면. 개발용이라 문구를 번역하지 않는다.
///
/// 라우트는 디버그 빌드에만 등록된다:
/// `flutter run --route=/debug/components`
class ComponentGalleryScreen extends StatefulWidget {
  const ComponentGalleryScreen({super.key});

  @override
  State<ComponentGalleryScreen> createState() => _ComponentGalleryScreenState();
}

class _ComponentGalleryScreenState extends State<ComponentGalleryScreen> {
  String _chip = '오후 8시';
  String _bird = '콩이';
  int _tab = 0;
  int _period = 0;
  int _view = 0;
  bool _toggle = true;
  bool _checked = true;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.surfacePage,
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.all(AppSpacing.lg),
          children: [
            const Text('컴포넌트 견본', style: PerchText.titleL),
            ..._section('버튼', _buttons()),
            ..._section('칩', _chips()),
            ..._section('세그먼트', _segments()),
            ..._section('카드', _cards()),
            ..._section('시트 · 확인 창 · 토스트', _overlays()),
            ..._section('토글 · 체크', _toggles()),
            ..._section('입력란', _fields()),
            ..._section('색', [const _Colors()]),
            ..._section('글자', [const _TextStyles()]),
            ..._section('간격 · 모서리', [const _SpacingAndRadius()]),
          ],
        ),
      ),
    );
  }

  List<Widget> _section(String title, List<Widget> children) => [
        const SizedBox(height: AppSpacing.xxxl),
        Text(title, style: PerchText.titleS),
        for (final child in children) ...[
          const SizedBox(height: AppSpacing.md),
          child,
        ],
      ];

  List<Widget> _buttons() => [
        PerchButton(label: '체중 기록하기', onPressed: () {}),
        PerchButton.secondary(label: '앵박사에게 글로 물어보기', onPressed: () {}),
        PerchButton.secondary(
          label: '탈퇴하기',
          destructive: true,
          onPressed: () {},
        ),
        PerchButton.text(label: '나중에 할게요', onPressed: () {}),
        const PerchButton(label: '동의하고 계속하기', onPressed: null),
        Row(
          children: [
            PerchButton.secondary(
              label: '응원',
              size: PerchButtonSize.small,
              icon: const PerchIcon(PerchIconData.plus),
              onPressed: () {},
            ),
            const SizedBox(width: AppSpacing.sm),
            Expanded(
              child: PerchButton(
                label: '안부 물어보기',
                size: PerchButtonSize.small,
                onPressed: () {},
              ),
            ),
          ],
        ),
      ];

  List<Widget> _chips() => [
        Wrap(
          spacing: AppSpacing.sm,
          children: [
            for (final label in ['오전 9시', '오후 8시', '직접 고르기'])
              PerchChip(
                label: label,
                selected: _chip == label,
                onTap: () => setState(() => _chip = label),
              ),
          ],
        ),
        PerchCard(
          child: Wrap(
            spacing: AppSpacing.sm,
            children: [
              for (final label in ['오전 9시', '오후 8시', '직접 고르기'])
                PerchChip(
                  label: label,
                  selected: _chip == label,
                  onSheet: true,
                  onTap: () => setState(() => _chip = label),
                ),
            ],
          ),
        ),
        Wrap(
          spacing: 6,
          children: [
            for (final name in ['콩이', '보리'])
              BirdChip(
                name: name,
                selected: _bird == name,
                recordedToday: name == '콩이',
                onTap: () => setState(() => _bird = name),
              ),
            AddBirdChip(onTap: () {}),
          ],
        ),
      ];

  List<Widget> _segments() => [
        Center(
          child: PerchSegment(
            items: const [
              PerchSegmentItem(value: 0, label: '기록'),
              PerchSegmentItem(value: 1, label: '캘린더'),
            ],
            selected: _tab,
            onChanged: (value) => setState(() => _tab = value),
          ),
        ),
        Center(
          child: PerchSegment(
            style: PerchSegmentStyle.period,
            items: const [
              PerchSegmentItem(value: 0, label: '주'),
              PerchSegmentItem(value: 1, label: '월'),
              PerchSegmentItem(value: 2, label: '전체'),
            ],
            selected: _period,
            onChanged: (value) => setState(() => _period = value),
          ),
        ),
        Center(
          child: PerchSegment(
            style: PerchSegmentStyle.view,
            items: const [
              PerchSegmentItem(value: 0, label: '지도'),
              PerchSegmentItem(value: 1, label: '목록'),
            ],
            selected: _view,
            onChanged: (value) => setState(() => _view = value),
          ),
        ),
      ];

  List<Widget> _cards() => const [
        PerchCard(child: Text('흰 카드', style: PerchText.bodyS)),
        PerchCard(
          outlined: true,
          child: Text('테두리 카드', style: PerchText.label),
        ),
      ];

  List<Widget> _overlays() => [
        PerchButton.secondary(
          label: '바텀 시트 열기',
          onPressed: () => showPerchBottomSheet<void>(
            context,
            builder: (context) => PerchBottomSheet(
              title: '오늘 메모',
              actions: [
                PerchButton(
                  label: '저장',
                  onPressed: () => Navigator.of(context).pop(),
                ),
                PerchButton.text(
                  label: '건너뛰기',
                  onPressed: () => Navigator.of(context).pop(),
                ),
              ],
              child: const PerchTextField(
                hint: '씨앗에 관심을 보여요',
                onSheet: true,
                maxLines: 3,
              ),
            ),
          ),
        ),
        PerchButton.secondary(
          label: '확인 창 열기',
          onPressed: () async {
            final confirmed = await showPerchConfirmDialog(
              context,
              title: '12월 8일 체중 기록을 지울까요?',
              message: '지운 기록은 되돌릴 수 없어요.',
              confirmLabel: '지우기',
            );
            if (!mounted) return;
            PerchToast.show(context, confirmed ? '지웠어요' : '취소했어요');
          },
        ),
        PerchButton.secondary(
          label: '토스트 띄우기',
          onPressed: () => PerchToast.show(context, '기록을 저장했어요'),
        ),
      ];

  List<Widget> _toggles() => [
        PerchCard(
          child: Row(
            children: [
              const Expanded(child: Text('기록 알림', style: PerchText.bodyS)),
              PerchToggle(
                value: _toggle,
                semanticLabel: '기록 알림',
                onChanged: (value) => setState(() => _toggle = value),
              ),
            ],
          ),
        ),
        Semantics(
          checked: _checked,
          child: PerchCard(
            onTap: () => setState(() => _checked = !_checked),
            child: Row(
              children: [
                PerchCheckCircle(selected: _checked),
                const SizedBox(width: AppSpacing.md),
                const Expanded(child: Text('전체 동의', style: PerchText.label)),
              ],
            ),
          ),
        ),
      ];

  List<Widget> _fields() => [
        const PerchTextField(label: '이름', hint: '새 이름'),
        PerchTextField(label: '가족이 된 날 (선택)', hint: '선택 안 함', onTap: () {}),
        const PerchTextField(
          label: '이메일',
          errorText: '이메일 주소를 다시 확인해 주세요',
        ),
        const PerchCard(
          child: PerchTextField(hint: '메모', onSheet: true, maxLines: 3),
        ),
      ];
}

class _Colors extends StatelessWidget {
  const _Colors();

  static const _tokens = <String, Color>{
    'surfaceCard': AppColors.surfaceCard,
    'surfacePage': AppColors.surfacePage,
    'surfaceSunken': AppColors.surfaceSunken,
    'surfaceDivider': AppColors.surfaceDivider,
    'lineDefault': AppColors.lineDefault,
    'textPrimary': AppColors.textPrimary,
    'textSecondary': AppColors.textSecondary,
    'textTertiary': AppColors.textTertiary,
    'textDisabled': AppColors.textDisabled,
    'brandPrimary': AppColors.brandPrimary,
    'onBrandPrimary': AppColors.onBrandPrimary,
    'brandTextOnLight': AppColors.brandTextOnLight,
    'statusCaution': AppColors.statusCaution,
    'statusDanger': AppColors.statusDanger,
    'statusDangerText': AppColors.statusDangerText,
  };

  @override
  Widget build(BuildContext context) {
    return PerchCard(
      child: Column(
        children: [
          for (final MapEntry(key: name, value: color) in _tokens.entries)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: AppSpacing.xs),
              child: Row(
                children: [
                  Container(
                    width: 48,
                    height: 24,
                    decoration: BoxDecoration(
                      color: color,
                      borderRadius: AppRadius.radiusSm,
                      border: Border.all(color: AppColors.lineDefault),
                    ),
                  ),
                  const SizedBox(width: AppSpacing.md),
                  Expanded(child: Text(name, style: PerchText.bodyS)),
                ],
              ),
            ),
        ],
      ),
    );
  }
}

class _TextStyles extends StatelessWidget {
  const _TextStyles();

  static const _tokens = <String, TextStyle>{
    'displayNum 38.6g': PerchText.displayNum,
    'titleL 제목': PerchText.titleL,
    'titleM 제목': PerchText.titleM,
    'titleS 제목': PerchText.titleS,
    'body 본문': PerchText.body,
    'bodyS 본문': PerchText.bodyS,
    'caption 설명': PerchText.caption,
    'label 이름표': PerchText.label,
    'button 버튼': PerchText.button,
    'chartValue 38.6': PerchText.chartValue,
    'pickerNumLg 4': PerchText.pickerNumLg,
    'pickerNumMd 3': PerchText.pickerNumMd,
    'pickerNumSm 2': PerchText.pickerNumSm,
    'pickerUnit g': PerchText.pickerUnit,
  };

  @override
  Widget build(BuildContext context) {
    return PerchCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          for (final MapEntry(key: name, value: style) in _tokens.entries)
            Text(name, style: style),
        ],
      ),
    );
  }
}

class _SpacingAndRadius extends StatelessWidget {
  const _SpacingAndRadius();

  static const _spacing = <String, double>{
    'xs 4': AppSpacing.xs,
    'sm 8': AppSpacing.sm,
    'md 12': AppSpacing.md,
    'lg 16': AppSpacing.lg,
    'xl 20': AppSpacing.xl,
    'xxl 24': AppSpacing.xxl,
    'xxxl 32': AppSpacing.xxxl,
    'huge 40': AppSpacing.huge,
    'massive 48': AppSpacing.massive,
  };

  static const _radius = <String, BorderRadius>{
    'sm 8': AppRadius.radiusSm,
    'md 12': AppRadius.radiusMd,
    'lg 16': AppRadius.radiusLg,
    'xl 20': AppRadius.radiusXl,
    'xxl 24': AppRadius.radiusXxl,
    'full': AppRadius.radiusFull,
  };

  @override
  Widget build(BuildContext context) {
    return PerchCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          for (final MapEntry(key: name, value: width) in _spacing.entries)
            Row(
              children: [
                Expanded(child: Text(name, style: PerchText.bodyS)),
                Container(
                  width: width,
                  height: 12,
                  color: AppColors.textSecondary,
                ),
              ],
            ),
          const SizedBox(height: AppSpacing.lg),
          Wrap(
            spacing: AppSpacing.md,
            runSpacing: AppSpacing.md,
            children: [
              for (final MapEntry(key: name, value: radius) in _radius.entries)
                Column(
                  children: [
                    Container(
                      width: 48,
                      height: 48,
                      decoration: BoxDecoration(
                        color: AppColors.surfaceSunken,
                        borderRadius: radius,
                        border: Border.all(color: AppColors.lineDefault),
                      ),
                    ),
                    Text(name, style: PerchText.caption),
                  ],
                ),
            ],
          ),
        ],
      ),
    );
  }
}
