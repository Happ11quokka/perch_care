import 'package:flutter_test/flutter_test.dart';

import 'package:perch_care/src/models/hospital.dart';
import 'package:perch_care/src/services/maps/map_links.dart';

Hospital _hospital({String name = '새 병원', String? address, GeoPoint? at}) =>
    Hospital(id: 'h', name: name, address: address, location: at);

void main() {
  test('좌표를 알면 그곳까지의 길찾기를 연다', () {
    final hospital = _hospital(at: const GeoPoint(37.5, 126.9));
    expect(
      '${MapLinks.app(MapApp.kakao, hospital)}',
      'kakaomap://route?ep=37.5,126.9&by=car',
    );
    final naver = MapLinks.app(MapApp.naver, hospital);
    expect('$naver', startsWith('nmap://route/car?dlat=37.5&dlng=126.9'));
    expect(naver.queryParameters['dname'], '새 병원');
    expect(naver.queryParameters['appname'], isNotEmpty);
  });

  test('좌표를 모르면 이름과 주소로 검색한다', () {
    final hospital = _hospital(address: '서울 강남구 논현로 12-3 새빌딩 2층');
    const query = '새 병원 서울 강남구 논현로 12-3';
    expect(MapLinks.app(MapApp.kakao, hospital).queryParameters['q'], query);
    expect(
      MapLinks.app(MapApp.naver, hospital).queryParameters['query'],
      query,
    );
    for (final app in MapApp.values) {
      final web = MapLinks.web(app, hospital);
      expect(web.pathSegments.last, query);
      expect('$web', isNot(contains('+')));
    }
  });

  test('검색할 말은 번지까지만 쓰고, 주소가 없으면 이름만 쓴다', () {
    String search(String? address) =>
        MapLinks.searchText(_hospital(address: address));
    expect(search('부산 해운대구 우동 1234 1층'), '새 병원 부산 해운대구 우동 1234');
    expect(search('경기 수원시'), '새 병원 경기 수원시');
    expect(search(null), '새 병원');
  });

  test('이름의 쉼표가 웹 길찾기의 좌표를 밀어내지 않는다', () {
    final web = MapLinks.web(
      MapApp.kakao,
      _hospital(name: '새,병원', at: const GeoPoint(37.5, 126.9)),
    );
    expect(web.pathSegments.last, '새 병원,37.5,126.9');
  });
}
