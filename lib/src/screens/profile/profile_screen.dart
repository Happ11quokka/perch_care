import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:go_router/go_router.dart';
import 'package:google_sign_in/google_sign_in.dart';
import 'package:sign_in_with_apple/sign_in_with_apple.dart';

import '../../theme/colors.dart';
import '../../router/route_names.dart';
import '../../router/routes/bird_routes.dart';
import '../../services/auth/auth_service.dart' show LinkedSocialAccount;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../models/pet.dart';
import '../../providers/pet_providers.dart';
import '../../providers/repository_providers.dart';
import '../../view_models/auth/auth_view_model.dart';
import '../../router/route_paths.dart';
import '../shelter/my_shelters_section.dart';
import '../../router/routes/settings_routes.dart';
import '../../data/terms_content.dart';
import '../../widgets/dashed_border.dart';
import '../../widgets/local_image_avatar.dart';
import '../../services/storage/local_image_storage_service.dart';
import '../../services/analytics/analytics_service.dart';
import '../../services/api/token_service.dart';
import '../../widgets/app_loading.dart';
import '../../widgets/app_snack_bar.dart';
import '../../providers/locale_provider.dart';
import '../../../l10n/app_localizations.dart';
import '../../widgets/coach_mark_overlay.dart';
import '../../services/coach_mark/coach_mark_service.dart';
import '../../utils/platform_support.dart';
import '../../theme/durations.dart';

/// 프로필 화면 - 반려동물 프로필 목록
class ProfileScreen extends ConsumerStatefulWidget {
  const ProfileScreen({super.key});

  @override
  ConsumerState<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends ConsumerState<ProfileScreen> {
  static const Color _unselectedCardColor = AppColors.beige;
  String _userName = '';
  List<LinkedSocialAccount> _socialAccounts = [];
  bool _isLoadingSocial = true;
  bool _isLinkingSocial = false;

  // Coach mark keys
  final GlobalKey _addPetButtonKey = GlobalKey();
  final GlobalKey _firstPetCardKey = GlobalKey();
  final _scrollController = ScrollController();

  bool _wasVisible = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    // 탭은 닫히지 않고 남으므로, 다시 보일 때마다 사용자 정보를 새로 읽는다.
    final isVisible = TickerMode.valuesOf(context).enabled;
    if (isVisible && !_wasVisible) _loadData();
    _wasVisible = isVisible;
  }

  @override
  void dispose() {
    _scrollController.dispose();
    super.dispose();
  }

  Future<void> _loadData() async {
    try {
      await Future.wait([
        _loadUserProfile(),
        _loadSocialAccounts(),
      ]);
    } finally {
      _maybeShowCoachMarks();
    }
  }

  Future<void> _maybeShowCoachMarks() async {
    final service = CoachMarkService.instance;
    final hasSeen = await service.hasSeen(CoachMarkService.screenProfile);
    if (hasSeen || !mounted) return;

    await Future.delayed(AppDurations.coachMarkDelay);
    if (!mounted) return;

    final hasPets =
        (ref.read(petListViewModelProvider).valueOrNull ?? const <Pet>[])
            .isNotEmpty;

    final l10n = AppLocalizations.of(context);
    final steps = <CoachMarkStep>[
      CoachMarkStep(
        targetKey: _addPetButtonKey,
        title: l10n.coach_profileAddPet_title,
        body: l10n.coach_profileAddPet_body,
      ),
      if (hasPets)
        CoachMarkStep(
          targetKey: _firstPetCardKey,
          title: l10n.coach_profilePetCard_title,
          body: l10n.coach_profilePetCard_body,
        ),
    ];

    if (mounted) {
      CoachMarkOverlay.show(
        context,
        scrollController: _scrollController,
        steps: steps,
        nextLabel: l10n.coach_next,
        gotItLabel: l10n.coach_gotIt,
        skipLabel: l10n.coach_skip,
        onComplete: () => service.markSeen(CoachMarkService.screenProfile),
      );
    }
  }

