import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:go_router/go_router.dart';

import '../../../l10n/app_localizations.dart';
import '../../models/app_feature.dart';
import '../../models/first_use.dart';
import '../../models/pet.dart';
import '../../router/app_tab.dart';
import '../../router/route_names.dart';
import '../../router/route_paths.dart';
import '../../router/routes/bird_routes.dart';
import '../../router/routes/first_use_routes.dart';
import '../../router/start_location.dart';
import '../../theme/colors.dart';
import '../../theme/durations.dart';
import '../../theme/typography.dart';
import '../../utils/credential_rules.dart';
import '../../utils/error_handler.dart';
import '../../view_models/auth/auth_view_model.dart';
import '../../view_models/auth/start_destination.dart';
import '../../view_models/feature_switch/feature_switch_view_model.dart';
import '../../view_models/first_use/first_use_view_model.dart';
import '../../widgets/perch/perch.dart';
import '../login/auth_page.dart';
import '../pet/registration/bird_registration_screen.dart';
import 'terms_consent.dart';

/// 첫 사용 흐름 중 새를 등록하기 전까지: 약관(O4) → 이름(O5) → 첫 새(O6~O10).
///
/// 어느 단계인지는 [firstUseViewModelProvider]가 정한다. 첫 체중과 알림은 기록 탭에서
/// 이어진다. 약관과 이름에서 뒤로 가면 로그아웃하고 로그인 화면으로 간다.
///
/// 약관이 바뀌었을 때 다시 동의받는 화면이기도 하다. 동의하면 하던 곳으로 간다.
class FirstUseScreen extends ConsumerStatefulWidget {
  const FirstUseScreen({super.key});

  @override
  ConsumerState<FirstUseScreen> createState() => _FirstUseScreenState();
}

class _FirstUseScreenState extends ConsumerState<FirstUseScreen> {
  /// 화면을 떠나면서 단계가 바뀌어도 사라지는 동안 다른 단계를 보이지 않는다.
  FirstUseStep? _shown;

  bool _leaving = false;

  FirstUseViewModel get _viewModel =>
      ref.read(firstUseViewModelProvider.notifier);

  Future<void> _logout() async {
    if (_leaving) return;
    _leaving = true;
    try {
      await ref.read(authViewModelProvider.notifier).logout();
      if (mounted) context.go(RoutePaths.login);
    } finally {
      _leaving = false;
    }
  }

  /// 다시 동의했다. 새를 등록하기 전이면 이 화면에서 이어 가고, 아니면 하던 곳으로 간다.
  void _goOn() {
    final step = ref.read(firstUseViewModelProvider);
    if (step?.isBeforeBird ?? false) return;
    context.go(
      startLocation(startDestination(isLoggedIn: true, firstUseStep: step)),
    );
  }

  void _recordFirstWeight(Pet bird) {
    if (ref.read(featureEnabledProvider(AppFeature.shelter))) {
      context.push(firstUseShelterPath, extra: bird);
    } else {
      _viewModel.birdRegistered();
      openFirstWeight(context, bird);
    }
  }

  @override
  Widget build(BuildContext context) {
    final step = ref.watch(firstUseViewModelProvider);
    if (step != null && step.isBeforeBird) _shown = step;
    // 쉼터 질문에서 바로 쓸 수 있도록 미리 받아 둔다.
    ref.watch(featureEnabledProvider(AppFeature.shelter));

    final body = switch (_shown) {
      // 이미 쓰던 사용자라 뒤로 가도 로그아웃하지 않는다. 앱을 나갔다 켜면 다시 묻는다.
      FirstUseStep.reagree => _TermsStep(changed: true, onDone: _goOn),
      FirstUseStep.terms => _BackHandler(
          onBack: _logout,
          child: const _TermsStep(),
        ),
      FirstUseStep.nickname => _BackHandler(
          onBack: _logout,
          child: _NicknameStep(onBack: _logout),
        ),
      FirstUseStep.bird => BirdRegistrationScreen(
          isFirstBird: true,
          onClose: () => context.go(AppTab.start.path),
          onRecordFirstWeight: _recordFirstWeight,
          onLater: (_) {
            _viewModel.birdRegistered();
            context.goNamed(RouteNames.records);
          },
        ),
      _ => const Scaffold(backgroundColor: AppColors.surfacePage),
    };
    return AnimatedSwitcher(
      duration: AppDurations.of(context, AppDurations.quick),
      child: KeyedSubtree(key: ValueKey(_shown), child: body),
    );
  }
}

