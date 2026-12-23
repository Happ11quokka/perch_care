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