  Future<void> _loadSocialAccounts() async {
    try {
      final accounts = await ref.read(authRepositoryProvider).getSocialAccounts();
      if (!mounted) return;
      setState(() {
        _socialAccounts = accounts;
        _isLoadingSocial = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() => _isLoadingSocial = false);
    }
  }

  bool _isProviderLinked(String provider) {
    return _socialAccounts.any((a) => a.provider == provider);
  }

  Future<void> _handleLinkGoogle() async {
    if (_isLinkingSocial) return;
    setState(() => _isLinkingSocial = true);
    try {
      final signIn = GoogleSignIn.instance;
      final account = await signIn.authenticate();
      final idToken = account.authentication.idToken;
      if (idToken == null) throw Exception('idToken is null');
      await ref.read(authRepositoryProvider).linkSocialAccount(
        provider: 'google',
        idToken: idToken,
      );
      await _loadSocialAccounts();
      if (!mounted) return;
      final l10n = AppLocalizations.of(context);
      AppSnackBar.success(context, message: l10n.snackbar_googleLinked);
    } catch (_) {
      if (!mounted) return;
      final l10n = AppLocalizations.of(context);
      AppSnackBar.error(context, message: l10n.error_linkGoogle);
    } finally {
      if (mounted) setState(() => _isLinkingSocial = false);
    }
  }

  Future<void> _handleLinkApple() async {
    if (_isLinkingSocial) return;
    setState(() => _isLinkingSocial = true);
    try {
      final credential = await SignInWithApple.getAppleIDCredential(
        scopes: [
          AppleIDAuthorizationScopes.email,
          AppleIDAuthorizationScopes.fullName,
        ],
      );
      final idToken = credential.identityToken;
      if (idToken == null) throw Exception('identityToken is null');
      await ref.read(authRepositoryProvider).linkSocialAccount(
        provider: 'apple',
        idToken: idToken,
        providerId: credential.userIdentifier,
        providerEmail: credential.email,
      );
      await _loadSocialAccounts();
      if (!mounted) return;
      final l10n = AppLocalizations.of(context);
      AppSnackBar.success(context, message: l10n.snackbar_appleLinked);
    } catch (e) {
      if (!mounted) return;
      debugPrint('Apple Link Error: $e');
      final l10n = AppLocalizations.of(context);
      AppSnackBar.error(context, message: l10n.error_linkApple);
    } finally {
      if (mounted) setState(() => _isLinkingSocial = false);
    }
  }

  Future<void> _handleUnlinkSocial(String provider) async {
    final l10n = AppLocalizations.of(context);
    final providerName = switch (provider) {
      'google' => l10n.social_google,
      'apple' => l10n.social_apple,
      _ => provider,
    };

    final confirm = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: Text(
          l10n.dialog_unlinkTitle,
          style: const TextStyle(
            fontSize: 18,
            fontWeight: FontWeight.w600,
            color: AppColors.nearBlack,
          ),
        ),
        content: Text(
          l10n.dialog_unlinkContent(providerName),
          style: const TextStyle(
            fontSize: 14,
            fontWeight: FontWeight.w400,
            color: AppColors.mediumGray,
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: Text(
              l10n.common_cancel,
              style: const TextStyle(color: AppColors.textSecondary),
            ),
          ),
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, true),
            child: Text(
              l10n.profile_unlink,
              style: const TextStyle(
                color: AppColors.brandTextOnLight,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        ],
      ),
    );

    if (confirm != true) return;

    try {
      await ref.read(authRepositoryProvider).unlinkSocialAccount(provider);
      await _loadSocialAccounts();
      if (!mounted) return;
      AppSnackBar.success(context, message: l10n.snackbar_unlinked(providerName));
    } catch (_) {
      if (!mounted) return;
      AppSnackBar.error(context, message: l10n.error_unlinkFailed(providerName));
    }
  }

  Future<void> _loadUserProfile() async {
    try {
      final profile = await ref.read(authRepositoryProvider).getProfile();
      if (profile == null || !mounted) return;
      setState(() {
        _userName = profile['nickname'] as String? ?? '';
      });
    } catch (_) {
      // 프로필 로드 실패 시 기본값 사용
    }
  }

