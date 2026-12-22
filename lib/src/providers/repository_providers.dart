import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../repositories/ai_quota_repository.dart';
import '../repositories/auth_repository.dart';
import '../repositories/breed_repository.dart';
import '../repositories/calendar_repository.dart';
import '../repositories/chat_repository.dart';
import '../repositories/consultation_repository.dart';
import '../repositories/daily_record_repository.dart';
import '../repositories/external_app_repository.dart';
import '../repositories/feature_switch_repository.dart';
import '../repositories/first_use_repository.dart';
import '../repositories/food_label_repository.dart';
import '../repositories/food_repository.dart';
import '../repositories/friend_repository.dart';
import '../repositories/health_check_repository.dart';
import '../repositories/health_state_repository.dart';
import '../repositories/home_repository.dart';
import '../repositories/hospital_repository.dart';
import '../repositories/location_repository.dart';
import '../repositories/meal_repository.dart';
import '../repositories/notification_repository.dart';
import '../repositories/notification_settings_repository.dart';
import '../repositories/pet_repository.dart';
import '../repositories/record_export_repository.dart';
import '../repositories/registered_food_repository.dart';
import '../repositories/report_share_repository.dart';
import '../repositories/schedule_repository.dart';
import '../repositories/shelter_repository.dart';
import '../repositories/streak_repository.dart';
import '../repositories/water_repository.dart';
import '../repositories/weight_repository.dart';

/// Repository 레이어 DI — ViewModel은 이 provider만 `ref.read()` 하여 데이터 접근.
///
/// 테스트에서는 `ProviderScope(overrides: [petRepositoryProvider.overrideWithValue(FakePetRepository())])`
/// 로 Repository를 교체하여 ViewModel을 단위 테스트할 수 있다.

final petRepositoryProvider = Provider<PetRepository>(
  (ref) => PetRepositoryImpl(),
);

final breedRepositoryProvider = Provider<BreedRepository>(
  (ref) => BreedRepositoryImpl(),
);

final authRepositoryProvider = Provider<AuthRepository>(
  (ref) => AuthRepositoryImpl(),
);

final homeRepositoryProvider = Provider<HomeRepository>(
  (ref) => HomeRepositoryImpl(),
);

final weightRepositoryProvider = Provider<WeightRepository>(
  (ref) => WeightRepositoryImpl(),
);

final foodRepositoryProvider = Provider<FoodRepository>(
  (ref) => FoodRepositoryImpl(),
);

final foodLabelRepositoryProvider = Provider<FoodLabelRepository>(
  (ref) => FoodLabelRepositoryImpl(),
);

final registeredFoodRepositoryProvider = Provider<RegisteredFoodRepository>(
  (ref) => RegisteredFoodRepositoryImpl(),
);

final mealRepositoryProvider = Provider<MealRepository>(
  (ref) => MealRepositoryImpl(),
);

final streakRepositoryProvider = Provider<StreakRepository>(
  (ref) => StreakRepositoryImpl(),
);

final recordExportRepositoryProvider = Provider<RecordExportRepository>(
  (ref) => RecordExportRepositoryImpl(),
);

final waterRepositoryProvider = Provider<WaterRepository>(
  (ref) => WaterRepositoryImpl(),
);

final scheduleRepositoryProvider = Provider<ScheduleRepository>(
  (ref) => ScheduleRepositoryImpl(),
);

final dailyRecordRepositoryProvider = Provider<DailyRecordRepository>(
  (ref) => DailyRecordRepositoryImpl(),
);

final calendarRepositoryProvider = Provider<CalendarRepository>(
  (ref) => CalendarRepositoryImpl(),
);

final notificationRepositoryProvider = Provider<NotificationRepository>(
  (ref) => NotificationRepositoryImpl(),
);

final reportShareRepositoryProvider = Provider<ReportShareRepository>(
  (ref) => ReportShareRepositoryImpl(),
);

final healthCheckRepositoryProvider = Provider<HealthCheckRepository>(
  (ref) => HealthCheckRepositoryImpl(),
);

final healthStateRepositoryProvider = Provider<HealthStateRepository>(
  (ref) => HealthStateRepositoryImpl(),
);

final chatRepositoryProvider = Provider<ChatRepository>(
  (ref) => ChatRepositoryImpl(),
);

final consultationRepositoryProvider = Provider<ConsultationRepository>(
  (ref) => ConsultationRepositoryImpl(),
);

final aiQuotaRepositoryProvider = Provider<AiQuotaRepository>(
  (ref) => AiQuotaRepositoryImpl(),
);

final featureSwitchRepositoryProvider = Provider<FeatureSwitchRepository>(
  (ref) => FeatureSwitchRepositoryImpl(),
);

final firstUseRepositoryProvider = Provider<FirstUseRepository>(
  (ref) => FirstUseRepositoryImpl(),
);

final notificationSettingsRepositoryProvider =
    Provider<NotificationSettingsRepository>(
  (ref) => NotificationSettingsRepositoryImpl(),
);

final shelterRepositoryProvider = Provider<ShelterRepository>(
  (ref) => ShelterRepositoryImpl(),
);

final friendRepositoryProvider = Provider<FriendRepository>(
  (ref) => FriendRepositoryImpl(),
);

final hospitalRepositoryProvider = Provider<HospitalRepository>(
  (ref) => HospitalRepositoryImpl(),
);

final locationRepositoryProvider = Provider<LocationRepository>(
  (ref) => LocationRepositoryImpl(),
);

final externalAppRepositoryProvider = Provider<ExternalAppRepository>(
  (ref) => ExternalAppRepositoryImpl(),
);
