/// 휴대폰이 가까이 있는 쉼터와 직접 이야기하는 길.
///
/// 실제 연결 방식(블루투스, 와이파이)은 아직 정하지 않았다. 정해지면 이것을 구현해
/// `shelterLinkProvider`만 바꾼다. 화면과 ViewModel은 여기에 적힌 것만 안다.
/// 지금은 `VirtualShelter`가 구현한다.
abstract class ShelterLink {
  /// 쉼터가 집 와이파이로 직접 기록을 보내면 true. false면 와이파이 단계를 건너뛰고
  /// [NearbyShelter]의 와이파이 함수를 부르지 않는다.
  bool get usesWifi;

  /// 연결을 기다리는 가까운 쉼터를 찾는다. 없으면 빈 목록이다.
  Future<List<NearbyShelter>> scan();
}

/// 가까이 있는 쉼터 하나. 연결은 처음 이야기할 때 맺고 [close]에서 끊는다.
abstract class NearbyShelter {
  String get serial;

  /// 서버가 낸 [challenge]를 공장에서 넣은 키로 푼다. 기기가 정말 곁에 있다는 증명이다.
  /// 키는 기기 밖으로 나오지 않는다.
  Future<String> prove(String challenge);

  /// 측정을 보낼 때 쓸 토큰을 기기에 저장한다. [claimId]가 전과 다르면 주인이 바뀐
  /// 것이므로 기기는 보내지 못한 측정을 모두 버린다.
  Future<void> register({required String token, required String claimId});

  /// 기기에게 보이는 와이파이.
  Future<List<WifiNetwork>> scanWifi();

  /// 기기를 와이파이에 연결한다. [password]는 기기에만 전하고 어디에도 남기지 않는다.
  /// 비밀번호가 틀리면 [WifiPasswordException]. 예외에 비밀번호를 담지 않는다.
  Future<void> joinWifi(String network, String password);

  /// 빈 쉼터의 무게를 0으로 맞추고, 맞춘 뒤 읽은 무게(g)를 돌려준다. 안에 무언가 있으면
  /// [ShelterNotEmptyException].
  Future<double> setZero();

  Future<void> close();
}

class WifiNetwork {
  const WifiNetwork(this.name, {this.supported = true});

  final String name;

  /// 쉼터가 연결할 수 있는 와이파이인지. 5GHz만 쓰는 곳은 false다.
  final bool supported;
}

class WifiPasswordException implements Exception {
  const WifiPasswordException();
}

class ShelterNotEmptyException implements Exception {
  const ShelterNotEmptyException();
}