  String _formatAge(DateTime? birthDate, AppLocalizations l10n) {
    if (birthDate == null) return l10n.profile_noAge;
    final now = DateTime.now();
    int years = now.year - birthDate.year;
    int months = now.month - birthDate.month;
    int days = now.day - birthDate.day;

    if (days < 0) {
      final prevMonth = DateTime(now.year, now.month, 0);
      days += prevMonth.day;
      months -= 1;
    }
    if (months < 0) {
      years -= 1;
      months += 12;
    }

    return l10n.profile_ageFormat(years, months, days);
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final petsAsync = ref.watch(petListViewModelProvider);
    final selectedPetId = ref.watch(activePetViewModelProvider).valueOrNull?.id;

    return Scaffold(
      backgroundColor: AppColors.white,
      body: SafeArea(
        child: Column(
          children: [
            // 상단 앱바
            _buildAppBar(l10n),

            // 스크롤 가능한 컨텐츠
            Expanded(
              child: SingleChildScrollView(
                controller: _scrollController,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // 사용자 프로필 섹션
                    _buildUserProfileSection(l10n),

                    // 구분선
                    Container(
                      height: 1,
                      margin: const EdgeInsets.symmetric(vertical: 20),
                      color: AppColors.gray150,
                    ),

                    // "나의 반려가족" 타이틀
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 32),
                      child: Text(
                        l10n.profile_myPets,
                        style: TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.w500,
                          color: AppColors.nearBlack,
                          height: 22 / 16,
                          letterSpacing: 0.08,
                        ),
                      ),
                    ),

                    const SizedBox(height: 7),

                    // 반려동물 프로필 카드들
                    ...petsAsync.when(
                      loading: () => const [
                        Padding(
                          padding: EdgeInsets.symmetric(horizontal: 32),
                          child: LinearProgressIndicator(minHeight: 2),
                        ),
                      ],
                      // Repository 폴백(서버→인메모리→로컬캐시)으로 실제 도달 거의 없음
                      error: (_, __) => const <Widget>[],
                      data: (pets) => [
                        ...pets.asMap().entries.map(
                          (entry) => _buildPetProfileCard(
                            pet: entry.value,
                            isFirst: entry.key == 0,
                            selectedPetId: selectedPetId,
                          ),
                        ),
                      ],
                    ),

                    const SizedBox(height: 12),

                    // 새로운 아이 등록하기 버튼
                    _buildAddPetButton(l10n),

                    // 내 기기. 쉼터 스위치가 꺼지면 아무것도 없다.
                    const MySheltersSection(),

                    // 구분선
                    Container(
                      height: 1,
                      margin: const EdgeInsets.symmetric(vertical: 20),
                      color: AppColors.gray150,
                    ),

                    // 소셜 계정 연동 섹션
                    _buildSocialAccountsSection(l10n),

                    // 구분선
                    Container(
                      height: 1,
                      margin: const EdgeInsets.symmetric(vertical: 20),
                      color: AppColors.gray150,
                    ),

                    // 언어 설정 섹션
                    _buildLanguageSection(l10n),

                    // 구분선
                    Container(
                      height: 1,
                      margin: const EdgeInsets.symmetric(vertical: 20),
                      color: AppColors.gray150,
                    ),

                    // 알림 섹션
                    _buildNotificationSection(l10n),

                    // 구분선
                    Container(
                      height: 1,
                      margin: const EdgeInsets.symmetric(vertical: 20),
                      color: AppColors.gray150,
                    ),

                    // 약관 및 정책 섹션
                    _buildTermsPolicySection(l10n),

                    // 구분선
                    Container(
                      height: 1,
                      margin: const EdgeInsets.symmetric(vertical: 20),
                      color: AppColors.gray150,
                    ),

                    // 앱 지원 섹션
                    _buildAppSupportSection(l10n),

                    // 구분선
                    Container(
                      height: 1,
                      margin: const EdgeInsets.symmetric(vertical: 20),
                      color: AppColors.gray150,
                    ),

                    // 계정 관리 섹션
                    _buildAccountManagementSection(l10n),

                    const SizedBox(height: 100),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  /// 언어 설정 섹션
  Widget _buildLanguageSection(AppLocalizations l10n) {
    final currentLocale = ref.watch(localeNotifierProvider)?.languageCode;
    final displayName = currentLocale != null
        ? LocaleProvider.getDisplayName(currentLocale)
        : l10n.profile_deviceDefault;

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 32),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            l10n.profile_languageSettings,
            style: const TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.w500,
              color: AppColors.nearBlack,
              height: 22 / 16,
              letterSpacing: 0.08,
            ),
          ),
          const SizedBox(height: 12),
          Semantics(
            button: true,
            label: AppLocalizations.of(context).a11y_selectLanguage,
            child: GestureDetector(
            onTap: () => _showLanguageDialog(l10n),
            child: Container(
              width: double.infinity,
              height: 48,
              padding: const EdgeInsets.symmetric(horizontal: 16),
              decoration: BoxDecoration(
                border: Border.all(color: AppColors.beige),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Row(
                children: [
                  const Icon(
                    Icons.language,
                    size: 20,
                    color: AppColors.mediumGray,
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Text(
                      displayName,
                      style: const TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w500,
                        color: AppColors.nearBlack,
                      ),
                    ),
                  ),
                  const Icon(
                    Icons.chevron_right,
                    size: 20,
                    color: AppColors.warmGray,
                  ),
                ],
              ),
            ),
          ),
          ),
        ],
      ),
    );
  }

  /// 언어 선택 다이얼로그
  Future<void> _showLanguageDialog(AppLocalizations l10n) async {
    final currentLocale = ref.read(localeNotifierProvider)?.languageCode;

    await showDialog(
      context: context,
      builder: (dialogContext) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: Text(
          l10n.profile_languageSelect,
          style: const TextStyle(
            fontSize: 18,
            fontWeight: FontWeight.w600,
            color: AppColors.nearBlack,
          ),
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            // 기기 설정 옵션
            _buildLanguageOption(
              dialogContext: dialogContext,
              label: l10n.profile_deviceDefault,
              subtitle: l10n.profile_deviceDefaultSubtitle,
              isSelected: currentLocale == null,
              onTap: () async {
                await ref.read(localeNotifierProvider.notifier).setLocale(null);
                if (dialogContext.mounted) Navigator.pop(dialogContext);
                setState(() {});
              },
            ),
            const Divider(height: 1),
            // 한국어
            _buildLanguageOption(
              dialogContext: dialogContext,
              label: '한국어',
              isSelected: currentLocale == 'ko',
              onTap: () async {
                await ref.read(localeNotifierProvider.notifier).setLocale(const Locale('ko'));
                if (dialogContext.mounted) Navigator.pop(dialogContext);
                setState(() {});
              },
            ),
            const Divider(height: 1),
            // English
            _buildLanguageOption(
              dialogContext: dialogContext,
              label: 'English',
              isSelected: currentLocale == 'en',
              onTap: () async {
                await ref.read(localeNotifierProvider.notifier).setLocale(const Locale('en'));
                if (dialogContext.mounted) Navigator.pop(dialogContext);
                setState(() {});
              },
            ),
            const Divider(height: 1),
            // 中文
            _buildLanguageOption(
              dialogContext: dialogContext,
              label: '中文',
              isSelected: currentLocale == 'zh',
              onTap: () async {
                await ref.read(localeNotifierProvider.notifier).setLocale(const Locale('zh'));
                if (dialogContext.mounted) Navigator.pop(dialogContext);
                setState(() {});
              },
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildLanguageOption({
    required BuildContext dialogContext,
    required String label,
    String? subtitle,
    required bool isSelected,
    required VoidCallback onTap,
  }) {
    return InkWell(
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 12),
        child: Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    label,
                    style: TextStyle(
                      fontSize: 14,
                      fontWeight: isSelected ? FontWeight.w600 : FontWeight.w400,
                      color: isSelected ? AppColors.brandPrimary : AppColors.nearBlack,
                    ),
                  ),
                  if (subtitle != null)
                    Text(
                      subtitle,
                      style: const TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w400,
                        color: AppColors.textSecondary,
                      ),
                    ),
                ],
              ),
            ),
            if (isSelected)
              Icon(
                Icons.check,
                size: 20,
                color: AppColors.brandPrimary,
              ),
          ],
        ),
      ),
    );
  }

  /// 약관 및 정책 섹션
  Widget _buildTermsPolicySection(AppLocalizations l10n) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 32),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            l10n.terms_sectionTitle,
            style: const TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.w500,
              color: AppColors.nearBlack,
              height: 22 / 16,
              letterSpacing: 0.08,
            ),
          ),
          const SizedBox(height: 12),
          _buildTermsRow(
            label: l10n.faq_title,
            onTap: () => context.pushNamed(RouteNames.faq),
          ),
          const SizedBox(height: 8),
          _buildTermsRow(
            label: l10n.terms_termsOfService,
            onTap: () => context.pushNamed(
              RouteNames.termsDetail,
              extra: TermsType.termsOfService,
            ),
          ),
          const SizedBox(height: 8),
          _buildTermsRow(
            label: l10n.terms_privacyPolicy,
            onTap: () => context.pushNamed(
              RouteNames.termsDetail,
              extra: TermsType.privacyPolicy,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildTermsRow({required String label, required VoidCallback onTap}) {
    return Semantics(
      button: true,
      label: label,
      child: GestureDetector(
      onTap: onTap,
      child: Container(
        width: double.infinity,
        height: 48,
        padding: const EdgeInsets.symmetric(horizontal: 16),
        decoration: BoxDecoration(
          border: Border.all(color: AppColors.beige),
          borderRadius: BorderRadius.circular(12),
        ),
        child: Row(
          children: [
            Expanded(
              child: Text(
                label,
                style: const TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w500,
                  color: AppColors.nearBlack,
                ),
              ),
            ),
            const Icon(
              Icons.chevron_right,
              size: 20,
              color: AppColors.warmGray,
            ),
          ],
        ),
      ),
    ),
    );
  }

  /// 상단 앱바
  Widget _buildAppBar(AppLocalizations l10n) {
    return SizedBox(
      height: 56,
      width: double.infinity,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 32),
        child: Center(
          child: Text(
            l10n.profile_title,
            style: TextStyle(
              fontSize: 20,
              fontWeight: FontWeight.w500,
              color: AppColors.nearBlack,
              height: 34 / 20,
              letterSpacing: -0.5,
            ),
          ),
        ),
      ),
    );
  }

  /// 사용자 프로필 섹션
  Widget _buildUserProfileSection(AppLocalizations l10n) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(37, 12, 32, 0),
      child: Row(
        children: [
          // 프로필 아이콘과 편집 버튼
          Semantics(
            button: true,
            label: AppLocalizations.of(context).a11y_editProfile,
            child: GestureDetector(
            onTap: () async {
              await context.pushNamed(
                RouteNames.profileSetup,
                extra: {'isInitialSetup': false},
              );
              // 수정 화면에서 복귀 시 변경된 닉네임을 즉시 반영
              if (mounted) _loadUserProfile();
            },
            child: SizedBox(
              width: 50,
              height: 50,
              child: Stack(
                clipBehavior: Clip.none,
                children: [
                  // 프로필 아이콘
                  if (TokenService.instance.userId != null)
                    LocalImageAvatar(
                      ownerType: ImageOwnerType.userProfile,
                      ownerId: TokenService.instance.userId!,
                      size: 50,
                      placeholder: SvgPicture.asset(
                        'assets/images/profile/profile.svg',
                        width: 50,
                        height: 50,
                      ),
                    )
                  else
                    SvgPicture.asset(
                      'assets/images/profile/profile.svg',
                      width: 50,
                      height: 50,
                    ),
                  // 편집 아이콘
                  Positioned(
                    right: -4,
                    bottom: -4,
                    child: Container(
                      width: 20,
                      height: 20,
                      decoration: BoxDecoration(
                        color: AppColors.brandPrimary,
                        shape: BoxShape.circle,
                      ),
                      child: Center(
                        child: SvgPicture.asset(
                          'assets/images/profile/edit.svg',
                          width: 10,
                          height: 10,
                          colorFilter: const ColorFilter.mode(AppColors.white, BlendMode.srcIn),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
          ),

          const SizedBox(width: 16),

          // 사용자 이름
          Text(
            _userName.isEmpty
                ? l10n.profile_user
                : '$_userName${l10n.profile_userSuffix}',
            style: TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.w500,
              color: AppColors.nearBlack,
              height: 22 / 16,
              letterSpacing: 0.08,
            ),
          ),
        ],
      ),
    );
  }

  /// 반려동물 프로필 카드
  Widget _buildPetProfileCard({
    required Pet pet,
    required bool isFirst,
    required String? selectedPetId,
  }) {
    final l10n = AppLocalizations.of(context);
    final isSelected = pet.id == selectedPetId;
    final species = (pet.breed?.isNotEmpty == true)
        ? pet.breed!
        : l10n.profile_noSpecies;
    final age = _formatAge(pet.birthDate, l10n);

    return Semantics(
      button: true,
      label: AppLocalizations.of(context).a11y_selectPet,
      child: GestureDetector(
      key: isFirst ? _firstPetCardKey : null,
      onTap: () async {
        // 활성 펫 전환은 ActivePetViewModel이 SSOT·영속화 담당
        await ref.read(activePetViewModelProvider.notifier).switchPet(pet.id);
      },
      child: Container(
        constraints: const BoxConstraints(minHeight: 120),
        margin: const EdgeInsets.fromLTRB(32, 0, 32, 12),
        padding: const EdgeInsets.all(20),
        decoration: BoxDecoration(
          color: isSelected ? AppColors.brandLight : _unselectedCardColor,
          border: Border.all(
            color: isSelected ? AppColors.brandPrimary : Colors.transparent,
            width: 1,
          ),
          borderRadius: BorderRadius.circular(16),
        ),
        child: Row(
          children: [
            // 프로필 이미지
            LocalImageAvatar(
              ownerType: ImageOwnerType.petProfile,
              ownerId: pet.id,
              size: 62.64,
              placeholder: SvgPicture.asset(
                'assets/images/profile/pet_profile_placeholder.svg',
                width: 62.64,
                height: 62.64,
              ),
            ),

            const SizedBox(width: 15),

            // 정보
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  // 이름과 성별
                  Row(
                    children: [
                      Flexible(
                        child: Text(
                          pet.name,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.w500,
                            color: AppColors.nearBlack,
                            height: 22 / 16,
                            letterSpacing: 0.08,
                          ),
                        ),
                      ),
                      const SizedBox(width: 1),
                      if (pet.gender == 'male' ||
                          pet.gender == 'female')
                        SvgPicture.asset(
                          pet.gender == 'male'
                              ? 'assets/images/profile/gender_male.svg'
                              : 'assets/images/profile/gender_female.svg',
                          width: 20,
                          height: 20,
                        )
                      else
                        const SizedBox(width: 20, height: 20),
                    ],
                  ),

                  const SizedBox(height: 4),

                  // 종
                  Text(
                    species,
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w500,
                      color: AppColors.mediumGray,
                      height: 22 / 12,
                      letterSpacing: 0.06,
                    ),
                  ),

                  // 나이
                  Text(
                    age,
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w500,
                      color: AppColors.mediumGray,
                      height: 22 / 12,
                      letterSpacing: 0.06,
                    ),
                  ),
                ],
              ),
            ),

            // 편집 아이콘
            Semantics(
              button: true,
              label: AppLocalizations.of(context).a11y_editPetProfile,
              child: GestureDetector(
              onTap: () => context.pushNamed(RouteNames.petProfileDetail),
              child: Container(
                width: 32,
                height: 32,
                decoration: BoxDecoration(
                  color: isSelected ? AppColors.brandPrimary : AppColors.warmGray,
                  shape: BoxShape.circle,
                ),
                child: Center(
                  child: SvgPicture.asset(
                    'assets/images/profile/edit.svg',
                    width: 14,
                    height: 14,
                    colorFilter: const ColorFilter.mode(AppColors.white, BlendMode.srcIn),
                  ),
                ),
              ),
            ),
            ),
          ],
        ),
      ),
    ),
    );
  }

  /// 소셜 계정 연동 관리 섹션
  Widget _buildSocialAccountsSection(AppLocalizations l10n) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 32),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            l10n.profile_socialAccounts,
            style: TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.w500,
              color: AppColors.nearBlack,
              height: 22 / 16,
              letterSpacing: 0.08,
            ),
          ),
          const SizedBox(height: 12),
          if (_isLoadingSocial)
            AppLoading.fullPage()
          else ...[
            _buildSocialAccountRow(
              provider: 'google',
              label: l10n.social_google,
              icon: SvgPicture.asset(
                'assets/images/btn_google/btn_google.svg',
                width: 20,
                height: 20,
              ),
              isLinked: _isProviderLinked('google'),
              onLink: _handleLinkGoogle,
              onUnlink: () => _handleUnlinkSocial('google'),
              l10n: l10n,
            ),
            // Apple 연동은 Apple 플랫폼에서만 시작할 수 있다 (감사 F10).
            // 이미 연동된 계정은 해제(서버 호출)가 가능하므로 계속 노출한다.
            if (canStartAppleSignIn || _isProviderLinked('apple')) ...[
              const SizedBox(height: 10),
              _buildSocialAccountRow(
                provider: 'apple',
                label: l10n.social_apple,
                icon: SvgPicture.asset(
                  'assets/images/btn_apple/btn_apple.svg',
                  width: 20,
                  height: 20,
                ),
                isLinked: _isProviderLinked('apple'),
                onLink: _handleLinkApple,
                onUnlink: () => _handleUnlinkSocial('apple'),
                l10n: l10n,
              ),
            ],
          ],
        ],
      ),
    );
  }

  Widget _buildSocialAccountRow({
    required String provider,
    required String label,
    required Widget icon,
    required bool isLinked,
    required VoidCallback onLink,
    required VoidCallback onUnlink,
    required AppLocalizations l10n,
  }) {
    return Container(
      constraints: const BoxConstraints(minHeight: 60),
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(14),
        color: isLinked ? AppColors.brandPale : AppColors.gray50,
        border: Border.all(
          color: isLinked ? AppColors.brandSoft : AppColors.gray200,
          width: 1,
        ),
      ),
      child: Row(
        children: [
          Container(
            width: 36,
            height: 36,
            decoration: BoxDecoration(
              color: AppColors.white,
              borderRadius: BorderRadius.circular(10),
              border: Border.all(color: AppColors.gray200, width: 0.5),
            ),
            child: Center(child: icon),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  label,
                  style: const TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w600,
                    color: AppColors.nearBlack,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  isLinked ? l10n.profile_linked : l10n.profile_notLinked,
                  style: TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w400,
                    color: isLinked ? AppColors.brandDark : AppColors.textSecondary,
                  ),
                ),
              ],
            ),
          ),
          Semantics(
            button: true,
            label: isLinked ? l10n.profile_unlink : l10n.profile_link,
            child: GestureDetector(
              onTap: _isLinkingSocial ? null : (isLinked ? onUnlink : onLink),
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 7),
                decoration: BoxDecoration(
                  color: isLinked ? AppColors.white : AppColors.brandPrimary,
                  borderRadius: BorderRadius.circular(20),
                  border: isLinked
                      ? Border.all(color: AppColors.gray300)
                      : null,
                ),
                child: Text(
                  isLinked ? l10n.profile_unlink : l10n.profile_link,
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                    color: isLinked ? AppColors.mediumGray : AppColors.white,
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  /// 로그아웃 처리
  Future<void> _handleLogout(AppLocalizations l10n) async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: Text(
          l10n.dialog_logoutTitle,
          style: const TextStyle(
            fontSize: 18,
            fontWeight: FontWeight.w600,
            color: AppColors.nearBlack,
          ),
        ),
        content: Text(
          l10n.dialog_logoutContent,
          style: const TextStyle(
            fontSize: 14,
            fontWeight: FontWeight.w400,
            color: AppColors.mediumGray,
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: Text(
              l10n.common_cancel,
              style: const TextStyle(color: AppColors.textSecondary),
            ),
          ),
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, true),
            child: Text(
              l10n.profile_logout,
              style: const TextStyle(
                color: AppColors.brandTextOnLight,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        ],
      ),
    );

    if (confirm != true || !mounted) return;

    final router = GoRouter.of(context);
    await ref.read(authViewModelProvider.notifier).logout();
    router.go(RoutePaths.login);
  }

  /// 회원 탈퇴 처리 (이중 확인)
  Future<void> _handleDeleteAccount(AppLocalizations l10n) async {
    // 1단계: 데이터 삭제 안내
    final firstConfirm = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: Text(
          l10n.dialog_deleteAccountTitle,
          style: const TextStyle(
            fontSize: 18,
            fontWeight: FontWeight.w600,
            color: AppColors.nearBlack,
          ),
        ),
        content: Text(
          l10n.dialog_deleteAccountContent,
          style: const TextStyle(
            fontSize: 14,
            fontWeight: FontWeight.w400,
            color: AppColors.mediumGray,
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: Text(
              l10n.common_cancel,
              style: const TextStyle(color: AppColors.textSecondary),
            ),
          ),
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, true),
            child: Text(
              l10n.dialog_delete,
              style: const TextStyle(
                color: AppColors.danger,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        ],
      ),
    );

    if (firstConfirm != true || !mounted) return;

    // 2단계: 최종 확인
    final finalConfirm = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: Text(
          l10n.dialog_deleteAccountFinalTitle,
          style: const TextStyle(
            fontSize: 18,
            fontWeight: FontWeight.w600,
            color: AppColors.nearBlack,
          ),
        ),
        content: Text(
          l10n.dialog_deleteAccountFinalContent,
          style: const TextStyle(
            fontSize: 14,
            fontWeight: FontWeight.w400,
            color: AppColors.mediumGray,
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: Text(
              l10n.common_cancel,
              style: const TextStyle(color: AppColors.textSecondary),
            ),
          ),
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, true),
            child: Text(
              l10n.dialog_delete,
              style: const TextStyle(
                color: AppColors.danger,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        ],
      ),
    );

    if (finalConfirm != true || !mounted) return;

    try {
      final router = GoRouter.of(context);
      await ref.read(authRepositoryProvider).deleteAccount();
      ref.invalidate(activePetProvider);
      router.go(RoutePaths.login);
    } catch (_) {
      if (!mounted) return;
      AppSnackBar.error(context, message: l10n.error_deleteAccount);
    }
  }

  /// 알림 섹션
  Widget _buildNotificationSection(AppLocalizations l10n) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 32),
      child: _buildTermsRow(
        label: l10n.notificationSettings_title,
        onTap: () => context.pushNamed(notificationSettingsRoute),
      ),
    );
  }

  /// 앱 지원 섹션
  Widget _buildAppSupportSection(AppLocalizations l10n) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 32),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            l10n.profile_appSupport,
            style: const TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.w500,
              color: AppColors.nearBlack,
              height: 22 / 16,
              letterSpacing: 0.08,
            ),
          ),
          const SizedBox(height: 12),
          _buildTermsRow(
            label: l10n.profile_rateApp,
            onTap: () => AnalyticsService.instance.openStoreListing(),
          ),
        ],
      ),
    );
  }

  /// 계정 관리 섹션 (로그아웃 + 회원 탈퇴)
  Widget _buildAccountManagementSection(AppLocalizations l10n) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 32),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            l10n.profile_accountManagement,
            style: TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.w500,
              color: AppColors.nearBlack,
              height: 22 / 16,
              letterSpacing: 0.08,
            ),
          ),
          const SizedBox(height: 12),
          // 로그아웃 버튼
          Semantics(
            button: true,
            label: l10n.profile_logout,
            child: GestureDetector(
            onTap: () => _handleLogout(l10n),
            child: Container(
              width: double.infinity,
              height: 48,
              decoration: BoxDecoration(
                border: Border.all(color: AppColors.beige),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Center(
                child: Text(
                  l10n.profile_logout,
                  style: const TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w500,
                    color: AppColors.mediumGray,
                  ),
                ),
              ),
            ),
          ),
          ),
          const SizedBox(height: 8),
          // 회원 탈퇴 버튼
          Semantics(
            button: true,
            label: l10n.profile_deleteAccount,
            child: GestureDetector(
            onTap: () => _handleDeleteAccount(l10n),
            child: Container(
              width: double.infinity,
              height: 48,
              decoration: BoxDecoration(
                border: Border.all(color: AppColors.beige),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Center(
                child: Text(
                  l10n.profile_deleteAccount,
                  style: const TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w500,
                    color: AppColors.danger,
                  ),
                ),
              ),
            ),
          ),
          ),
        ],
      ),
    );
  }

  /// 새로운 아이 등록하기 버튼
  Widget _buildAddPetButton(AppLocalizations l10n) {
    return Semantics(
      button: true,
      label: l10n.profile_addNewPet,
      child: GestureDetector(
      key: _addPetButtonKey,
      onTap: () => context.pushNamed(BirdRouteNames.register),
      child: Container(
        margin: const EdgeInsets.symmetric(horizontal: 32),
        child: DashedBorder(
          color: AppColors.warmGray,
          radius: 16,
          strokeWidth: 1,
          dashWidth: 6,
          dashGap: 6,
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: 11),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                // 플러스 아이콘
                Container(
                  width: 14.15,
                  height: 14.15,
                  decoration: const BoxDecoration(
                    color: AppColors.warmGray,
                    shape: BoxShape.circle,
                  ),
                  child: const Icon(
                    Icons.add,
                    size: 10,
                    color: AppColors.white,
                  ),
                ),

                const SizedBox(width: 8),

                // 텍스트
                Text(
                  l10n.profile_addNewPet,
                  style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w500,
                    color: AppColors.textSecondary,
                    height: 34 / 16,
                    letterSpacing: -0.5,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    ),
    );
  }
}
