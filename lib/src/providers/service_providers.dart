import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:package_info_plus/package_info_plus.dart';
import '../services/breed/breed_service.dart';
import '../services/shelter/shelter_link.dart';
import '../services/shelter/virtual_shelter.dart';
import '../services/storage/local_image_storage_service.dart';

/// Stateless 서비스 DI 래퍼 — 테스트에서 ProviderScope(overrides: [...])로 모킹 가능

final breedServiceProvider = Provider<BreedService>((ref) => BreedService.instance);
final localImageStorageServiceProvider =
    Provider<LocalImageStorageService>((ref) => LocalImageStorageService.instance);

/// 쉼터와 이야기하는 방식. 실제 연결 방식이 정해지면 여기만 바꾼다.
final shelterLinkProvider = Provider<ShelterLink>((ref) => VirtualShelter());

/// 설치된 앱의 버전 (예: 1.2.0).
final appVersionProvider = FutureProvider<String>(
  (ref) async => (await PackageInfo.fromPlatform()).version,
);
