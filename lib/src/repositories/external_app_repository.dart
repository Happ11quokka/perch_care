import 'package:url_launcher/url_launcher.dart';

import '../models/hospital.dart';
import '../services/maps/map_links.dart';

/// 전화와 지도처럼 앱 밖에서 열리는 것.
abstract class ExternalAppRepository {
  Future<Set<MapApp>> installedMapApps();

  /// 길찾기를 연다. 앱이 없거나 열리지 않으면 웹으로 연다. 웹도 못 열면 false.
  Future<bool> openDirections(MapApp app, Hospital hospital);

  /// 전화 앱에 번호를 넣어 연다. 전화를 걸 수 없는 기기면 false.
  Future<bool> dial(String phone);

  Future<bool> openWeb(String url);
}

class ExternalAppRepositoryImpl implements ExternalAppRepository {
  @override
  Future<Set<MapApp>> installedMapApps() async => {
        for (final app in MapApp.values)
          if (app.scheme case final scheme?)
            if (await _canOpen(Uri.parse('$scheme://'))) app,
      };

  @override
  Future<bool> openDirections(MapApp app, Hospital hospital) async {
    final link = MapLinks.app(app, hospital);
    if (await _canOpen(link) && await _open(link)) return true;
    return _open(MapLinks.web(app, hospital));
  }

  @override
  Future<bool> dial(String phone) => _open(Uri(scheme: 'tel', path: phone));

  @override
  Future<bool> openWeb(String url) => _open(Uri.parse(url));

  Future<bool> _canOpen(Uri uri) async {
    try {
      return await canLaunchUrl(uri);
    } catch (_) {
      return false;
    }
  }

  Future<bool> _open(Uri uri) async {
    try {
      return await launchUrl(uri, mode: LaunchMode.externalApplication);
    } catch (_) {
      return false;
    }
  }
}
