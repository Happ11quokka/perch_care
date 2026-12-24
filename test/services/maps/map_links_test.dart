import 'package:flutter/foundation.dart';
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
    for (final app in MapApp.of(HospitalArea.korea)) {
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

  group('중국어권', () {
    tearDown(() => debugDefaultTargetPlatformOverride = null);

    const chengdu = Hospital(
      id: 'h',
      name: '成都潘达动物医院',
      region: HospitalRegion.chengdu,
      address: '成都市成华区前锋街1号附34、35、36号',
    );
    const hongkong = Hospital(
      id: 'h',
      name: '大圍珍禽異獸及寵物醫院',
      region: HospitalRegion.hongkong,
    );

    test('이름과 도시로 찾고, 이름에 도시가 있으면 되풀이하지 않는다', () {
      expect(MapLinks.searchText(chengdu), '成都潘达动物医院');
      expect(MapLinks.searchText(hongkong), '香港 大圍珍禽異獸及寵物醫院');
      final web = MapLinks.web(MapApp.amap, hongkong).queryParameters;
      expect((web['keyword'], web['city']), ('香港 大圍珍禽異獸及寵物醫院', '香港'));
      final baidu = MapLinks.web(MapApp.baidu, chengdu).queryParameters;
      expect((baidu['query'], baidu['region']), ('成都潘达动物医院', '成都'));
    });

    test('기기에 맞는 지도와 주소를 쓴다', () {
      debugDefaultTargetPlatformOverride = TargetPlatform.iOS;
      expect(
        MapApp.of(HospitalArea.chinese),
        [MapApp.amap, MapApp.baidu, MapApp.apple],
      );
      final ios = MapLinks.app(MapApp.amap, chengdu);
      expect((ios.scheme, ios.host), ('iosamap', 'poi'));
      expect(ios.queryParameters['name'], '成都潘达动物医院');
      expect(ios.scheme, MapApp.amap.scheme);

      debugDefaultTargetPlatformOverride = TargetPlatform.android;
      expect(MapApp.of(HospitalArea.chinese), [MapApp.amap, MapApp.baidu]);
      final android = MapLinks.app(MapApp.amap, chengdu);
      expect((android.scheme, android.host), ('androidamap', 'poi'));
      expect(android.queryParameters['keywords'], '成都潘达动物医院');
      final baidu = MapLinks.app(MapApp.baidu, chengdu);
      expect(baidu.scheme, MapApp.baidu.scheme);
      expect(baidu.queryParameters['src'], startsWith('andr.'));
    });
  });

  test('이름의 쉼표가 웹 길찾기의 좌표를 밀어내지 않는다', () {
    final web = MapLinks.web(
      MapApp.kakao,
      _hospital(name: '새,병원', at: const GeoPoint(37.5, 126.9)),
    );
    expect(web.pathSegments.last, '새 병원,37.5,126.9');
  });
}
