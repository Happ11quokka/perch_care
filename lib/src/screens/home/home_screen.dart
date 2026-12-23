import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:go_router/go_router.dart';
import '../../theme/colors.dart';
import '../../widgets/pressable_scale.dart';
import '../../router/route_names.dart';
import '../../router/route_paths.dart';
import '../../services/analytics/analytics_service.dart';
import '../../services/storage/local_image_storage_service.dart';
import '../../widgets/local_image_avatar.dart';
import '../../widgets/health_summary_card.dart';
import '../../models/pet.dart';
import '../../models/bhi_result.dart';
import '../../models/health_summary.dart';
import '../../models/pet_insight.dart';
import '../../services/coach_mark/coach_mark_service.dart';
import '../../theme/durations.dart';
import '../../view_models/home/home_state.dart';
import '../../view_models/home/home_view_model.dart';
import '../../widgets/app_loading.dart';
import '../../widgets/bottom_nav_bar.dart';
import '../../widgets/coach_mark_overlay.dart';
import '../../widgets/empty_state_widget.dart';
import '../../../l10n/app_localizations.dart';

class HomeScreen extends ConsumerStatefulWidget {
  const HomeScreen({super.key});

  @override
  ConsumerState<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends ConsumerState<HomeScreen> {
  // UI 상태(월/주 선택, 코치마크, 스크롤)는 View가 소유. 데이터 상태는 HomeViewModel이 소유.
  bool _isMonthlyView = true;
  int _selectedMonth = DateTime.now().month;
  int _selectedYear = DateTime.now().year;
  int _selectedWeek = 1;
  bool _pendingCoachMark = false;

  // ViewModel state를 build 시점에 mirroring (기존 위젯 메서드들이 이 필드를 참조).
  Pet? _activePet;
  BhiResult? _bhiResult;
  bool _hasWeightData = false;
  bool _hasFoodData = false;
  bool _hasWaterData = false;
  int _wciLevel = 0;
  bool _isBhiLoading = false;
  bool _isBhiOffline = false;
  String? _lastUpdateText;
  HealthSummary? _healthSummary;
  PetInsight? _latestInsight;

  // 코치마크 타겟 키
  final _wciCardKey = GlobalKey();
  final _aiHealthCheckKey = GlobalKey();
  final _insightsSectionKey = GlobalKey();
  final _weightCardKey = GlobalKey();
  final _waterCardKey = GlobalKey();
  final _foodCardKey = GlobalKey();
  final _healthSignalCardKey = GlobalKey();

  // 스크롤 컨트롤러 (코치마크 자동 스크롤용)
  final _scrollController = ScrollController();

  // 월 선택기 전용 — build마다 재생성하면 컨트롤러가 누수되므로 1회 생성 후 재사용.
  ScrollController? _monthScrollController;

  // WCI 단계별 설명 텍스트를 가져오는 메소드
  Map<int, String> _getWciDescriptions(AppLocalizations l10n) => {
    1: l10n.wci_level1,
    2: l10n.wci_level2,
    3: l10n.wci_level3,
    4: l10n.wci_level4,
    5: l10n.wci_level5,
  };

  @override
  void initState() {
    super.initState();
    if (kDebugMode) { debugPrint('[HomeScreen] initState called'); }
    // 첫 렌더 직후 오프라인 큐 처리 (fire-and-forget) + 코치마크 트리거.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      ref.read(homeViewModelProvider.notifier).processOfflineQueue();
      _maybeShowCoachMarks();
    });
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_pendingCoachMark) {
      _pendingCoachMark = false;
      _maybeShowCoachMarks();
    }
  }

  @override
  void dispose() {
    _scrollController.dispose();
    _monthScrollController?.dispose();
    super.dispose();
  }

  Future<void> _maybeShowCoachMarks() async {
    final coachService = CoachMarkService.instance;
    if (await coachService.hasSeen(CoachMarkService.screenHome)) return;

    // 레이아웃 안정화 대기
    await Future.delayed(AppDurations.coachMarkDelay);
    if (!mounted) return;

    // 홈 화면이 실제로 보이는 상태인지 확인 (자식 라우트가 위에 없을 때만)
    final currentPath = GoRouterState.of(context).uri.path;
    if (currentPath != RoutePaths.home) {
      _pendingCoachMark = true;
      return;
    }

    final l10n = AppLocalizations.of(context);

    CoachMarkOverlay.show(
      context,
      scrollController: _scrollController,
      steps: [
        // 1. WCI 건강 상태 카드
        CoachMarkStep(
          targetKey: _wciCardKey,
          title: l10n.coach_wciCard_title,
          body: l10n.coach_wciCard_body,
        ),
        // 2. AI 건강체크 배너
        CoachMarkStep(
          targetKey: _aiHealthCheckKey,
          title: l10n.coach_aiHealthCheck_title,
          body: l10n.coach_aiHealthCheck_body,
        ),
        // 3. 주간 인사이트 (펫이 있을 때만 표시됨)
        if (_activePet != null)
          CoachMarkStep(
            targetKey: _insightsSectionKey,
            title: l10n.coach_insights_title,
            body: l10n.coach_insights_body,
          ),
        // 4. 체중 카드
        CoachMarkStep(
          targetKey: _weightCardKey,
          title: l10n.coach_weightCard_title,
          body: l10n.coach_weightCard_body,
        ),
        // 5. 사료 카드
        CoachMarkStep(
          targetKey: _foodCardKey,
          title: l10n.coach_foodCard_title,
          body: l10n.coach_foodCard_body,
        ),
        // 6. 수분 카드
        CoachMarkStep(
          targetKey: _waterCardKey,
          title: l10n.coach_waterCard_title,
          body: l10n.coach_waterCard_body,
        ),
        // 7. 건강 신호 카드
        CoachMarkStep(
          targetKey: _healthSignalCardKey,
          title: l10n.coach_healthSignalCard_title,
          body: l10n.coach_healthSignalCard_body,
        ),
        // 8. 기록 탭 (하단 네비게이션)
        CoachMarkStep(
          targetKey: BottomNavBar.recordsTabKey,
          title: l10n.coach_recordsTab_title,
          body: l10n.coach_recordsTab_body,
          isScrollable: false,
        ),
        // 9. 앵박사 탭 (하단 네비게이션)
        CoachMarkStep(
          targetKey: BottomNavBar.chatbotTabKey,
          title: l10n.coach_chatbotTab_title,
          body: l10n.coach_chatbotTab_body,
          isScrollable: false,
        ),
      ],
      nextLabel: l10n.coach_next,
      gotItLabel: l10n.coach_gotIt,
      skipLabel: l10n.coach_skip,
      onComplete: () => coachService.markSeen(CoachMarkService.screenHome),
    );
  }

  /// 선택된 기간(월/주)에 해당하는 대표 날짜를 반환
  DateTime _getTargetDateForPeriod() {
    final now = DateTime.now();
    if (_isMonthlyView) {
      final lastDay = DateTime(_selectedYear, _selectedMonth + 1, 0);
      return lastDay.isAfter(now) ? now : lastDay;
    } else {
      final firstOfMonth = DateTime(now.year, now.month, 1);
      final weekEnd = firstOfMonth.add(Duration(days: _selectedWeek * 7 - 1));
      return weekEnd.isAfter(now) ? now : weekEnd;
    }
  }

  /// 선택된 기간의 BHI 데이터를 ViewModel에 요청.
  void _loadBhiForSelectedPeriod() {
    final targetDate = _getTargetDateForPeriod();
    ref.read(homeViewModelProvider.notifier).loadBhiForDate(targetDate);
  }

  /// BHI 서버 조회 시점 기반 타임스탬프 문자열 생성 (state 기반)
  String _formatLastUpdateTime(AppLocalizations l10n, DateTime? fetchTime) {
    if (fetchTime == null) {
      return l10n.home_noUpdateData;
    }
    final difference = DateTime.now().difference(fetchTime);
    if (difference.inHours < 1) {
      return l10n.home_updatedAgo(difference.inMinutes);
    } else if (difference.inHours < 24) {
      return l10n.home_updatedHoursAgo(difference.inHours);
    } else {
      return l10n.home_updatedOnDate(fetchTime.month, fetchTime.day);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final homeAsync = ref.watch(homeViewModelProvider);

    // HomeState를 필드에 mirroring (기존 위젯 메서드들이 참조 가능하도록).
    final HomeState state = homeAsync.valueOrNull ?? const HomeState();
    _activePet = state.activePet;
    _bhiResult = state.bhi;
    _healthSummary = state.healthSummary;
    _latestInsight = state.insight;
    _wciLevel = state.wciLevel;
    _hasWeightData = state.hasWeight;
    _hasFoodData = state.hasFood;
    _hasWaterData = state.hasWater;
    _isBhiLoading = state.isBhiLoading;
    _isBhiOffline = state.isBhiOffline;
    _lastUpdateText = _formatLastUpdateTime(l10n, state.lastBhiFetchTime);

    final showFullLoading = homeAsync.isLoading && state.activePet == null;
    // 초기 로드 실패(이전 값 없음): 빈 HomeState로 그리면 "펫 없음"처럼 보이므로
    // 에러 + 재시도 UI를 표시한다. 이전 값이 있는 에러(펫 전환 실패 등)는 기존
    // 콘텐츠를 유지한다. 당겨서 새로고침은 이 상태에서도 그대로 동작(VM이 전체 재로드).
    final showLoadError =
        homeAsync.hasError && !homeAsync.hasValue && !homeAsync.isLoading;

    return Scaffold(
      backgroundColor: AppColors.gray150,
      // NOTE: 로딩→콘텐츠 크로스페이드는 코드리뷰에서 제거됨. content→loading→content
      // 재전환(펫 0마리 최초 등록 경로) 시 AnimatedSwitcher가 두 content 서브트리를
      // 동시에 유지해 코치마크 GlobalKey 중복·스크롤컨트롤러 이중 attach 크래시가 남.
      body: showFullLoading
          ? AppLoading.fullPage()
          : Stack(
              children: [
                // 스크롤 가능한 컨텐츠
                Column(
                  children: [
                    // 헤더 높이만큼 공간 확보 (paddingOf — 키보드 등 다른 MediaQuery
                    // 변화에 홈 전체가 rebuild되지 않도록 padding만 구독)
                    SizedBox(height: MediaQuery.paddingOf(context).top + 140),
                    Expanded(
                      child: RefreshIndicator.adaptive(
                        color: AppColors.brandPrimary,
                        onRefresh: () => ref
                            .read(homeViewModelProvider.notifier)
                            .pullToRefresh(_getTargetDateForPeriod()),
                        child: SingleChildScrollView(
                          controller: _scrollController,
                          physics: const AlwaysScrollableScrollPhysics(),
                          child: Padding(
                            padding:
                                const EdgeInsets.symmetric(horizontal: 17),
                            // 펫 전환/갱신 중 콘텐츠를 디밍해 '데이터 갱신 중'임을
                            // 드러낸다. 서브트리를 복제하지 않아 coach mark
                            // GlobalKey 중복 없이 안전하다.
                            child: showLoadError
                                ? _buildLoadErrorState(l10n)
                                : AnimatedOpacity(
                              opacity: (homeAsync.isLoading &&
                                      state.activePet != null)
                                  ? 0.5
                                  : 1.0,
                              duration:
                                  AppDurations.of(context, AppDurations.quick),
                              curve: AppCurves.enter,
                              child: Column(
                                children: [
                                  const SizedBox(height: 24),
                                  // WCI 건강 상태 카드
                                  Container(
                                      key: _wciCardKey, child: _buildWCICard()),
                                  const SizedBox(height: 12),
                                  // AI 건강체크 배너
                                  _buildAiHealthCheckBanner(),
                                  const SizedBox(height: 12),
                                  // 건강 변화 요약 카드 (Phase 3-3)
                                  if (_healthSummary != null)
                                    HealthSummaryCard(
                                      summary: _healthSummary!,
                                    ),
                                  if (_healthSummary != null)
                                    const SizedBox(height: 12),
                                  // 주간 인사이트 (Phase 3-4)
                                  Container(
                                      key: _insightsSectionKey,
                                      child: _buildInsightsSection()),
                                  // 하단 4개 카드
                                  _buildBottomCards(),
                                  const SizedBox(height: 24),
                                ],
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
                // 상단 헤더 (고정, 위에 표시)
                Positioned(
                  top: 0,
                  left: 0,
                  right: 0,
                  child: _buildHeader(),
                ),
              ],
            ),
    );
  }

  /// 초기 로드 실패 상태 — 에러 안내 + 재시도 버튼.
  /// RefreshIndicator 안에 배치되므로 당겨서 새로고침으로도 재시도할 수 있다.
  Widget _buildLoadErrorState(AppLocalizations l10n) {
    return Padding(
      padding: const EdgeInsets.only(top: 64),
      child: EmptyStateWidget(
        icon: Icons.cloud_off_outlined,
        title: l10n.error_loadPet,
        subtitle: l10n.error_server,
        actionLabel: l10n.hc_retry,
        onAction: () => ref
            .read(homeViewModelProvider.notifier)
            .retry(targetDate: _getTargetDateForPeriod()),
      ),
    );
  }

  Widget _buildHeader() {
    return Container(
      decoration: BoxDecoration(
        color: AppColors.white,
        borderRadius: const BorderRadius.only(
          bottomLeft: Radius.circular(32),
          bottomRight: Radius.circular(32),
        ),
        boxShadow: [
          BoxShadow(
            color: AppColors.black.withValues(alpha: 0.25),
            blurRadius: 4,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: SafeArea(
        bottom: false,
        child: Column(
          children: [
            const SizedBox(height: 10),
            // 토글 버튼, 펫 이름, 프로필 아이콘
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 24),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  // 토글 버튼 (왼쪽)
                  _buildViewToggle(),
                  const SizedBox(width: 8),
                  // 펫 이름 칩 — 좁은 화면에서는 이름을 말줄임해 토글과 겹치지 않게 축소
                  Flexible(
                    child: Semantics(
                    button: true,
                    label: AppLocalizations.of(context).a11y_selectPet,
                    child: PressableScale(
                    onTap: () {
                      context.pushNamed(RouteNames.profile);
                    },
                    child: Container(
                      padding: const EdgeInsets.only(
                        left: 4,
                        right: 14,
                        top: 4,
                        bottom: 4,
                      ),
                      decoration: BoxDecoration(
                        color: AppColors.gray50,
                        borderRadius: BorderRadius.circular(100),
                        border: Border.all(
                          color: AppColors.gray250,
                          width: 1,
                        ),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          // 펫 아바타
                          if (_activePet != null)
                            LocalImageAvatar(
                              ownerType: ImageOwnerType.petProfile,
                              ownerId: _activePet!.id,
                              size: 28,
                              placeholder: ClipOval(
                                child: SvgPicture.asset(
                                  'assets/images/profile/pet_profile_placeholder.svg',
                                  width: 28,
                                  height: 28,
                                  fit: BoxFit.cover,
                                ),
                              ),
                            )
                          else
                            ClipOval(
                              child: SvgPicture.asset(
                                'assets/images/profile/pet_profile_placeholder.svg',
                                width: 28,
                                height: 28,
                                fit: BoxFit.cover,
                              ),
                            ),
                          const SizedBox(width: 8),
                          // 이름
                          Flexible(
                            child: ConstrainedBox(
                              constraints: const BoxConstraints(maxWidth: 80),
                              child: Text(
                                _activePet?.name ?? '',
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(
                                  fontSize: 14,
                                  fontWeight: FontWeight.w600,
                                  color: AppColors.nearBlack,
                                  letterSpacing: -0.35,
                                ),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                  ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 12),
            // 월/주 선택기 (애니메이션)
            AnimatedSwitcher(
              duration: const Duration(milliseconds: 300),
              transitionBuilder: (child, animation) {
                return FadeTransition(
                  opacity: animation,
                  child: SlideTransition(
                    position: Tween<Offset>(
                      begin: const Offset(0, 0.1),
                      end: Offset.zero,
                    ).animate(CurvedAnimation(
                      parent: animation,
                      curve: Curves.easeOutCubic,
                    )),
                    child: child,
                  ),
                );
              },
              child: _isMonthlyView
                  ? _buildMonthSelector()
                  : _buildWeekSelector(),
            ),
            const SizedBox(height: 24),
          ],
        ),
      ),
    );
  }

  Widget _buildViewToggle() {
    final l10n = AppLocalizations.of(context);

    return Container(
      width: 170,
      height: 48,
      padding: const EdgeInsets.all(2),
      decoration: BoxDecoration(
        color: AppColors.gray150,
        borderRadius: BorderRadius.circular(24),
      ),
      child: Stack(
          children: [
            // 애니메이션되는 배경 pill
            AnimatedPositioned(
              duration: const Duration(milliseconds: 250),
              curve: Curves.easeInOut,
              left: _isMonthlyView ? 0 : 83,
              top: 0,
              bottom: 0,
              child: Container(
                width: 83,
                decoration: BoxDecoration(
                  color: AppColors.brandPrimary,
                  borderRadius: BorderRadius.circular(100),
                ),
              ),
            ),
            // 텍스트 버튼들
            Row(
              children: [
                Expanded(
                  child: Semantics(
                    button: true,
                    label: l10n.home_monthlyUnit,
                    child: GestureDetector(
                    onTap: () {
                      if (_isMonthlyView) return;
                      setState(() {
                        _isMonthlyView = true;
                      });
                      _loadBhiForSelectedPeriod();
                    },
                    child: Container(
                      color: Colors.transparent,
                      alignment: Alignment.center,
                      child: AnimatedDefaultTextStyle(
                        duration: const Duration(milliseconds: 250),
                        curve: Curves.easeInOut,
                        style: TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.w600,
                          color: _isMonthlyView ? AppColors.white : AppColors.textSecondary,
                          letterSpacing: -0.35,
                        ),
                        child: Text(l10n.home_monthlyUnit),
                      ),
                    ),
                  ),
                  ),
                ),
                Expanded(
                  child: Semantics(
                    button: true,
                    label: l10n.home_weeklyUnit,
                    child: GestureDetector(
                    onTap: () {
                      if (!_isMonthlyView) return;
                      final now = DateTime.now();
                      final weekCount = _getWeekCountForMonth(now.year, now.month);
                      setState(() {
                        _isMonthlyView = false;
                        if (_selectedWeek > weekCount) {
                          _selectedWeek = weekCount;
                        }
                      });
                      _loadBhiForSelectedPeriod();
                    },
                    child: Container(
                      color: Colors.transparent,
                      alignment: Alignment.center,
                      child: AnimatedDefaultTextStyle(
                        duration: const Duration(milliseconds: 250),
                        curve: Curves.easeInOut,
                        style: TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.w600,
                          color: !_isMonthlyView ? AppColors.white : AppColors.textSecondary,
                          letterSpacing: -0.35,
                        ),
                        child: Text(l10n.home_weeklyUnit),
                      ),
                    ),
                  ),
                  ),
                ),
              ],
            ),
          ],
        ),
    );
  }

  Widget _buildMonthSelector() {
    final l10n = AppLocalizations.of(context);

    // Generate 12 months: past 11 months + current month
    final currentMonth = DateTime.now().month;
    final currentYear = DateTime.now().year;
    final monthsWithYear = <({int year, int month})>[];
    for (int i = -11; i <= 0; i++) {
      var m = currentMonth + i;
      var y = currentYear;
      while (m < 1) { m += 12; y--; }
      while (m > 12) { m -= 12; y++; }
      monthsWithYear.add((year: y, month: m));
    }

    // Find index of selected month for initial scroll
    final selectedIndex = monthsWithYear.indexWhere(
      (e) => e.month == _selectedMonth && e.year == _selectedYear,
    );

    return SizedBox(
      key: const ValueKey('month'),
      height: 36,
      child: LayoutBuilder(
        builder: (context, constraints) {
          const itemWidth = 36.0;
          const itemSpacing = 4.0;
          final totalItemWidth = itemWidth + itemSpacing;
          // 선택 항목을 중앙에 배치. leading padding((maxWidth-itemWidth)/2)이
          // 이미 콘텐츠에 포함되므로 중앙 오프셋은 index*totalItemWidth이다.
          final initialOffset = selectedIndex >= 0
              ? (selectedIndex * totalItemWidth).clamp(0.0, double.infinity)
              : 0.0;

          _monthScrollController ??=
              ScrollController(initialScrollOffset: initialOffset);
          return ListView.separated(
            controller: _monthScrollController,
            scrollDirection: Axis.horizontal,
            padding: EdgeInsets.symmetric(
              horizontal: (constraints.maxWidth - itemWidth) / 2,
            ),
            itemCount: monthsWithYear.length,
            separatorBuilder: (_, __) => const SizedBox(width: itemSpacing),
            itemBuilder: (context, index) {
              final entry = monthsWithYear[index];
              final isSelected = entry.month == _selectedMonth && entry.year == _selectedYear;
              return Semantics(
                button: true,
                label: l10n.home_monthFormat(entry.month),
                child: GestureDetector(
                onTap: () {
                  if (_selectedMonth == entry.month && _selectedYear == entry.year) return;
                  setState(() {
                    _selectedMonth = entry.month;
                    _selectedYear = entry.year;
                  });
                  // 선택한 달을 중앙으로 스크롤 (reduced-motion 시 즉시 이동 —
                  // animateTo(Duration.zero)는 assert 크래시하므로 jumpTo로 분기)
                  final controller = _monthScrollController;
                  if (controller != null && controller.hasClients) {
                    final target = (index * totalItemWidth)
                        .clamp(0.0, controller.position.maxScrollExtent);
                    final scrollDuration =
                        AppDurations.of(context, AppDurations.normal);
                    if (scrollDuration == Duration.zero) {
                      controller.jumpTo(target);
                    } else {
                      controller.animateTo(
                        target,
                        duration: scrollDuration,
                        curve: AppCurves.enter,
                      );
                    }
                  }
                  _loadBhiForSelectedPeriod();
                },
                child: AnimatedContainer(
                  duration: AppDurations.of(context, AppDurations.feedback),
                  curve: AppCurves.enter,
                  width: itemWidth,
                  height: 36,
                  decoration: BoxDecoration(
                    color: isSelected ? AppColors.brandPrimary : Colors.transparent,
                    borderRadius: BorderRadius.circular(100),
                  ),
                  alignment: Alignment.center,
                  child: Text(
                    l10n.home_monthFormat(entry.month),
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: isSelected ? FontWeight.w600 : FontWeight.w400,
                      color: isSelected ? AppColors.white : AppColors.mediumGray,
                      letterSpacing: -0.3,
                    ),
                  ),
                ),
              ),
              );
            },
          );
        },
      ),
    );
  }

  /// 해당 월의 주 수를 계산 (1주=1~7일 기준)
  int _getWeekCountForMonth(int year, int month) {
    final daysInMonth = DateTime(year, month + 1, 0).day;
    return (daysInMonth / 7).ceil();
  }

  Widget _buildWeekSelector() {
    final l10n = AppLocalizations.of(context);
    final now = DateTime.now();
    final weekCount = _getWeekCountForMonth(now.year, now.month);
    final weeks = List.generate(weekCount, (i) => i + 1);

    return SizedBox(
      key: const ValueKey('week'),
      height: 36,
      child: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: weeks.map((week) {
          final isSelected = week == _selectedWeek;
          return Semantics(
            button: true,
            label: l10n.home_weekFormat(week),
            child: GestureDetector(
            onTap: () {
              if (_selectedWeek == week) return;
              setState(() {
                _selectedWeek = week;
              });
              _loadBhiForSelectedPeriod();
            },
            child: AnimatedContainer(
              duration: AppDurations.of(context, AppDurations.feedback),
              curve: AppCurves.enter,
              width: 36,
              height: 36,
              margin: const EdgeInsets.symmetric(horizontal: 8),
              decoration: BoxDecoration(
                color: isSelected ? AppColors.brandPrimary : Colors.transparent,
                borderRadius: BorderRadius.circular(100),
              ),
              alignment: Alignment.center,
              child: Text(
                l10n.home_weekFormat(week),
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: isSelected ? FontWeight.w600 : FontWeight.w400,
                  color: isSelected ? AppColors.white : AppColors.mediumGray,
                  letterSpacing: -0.3,
                ),
              ),
            ),
          ),
          );
        }).toList(),
      ),
    );
  }

  Widget _buildWCICard() {
    final l10n = AppLocalizations.of(context);
    final petName = _activePet?.name ?? l10n.common_defaultPetName;
    final wciDescriptions = _getWciDescriptions(l10n);

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 0, vertical: 12),
      decoration: BoxDecoration(
        color: AppColors.white,
        borderRadius: BorderRadius.circular(16),
      ),
      child: Column(
        children: [
          // 헤더
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 20),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Expanded(
                  child: Semantics(
                  button: true,
                  label: AppLocalizations.of(context).a11y_wciHealthStatus,
                  child: GestureDetector(
                  behavior: HitTestBehavior.opaque,
                  onTap: () => context.pushNamed(RouteNames.wciIndex),
                  child: RichText(
                    text: TextSpan(
                      style: const TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w600,
                        color: AppColors.black,
                      ),
                      children: [
                        TextSpan(
                          text: 'WCI',
                          style: const TextStyle(
                            decoration: TextDecoration.underline,
                          ),
                        ),
                        TextSpan(
                          text: '*',
                          style: const TextStyle(
                            color: AppColors.brandTextOnLight,
                          ),
                        ),
                        TextSpan(text: ' ${l10n.home_wciHealthStatus.replaceAll('WCI* ', '')}'),
                      ],
                    ),
                  ),
                ),
                ),
                ),
                const SizedBox(width: 8),
                // 마지막 업데이트 — 좁은 화면/큰 글자에서는 말줄임
                Flexible(
                  child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Icon(
                      Icons.access_time,
                      size: 16,
                      color: AppColors.warmGray,
                    ),
                    const SizedBox(width: 4),
                    Flexible(
                      child: Text(
                        _lastUpdateText ?? l10n.home_noUpdateData,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w400,
                          color: AppColors.textSecondary,
                        ),
                      ),
                    ),
                  ],
                ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 12),
          const Padding(
            padding: EdgeInsets.symmetric(horizontal: 20),
            child: Divider(
              height: 1,
              thickness: 1,
              color: AppColors.gray150,
            ),
          ),
          const SizedBox(height: 24),
          // 로딩 시 반투명 처리로 자연스러운 전환
          AnimatedOpacity(
            opacity: _isBhiLoading ? 0.4 : 1.0,
            duration: AppDurations.of(context, AppDurations.quick),
            child: Column(
              children: [
                // 일러스트레이션 — WCI 레벨 변경 시 하드 스왑 대신 fade+scale reveal
                AnimatedSwitcher(
                  duration: AppDurations.of(context, AppDurations.normal),
                  switchInCurve: AppCurves.enter,
                  switchOutCurve: AppCurves.exit,
                  transitionBuilder: (child, animation) => FadeTransition(
                    opacity: animation,
                    child: ScaleTransition(
                      scale: Tween<double>(begin: 0.95, end: 1.0)
                          .animate(animation),
                      child: child,
                    ),
                  ),
                  child: _wciLevel == 0
                      ? SvgPicture.asset(
                          'assets/images/home_vector/wci_bird_empty.svg',
                          key: const ValueKey('wci_level_0'),
                          width: 119,
                          height: 171,
                        )
                      : Image.asset(
                          'assets/images/home_vector/lv$_wciLevel.png',
                          key: ValueKey('wci_level_$_wciLevel'),
                          width: 160,
                          height: 240,
                          cacheWidth: 320,
                          cacheHeight: 480,
                        ),
                ),
                const SizedBox(height: 13),
                // 설명 텍스트
                if (_wciLevel == 0 && _isBhiOffline) ...[
                  // 오프라인 상태 안내
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 16,
                      vertical: 8,
                    ),
                    decoration: BoxDecoration(
                      color: AppColors.gray150,
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const Icon(
                          Icons.wifi_off_rounded,
                          size: 16,
                          color: AppColors.warmGray,
                        ),
                        const SizedBox(width: 8),
                        Flexible(
                          child: Text(
                            l10n.error_network,
                            style: const TextStyle(
                              fontSize: 12,
                              color: AppColors.textSecondary,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ] else if (_wciLevel == 0) ...[
                  Text(
                    l10n.home_enterDataPrompt(petName),
                    style: const TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w400,
                      color: AppColors.mediumGray,
                      letterSpacing: -0.35,
                      height: 24 / 14,
                    ),
                  ),
                  Text(
                    l10n.home_checkStatus,
                    style: const TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w400,
                      color: AppColors.mediumGray,
                      letterSpacing: -0.35,
                      height: 24 / 14,
                    ),
                  ),
                ] else
                  Text(
                    wciDescriptions[_wciLevel] ?? '',
                    textAlign: TextAlign.center,
                    style: const TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w400,
                      color: AppColors.mediumGray,
                      letterSpacing: -0.35,
                      height: 24 / 14,
                    ),
                  ),
                const SizedBox(height: 24),
                // 진행도 바
                _buildProgressBars(),
                const SizedBox(height: 8),
                // 단계 표시
                Text(
                  l10n.home_level(_wciLevel),
                  style: const TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w700,
                    color: AppColors.nearBlack,
                    height: 20 / 16,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 12),
        ],
      ),
    );
  }

  Widget _buildProgressBars() {
    // 5개 슬롯: 동그라미가 현재 레벨 위치로 이동
    // lv0: 중앙(3번) 회색 동그라미, 바 없음(전부 회색)
    // lv1: 1번 동그라미
    // lv2: 1번 바(주황) + 2번 동그라미
    // lv3: 1~2번 바(주황) + 3번 동그라미
    // lv4: 1~3번 바(주황) + 4번 동그라미
    // lv5: 1~4번 바(주황) + 5번 동그라미
    final int circlePos = _wciLevel == 0 ? 3 : _wciLevel; // 0이면 중앙(3)

    final List<Widget> children = [];
    for (int i = 1; i <= 5; i++) {
      if (i > 1) children.add(const SizedBox(width: 2));

      if (i == circlePos) {
        // 동그라미
        children.add(Container(
          width: 22,
          height: 22,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            border: Border.all(
              color: _wciLevel > 0 ? AppColors.brandPrimary : AppColors.gray150,
              width: 2,
            ),
            color: AppColors.white,
          ),
        ));
      } else {
        // 바: 동그라미 왼쪽이면 채움, 오른쪽이면 비움
        final bool filled = _wciLevel > 0 && i < circlePos;
        children.add(Expanded(child: _buildProgressBar(filled)));
      }
    }

    // 바 4개(74px) + 원(22px) + 간격(2px×4) = 326px. 좁은 화면에서는 바가 축소된다.
    return Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 326),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: children,
        ),
      ),
    );
  }

  Widget _buildProgressBar(bool isActive) {
    return AnimatedContainer(
      duration: AppDurations.of(context, AppDurations.quick),
      curve: AppCurves.enter,
      height: 8,
      decoration: BoxDecoration(
        color: isActive ? AppColors.brandPrimary : AppColors.gray150,
        borderRadius: BorderRadius.circular(1),
        border: Border.all(
          color: AppColors.gray150,
          width: 1,
        ),
      ),
    );
  }

  void _logButton(String id) =>
      AnalyticsService.instance.logButtonTap(id, screen: RouteNames.home);

  Widget _buildAiHealthCheckBanner() {
    final l10n = AppLocalizations.of(context);
    return Semantics(
      button: true,
      label: l10n.hc_title,
      child: PressableScale(
      key: _aiHealthCheckKey,
      onTap: () {
        _logButton('photo_check_open');
        context.pushNamed(RouteNames.healthCheck);
      },
      child: Container(
        width: double.infinity,
        constraints: const BoxConstraints(minHeight: 80),
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
        decoration: BoxDecoration(
          gradient: const LinearGradient(
            colors: [AppColors.brandPrimary, AppColors.brandDark],
          ),
          borderRadius: BorderRadius.circular(16),
        ),
        child: Row(
          children: [
            Expanded(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    AppLocalizations.of(context).hc_title,
                    style: const TextStyle(
                      fontSize: 17,
                      fontWeight: FontWeight.w700,
                      color: AppColors.white,
                      letterSpacing: -0.4,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    AppLocalizations.of(context).hc_photoSubtitle,
                    style: const TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w400,
                      color: AppColors.white,
                      letterSpacing: -0.3,
                    ),
                  ),
                ],
              ),
            ),
            const Icon(Icons.camera_alt_outlined, color: AppColors.white, size: 32),
          ],
        ),
      ),
    ),
    );
  }

  Widget _buildInsightsSection() {
    final l10n = AppLocalizations.of(context);

    // 인사이트가 있으면 전원 노출
    if (_latestInsight != null) {
      return Column(
        children: [
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(17),
            decoration: BoxDecoration(
              color: AppColors.white,
              borderRadius: BorderRadius.circular(16),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    const Icon(Icons.lightbulb_outline, size: 18, color: AppColors.brandPrimary),
                    const SizedBox(width: 6),
                    Text(
                      l10n.home_insightsTitle,
                      style: const TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w600,
                        color: AppColors.nearBlack,
                        letterSpacing: -0.4,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                Text(
                  _latestInsight!.summary,
                  style: const TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w400,
                    color: AppColors.mediumGray,
                    height: 1.5,
                  ),
                ),
                if (_latestInsight!.recommendations.isNotEmpty) ...[
                  const SizedBox(height: 12),
                  Text(
                    l10n.home_insightsRecommendations,
                    style: const TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w600,
                      color: AppColors.nearBlack,
                    ),
                  ),
                  const SizedBox(height: 6),
                  ...(_latestInsight!.recommendations.take(3).map((rec) => Padding(
                    padding: const EdgeInsets.only(bottom: 4),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text('• ', style: TextStyle(fontSize: 14, color: AppColors.mediumGray)),
                        Expanded(
                          child: Text(
                            rec,
                            style: const TextStyle(
                              fontSize: 13,
                              fontWeight: FontWeight.w400,
                              color: AppColors.mediumGray,
                              height: 1.4,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ))),
                ],
              ],
            ),
          ),
          const SizedBox(height: 12),
        ],
      );
    }

    // 인사이트가 아직 없으면 섹션 미표시
    return const SizedBox.shrink();
  }

  Widget _buildBottomCards() {
    final l10n = AppLocalizations.of(context);

    return Column(
      children: [
        // 첫 번째 행: 체중, 사료
        // IntrinsicHeight: 큰 글자에서 카드가 내용만큼 늘어나도 두 카드 높이를 맞춘다
        IntrinsicHeight(
          child: Row(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Expanded(
              child: Container(
                key: _weightCardKey,
                child: _buildDataCard(
                  title: l10n.home_weight,
                  subtitle: l10n.home_weightHint,
                  iconPath: 'assets/images/home_vector/weight.svg',
                  hasData: _hasWeightData,
                  onTap: () async {
                    _logButton('weight_record_open');
                    await context.pushNamed(RouteNames.weightRecord);
                    ref.read(homeViewModelProvider.notifier).refreshBhi();
                  },
                ),
              ),
            ),
            const SizedBox(width: 6),
            Expanded(
              child: Container(
                key: _foodCardKey,
                child: _buildDataCard(
                  title: l10n.home_food,
                  subtitle: l10n.home_foodHint,
                  iconPath: 'assets/images/home_vector/eat.svg',
                  hasData: _hasFoodData,
                  onTap: () async {
                    _logButton('food_record_open');
                    await context.pushNamed(RouteNames.foodRecord);
                    ref.read(homeViewModelProvider.notifier).refreshBhi();
                  },
                ),
              ),
            ),
          ],
        ),
        ),
        const SizedBox(height: 6),
        // 두 번째 행: 수분, 오늘의 건강 신호
        IntrinsicHeight(
          child: Row(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Expanded(
              child: Container(
                key: _waterCardKey,
                child: _buildDataCard(
                  title: l10n.home_water,
                  subtitle: l10n.home_waterHint,
                  iconPath: 'assets/images/home_vector/water.svg',
                  hasData: _hasWaterData,
                  onTap: () async {
                    await context.pushNamed(RouteNames.waterRecord);
                    ref.read(homeViewModelProvider.notifier).refreshBhi();
                  },
                ),
              ),
            ),
            const SizedBox(width: 6),
            Expanded(
              child: Container(
                key: _healthSignalCardKey,
                child: _buildHealthSignalCard(),
              ),
            ),
          ],
        ),
        ),
      ],
    );
  }

  Widget _buildDataCard({
    required String title,
    required String subtitle,
    required String iconPath,
    required bool hasData,
    required VoidCallback onTap,
  }) {
    return Semantics(
      button: true,
      label: title,
      child: PressableScale(
      onTap: onTap,
      child: Container(
        constraints: const BoxConstraints(minHeight: 170),
        padding: const EdgeInsets.all(17),
        decoration: BoxDecoration(
          color: AppColors.white,
          borderRadius: BorderRadius.circular(16),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // 헤더
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Expanded(
                  child: Text(
                    title,
                    style: const TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w500,
                      color: AppColors.nearBlack,
                      letterSpacing: -0.4,
                    ),
                  ),
                ),
                const Icon(
                  Icons.chevron_right,
                  size: 24,
                  color: AppColors.warmGray,
                ),
              ],
            ),
            Text(
              subtitle,
              style: const TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w400,
                color: AppColors.mediumGray,
                letterSpacing: -0.3,
              ),
              overflow: TextOverflow.ellipsis,
            ),
            const Spacer(),
            // 아이콘 (SVG에 이미 원형 테두리가 포함되어 있음)
            Align(
              alignment: Alignment.bottomRight,
              child: SvgPicture.asset(
                iconPath,
                width: 60,
                height: 60,
                colorFilter: hasData
                    ? const ColorFilter.mode(
                        AppColors.brandPrimary,
                        BlendMode.srcIn,
                      )
                    : null,
              ),
            ),
          ],
        ),
      ),
    ),
    );
  }

  Widget _buildHealthSignalCard() {
    final l10n = AppLocalizations.of(context);

    return Semantics(
      button: true,
      label: l10n.home_todayHealthSignal,
      child: PressableScale(
      onTap: () {
        AnalyticsService.instance.logBhiViewed(_activePet?.id ?? '');
        context.pushNamed(
          RouteNames.bhiDetail,
          extra: _bhiResult,
        );
      },
      child: Container(
        constraints: const BoxConstraints(minHeight: 170),
        padding: const EdgeInsets.all(17),
        decoration: BoxDecoration(
          gradient: const LinearGradient(
            begin: Alignment(-0.7, -0.7),
            end: Alignment(0.7, 0.7),
            colors: [
              AppColors.white,
              AppColors.brandLight,
            ],
          ),
          borderRadius: BorderRadius.circular(16),
          border: Border.all(
            color: AppColors.brandPrimary,
            width: 1.5,
          ),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // 헤더
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      l10n.home_todayHealthSignal,
                      style: const TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w600,
                        color: AppColors.nearBlack,
                        letterSpacing: -0.4,
                        height: 26 / 16,
                      ),
                    ),
                    Text(
                      l10n.home_healthSignal,
                      style: const TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w600,
                        color: AppColors.nearBlack,
                        letterSpacing: -0.4,
                        height: 26 / 16,
                      ),
                    ),
                  ],
                ),
                ),
                const Icon(
                  Icons.chevron_right,
                  size: 24,
                  color: AppColors.warmGray,
                ),
              ],
            ),
            const Spacer(),
            // 아이콘 (SVG에 이미 배경 원이 포함되어 있음)
            Align(
              alignment: Alignment.bottomRight,
              child: SvgPicture.asset(
                'assets/images/home_vector/daily_health.svg',
                width: 60,
                height: 60,
              ),
            ),
          ],
        ),
      ),
    ),
    );
  }
}
