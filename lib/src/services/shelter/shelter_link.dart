import '../../models/nearby_shelter.dart';

/// 휴대폰이 가까이 있는 쉼터와 직접 이야기하는 길.
///
/// 실제 연결 방식(블루투스, 와이파이)은 아직 정하지 않았다. 정해지면 이것을 구현해
/// `shelterLinkProvider`만 바꾼다. ViewModel은 `ShelterRepository`로 쓴다.
/// 지금은 `VirtualShelter`가 구현한다.
abstract class ShelterLink {
  /// 쉼터가 집 와이파이로 직접 기록을 보내면 true. false면 와이파이 단계를 건너뛰고
  /// [NearbyShelter]의 와이파이 함수를 부르지 않는다.
  bool get usesWifi;

  /// 연결을 기다리는 가까운 쉼터를 찾는다. 없으면 빈 목록이다.
  Future<List<NearbyShelter>> scan();
}
