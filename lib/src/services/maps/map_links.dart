import '../../models/hospital.dart';

enum MapApp {
  kakao('kakaomap'),
  naver('nmap');

  const MapApp(this.scheme);

  /// iOS `LSApplicationQueriesSchemes`에도 있어야 설치 여부를 알 수 있다.
  /// 안드로이드는 매니페스트의 `queries`에 패키지 이름으로 적는다.
  final String scheme;
}

/// 길찾기 링크. 출발지는 넣지 않는다. 지도 앱이 지금 위치를 쓴다.
///
/// - 카카오맵: https://apis.map.kakao.com/ios_v2/docs/getting-started/urlscheme/
/// - 카카오맵 웹: https://apis.map.kakao.com/web/guide/#routeurl
/// - 네이버 지도: https://guide.ncloud-docs.com/docs/application-maps-url-scheme-vpc
class MapLinks {
  const MapLinks._();

  /// 네이버 지도가 요구하는 부르는 앱의 이름.
  static const _appName = 'com.perch.perch_care';

  static Uri app(MapApp app, Hospital hospital) {
    final to = hospital.location;
    final name = _encode(hospital.name);
    final query = _encode(searchText(hospital));
    return Uri.parse(
      switch (app) {
        MapApp.kakao when to != null =>
          'kakaomap://route?ep=${to.latitude},${to.longitude}&by=car',
        MapApp.kakao => 'kakaomap://search?q=$query',
        MapApp.naver when to != null =>
          'nmap://route/car?dlat=${to.latitude}&dlng=${to.longitude}'
              '&dname=$name&appname=$_appName',
        MapApp.naver => 'nmap://search?query=$query&appname=$_appName',
      },
    );
  }

  static Uri web(MapApp app, Hospital hospital) {
    final to = hospital.location;
    final query = _encode(searchText(hospital));
    return Uri.parse(
      switch (app) {
        MapApp.kakao when to != null =>
          // 쉼표가 값을 나누므로 이름에서는 뺀다.
          'https://map.kakao.com/link/to/'
              '${_encode(hospital.name.replaceAll(',', ' '))},'
              '${to.latitude},${to.longitude}',
        MapApp.kakao => 'https://map.kakao.com/link/search/$query',
        // 네이버 지도 웹은 공개된 길찾기 주소가 없어 검색 결과를 연다.
        MapApp.naver => 'https://map.naver.com/p/search/$query',
      },
    );
  }

  /// 좌표를 모를 때 찾을 말. 건물 이름과 층은 검색을 방해해서 번지까지만 쓴다.
  static String searchText(Hospital hospital) {
    final address = hospital.address ?? '';
    final short =
        RegExp(r'^.*?(동|가|리|로|길)\s*\d+(-\d+)?(?=\s|$)').stringMatch(address);
    return '${hospital.name} ${short ?? address}'.trim();
  }

  // `+`가 아니라 `%20`으로 띄어쓰기를 적는다. 지도 앱은 `+`를 글자로 읽는다.
  static String _encode(String text) => Uri.encodeComponent(text);
}
