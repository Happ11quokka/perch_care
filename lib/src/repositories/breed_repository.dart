import '../models/breed_standard.dart';
import '../services/breed/breed_service.dart';

/// 품종 목록.
abstract class BreedRepository {
  /// 지금 앱 언어의 품종 목록. 불러오지 못하면 예외를 던진다.
  Future<List<BreedStandard>> getBreeds();
}

class BreedRepositoryImpl implements BreedRepository {
  @override
  Future<List<BreedStandard>> getBreeds() => BreedService.instance.loadBreeds();
}