class _BackHandler extends StatelessWidget {
  const _BackHandler({required this.onBack, required this.child});

  final VoidCallback onBack;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) onBack();
      },
      child: child,
    );
  }
}

/// 소셜 로그인으로 처음 들어온 사람의 약관 동의. 이메일은 가입 화면이 먼저 받는다.
/// [changed]면 바뀐 약관에 다시 동의받는다.
class _TermsStep extends ConsumerStatefulWidget {
  const _TermsStep({this.changed = false, this.onDone});

  final bool changed;
  final VoidCallback? onDone;

  @override
  ConsumerState<_TermsStep> createState() => _TermsStepState();
}

class _TermsStepState extends ConsumerState<_TermsStep> {
  bool _saving = false;

  Future<void> _agree(TermsConsent consent) async {
    setState(() => _saving = true);
    try {
      final viewModel = ref.read(firstUseViewModelProvider.notifier);
      await (widget.changed
          ? viewModel.reagree(consent)
          : viewModel.agreeToTerms(consent));
      if (mounted) widget.onDone?.call();
    } catch (e) {
      if (mounted) _showError(context, e);
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.surfacePage,
      body: Stack(
        children: [
          const Positioned.fill(child: ColoredBox(color: AppColors.scrim)),
          SafeArea(
            bottom: false,
            child: Column(
              children: [
                Expanded(
                  child: Center(
                    child: FittedBox(
                      fit: BoxFit.scaleDown,
                      child: SvgPicture.asset(
                        'assets/images/logo_perch.svg',
                        width: 104,
                        height: 104,
                        excludeFromSemantics: true,
                      ),
                    ),
                  ),
                ),
                ConstrainedBox(
                  constraints: BoxConstraints(
                    maxHeight: MediaQuery.sizeOf(context).height * 0.9,
                  ),
                  child: TermsConsentSheet(
                    changed: widget.changed,
                    onAgreed: _saving ? null : _agree,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// 친구에게 보일 이름 (Figma O5). 소셜 로그인이 이름을 알려 줬으면 미리 넣어 둔다.
class _NicknameStep extends ConsumerStatefulWidget {
  const _NicknameStep({required this.onBack});

  final VoidCallback onBack;

  @override
  ConsumerState<_NicknameStep> createState() => _NicknameStepState();
}

class _NicknameStepState extends ConsumerState<_NicknameStep> {
  final _name = TextEditingController();
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    _suggest();
  }

  @override
  void dispose() {
    _name.dispose();
    super.dispose();
  }

  Future<void> _suggest() async {
    try {
      final name =
          await ref.read(firstUseViewModelProvider.notifier).suggestedNickname();
      if (name == null || !mounted || _name.text.isNotEmpty) return;
      setState(() => _name.text = name);
    } catch (_) {
      // 미리 넣지 못해도 직접 적으면 된다.
    }
  }

  Future<void> _save() async {
    if (_saving || _name.text.trim().isEmpty) return;
    FocusScope.of(context).unfocus();
    setState(() => _saving = true);
    try {
      await ref
          .read(firstUseViewModelProvider.notifier)
          .saveNickname(_name.text);
    } catch (e) {
      if (mounted) _showError(context, e);
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return AuthPage(
      title: l10n.nickname_title,
      onBack: widget.onBack,
      actions: [
        PerchButton(
          label: l10n.birdRegister_next,
          onPressed: _saving || _name.text.trim().isEmpty ? null : _save,
        ),
      ],
      children: [
        PerchTextField(
          controller: _name,
          hint: l10n.input_name_hint,
          maxLength: maxNameLength,
          textInputAction: TextInputAction.done,
          autofillHints: const [AutofillHints.nickname],
          onChanged: (_) => setState(() {}),
          onSubmitted: (_) => _save(),
        ),
        Text(
          l10n.nickname_note,
          style: PerchText.caption.copyWith(color: AppColors.textSecondary),
        ),
      ],
    );
  }
}

void _showError(BuildContext context, Object error) => showAuthError(
      context,
      ErrorHandler.getUserMessage(error, AppLocalizations.of(context)),
    );
