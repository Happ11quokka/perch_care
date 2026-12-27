import 'dart:async';

import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:go_router/go_router.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:google_sign_in/google_sign_in.dart';

import '../../models/pet.dart';
import '../../providers/pet_providers.dart';
import '../../providers/repository_providers.dart';
import '../../services/google/google_services.dart';
import '../../services/api/api_client.dart';
import '../../services/api/token_service.dart';
import '../../services/export/export_file_store.dart';
import '../../services/push/push_notification_service.dart';
import '../../services/storage/local_image_storage_service.dart';
import '../../services/sync/sync_service.dart';
import '../../router/start_location.dart';
import '../../theme/colors.dart';
import '../../theme/durations.dart';
import '../../theme/typography.dart';
import '../../view_models/auth/start_destination.dart';
import '../../view_models/feature_switch/feature_switch_view_model.dart';
import '../../view_models/first_use/first_use_view_model.dart';
import '../../view_models/notification/user_locale_sync.dart';
import '../../view_models/usage_stats/usage_stats_view_model.dart';

/// 스플래시 (Figma O1): 흰 바탕에 로고. 그동안 서비스를 초기화한다.
class SplashScreen extends ConsumerStatefulWidget {
  const SplashScreen({super.key});

  @override
  ConsumerState<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends ConsumerState<SplashScreen>
    with SingleTickerProviderStateMixin {
  late AnimationController _controller;
  late final Animation<double> _logoOpacity;

  bool _animationCompleted = false;
  bool _servicesInitialized = false;
  bool _disposed = false;
  bool _isNavigating = false;
  bool _reducedMotionApplied = false;

  @override
  void initState() {
    super.initState();

    _controller = AnimationController(
      duration: AppDurations.splash,
      vsync: this,
    );

    _logoOpacity = CurvedAnimation(
      parent: _controller,
      curve: const Interval(0, 0.4, curve: AppCurves.enter),
    );

    // 애니메이션 완료 후 플래그 설정
    _controller.addStatusListener(_onAnimationStatus);

    _controller.forward();

    // 서비스 초기화 (애니메이션과 병렬로 실행)
    _initializeServices();
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    // MediaQuery는 initState에서 읽을 수 없어 여기서 1회만 처리(플래그로 중복 방지).
    if (_reducedMotionApplied) return;
    _reducedMotionApplied = true;

    final reduceMotion = MediaQuery.maybeDisableAnimationsOf(context) ?? false;
    if (reduceMotion) {
      // 스플래시 애니메이션을 즉시 완료 상태로 만들어 대기 없이 진입.
      // value=1.0 설정 시 status가 completed로 전환되며 기존 status listener
      // (_onAnimationStatus)가 _animationCompleted 플래그를 세팅 → _tryNavigate 진행.
      _controller.value = 1.0;
    }
  }

  void _onAnimationStatus(AnimationStatus status) {
    if (status == AnimationStatus.completed) {
      _animationCompleted = true;
      _tryNavigate();
    }
  }

  Future<void> _initializeServices() async {
    // 1-3. 독립 서비스 병렬 초기화 (dotenv는 main()에서 이미 로드됨)
    debugPrint('[Splash] 1-3. Parallel initialization...');
    await Future.wait([
      _initTokenService(),
      _initGoogleSignIn(),
      GoogleServices.check(),
      _initLocalImageStorage(),
    ]);

    // 4. API 클라이언트 초기화 (TokenService 의존)
    debugPrint('[Splash] 4. ApiClient initializing...');
    try {
      ApiClient.initialize();
      debugPrint('[Splash] 4. ApiClient initialized');
    } catch (e) {
      debugPrint('[Splash] 4. ApiClient init error: $e');
    }

    // 5. SyncService 큐 로드 (SharedPreferences만 읽음 — 빠름)
    debugPrint('[Splash] 5. SyncService init...');
    try {
      await SyncService.instance.init();
      debugPrint('[Splash] 5. SyncService initialized');
    } catch (e) {
      debugPrint('[Splash] 5. SyncService init error: $e');
    }

    // 지난번에 공유하다 앱이 꺼졌으면 내보낸 파일이 남아 있다.
    unawaited(ExportFileStore.instance.clear());

    // 기능 스위치를 미리 받아 둔다. 기다리지 않는다.
    ref.read(featureSwitchViewModelProvider);
    // 시간대와 언어를 서버에 알린다. 서버가 알림 시각, 날짜, 알림 언어를 정할 때 쓴다.
    ref.read(userLocaleSyncProvider);
    // 동의한 사용자일 때만 이용 통계를 켠다.
    ref.read(usageStatsViewModelProvider);

    // 6. Riverpod provider 사전 로드 — 첫 화면을 바로 그린다.
    // 활성 펫/펫 목록은 서로 독립 요청이므로 병렬 조회 (순차 대비 왕복 1단계 절감).
    // `.future`로 build()의 첫 fetch(서버 → 로컬 캐시 폴백)를 그대로 기다린다.
    // 이전의 `.notifier.refresh()`는 provider 생성 시 build()가 이미 시작한 요청 위에
    // forceRefresh 요청을 한 번 더 겹쳐 콜드 스타트마다 provider당 2회 호출했다(F13).
    if (TokenService.instance.isLoggedIn) {
      try {
        await Future.wait([
          ref.read(activePetProvider.future),
          ref.read(petListProvider.future),
          ref.read(firstUseViewModelProvider.notifier).resume(),
        ]);
        debugPrint('[Splash] Riverpod providers seeded');
      } catch (e) {
        debugPrint('[Splash] Provider seeding error: $e');
      }
    }

    // 백그라운드 동기화용 펫 목록 캡처 — splash dispose 이후에도 안전하게 사용
    final pets = TokenService.instance.isLoggedIn
        ? (ref.read(petListProvider).valueOrNull ?? const <Pet>[])
        : const <Pet>[];
    final conversations = ref.read(consultationRepositoryProvider);

    debugPrint('[Splash] All services initialized, navigating...');
    _servicesInitialized = true;
    _tryNavigate();

    // 오프라인 큐 처리 + 초기 동기화는 백그라운드에서 진행 (splash 블로킹 방지)
    unawaited(_runBackgroundSync(pets));
    // 새를 지우거나 로그아웃하면 휴대폰의 대화도 지워지므로 그 전에 옮긴다.
    unawaited(conversations.bringFromPhone([for (final pet in pets) pet.id]));
  }

  /// 백그라운드 동기화: splash 네비게이션을 블로킹하지 않음
  /// - processQueue: 실패했던 항목 재전송 (네트워크)
  /// - syncLocalRecordsIfNeeded: 펫별 최초 1회 로컬 데이터 마이그레이션
  /// pets는 caller에서 미리 read한 값을 받아 dispose 이후에도 안전
  Future<void> _runBackgroundSync(List<Pet> pets) async {
    try {
      await SyncService.instance.processQueue();
      debugPrint('[Splash/bg] SyncService queue processed');

      for (final pet in pets) {
        await SyncService.instance.syncLocalRecordsIfNeeded(pet.id);
        debugPrint('[Splash/bg] Initial sync done: ${pet.id}');
      }
    } catch (e) {
      debugPrint('[Splash/bg] Background sync error: $e');
    }
  }

  Future<void> _initTokenService() async {
    try {
      await TokenService.instance.init();
      debugPrint('[Splash] TokenService initialized');
    } catch (e) {
      debugPrint('[Splash] TokenService init error: $e');
    }
  }

  Future<void> _initGoogleSignIn() async {
    try {
      await GoogleSignIn.instance.initialize(
        clientId:
            '351000470573-9cu20o306ho5jepgee2b474jnd0ah08b.apps.googleusercontent.com',
        serverClientId:
            '351000470573-ivirja6bvfpqk0rsg1shd048erdk1tv4.apps.googleusercontent.com',
      );
      debugPrint('[Splash] GoogleSignIn initialized');
    } catch (e) {
      debugPrint('[Splash] GoogleSignIn init error: $e');
    }
  }

  Future<void> _initLocalImageStorage() async {
    try {
      await LocalImageStorageService.instance.init();
      debugPrint('[Splash] LocalImageStorageService initialized');
    } catch (e) {
      debugPrint('[Splash] LocalImageStorageService init error: $e');
    }
  }

  void _tryNavigate() {
    // 애니메이션과 서비스 초기화가 모두 완료되면 네비게이션
    if (_animationCompleted &&
        _servicesInitialized &&
        mounted &&
        !_disposed &&
        !_isNavigating) {
      _isNavigating = true;
      _navigateToInitialRoute();
    }
  }

  @override
  void dispose() {
    _disposed = true;
    _controller.removeStatusListener(_onAnimationStatus);
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.surfaceCard,
      body: Center(
        child: FadeTransition(
          opacity: _logoOpacity,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              SvgPicture.asset(
                'assets/images/logo_perch.svg',
                width: 104,
                height: 104,
                excludeFromSemantics: true,
              ),
              const SizedBox(height: 18),
              Text(
                'PERCH',
                style: PerchText.titleM.copyWith(color: AppColors.brandPrimary),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Future<void> _navigateToInitialRoute() async {
    final isLoggedIn = TokenService.instance.isLoggedIn;

    final prefs = await SharedPreferences.getInstance();
    if (!mounted || _disposed) return;
    final targetRoute = startLocation(startDestination(
      isLoggedIn: isLoggedIn,
      hasSeenIntro: prefs.getBool('has_completed_onboarding') ?? false,
      firstUseStep: ref.read(firstUseViewModelProvider),
      hasBird: ref.read(activePetProvider).valueOrNull != null,
    ));

    debugPrint(
      '[Splash] Navigating to: $targetRoute (isLoggedIn: $isLoggedIn)',
    );

    // 알림이 허용돼 있으면 이 기기를 등록한다. 권한은 여기서 묻지 않는다.
    if (isLoggedIn) {
      unawaited(PushNotificationService.instance.initialize());
    }

    context.go(targetRoute);
    debugPrint('[Splash] Navigation called');
  }
}
