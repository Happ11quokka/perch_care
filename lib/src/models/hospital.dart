import 'dart:math' as math;

import 'package:flutter/foundation.dart';

/// 위도와 경도.
class GeoPoint {
  const GeoPoint(this.latitude, this.longitude);

  final double latitude;
  final double longitude;

  /// 두 점 사이의 직선거리(m).
  double metersTo(GeoPoint other) {
    const earthRadius = 6371000.0;
    double rad(double degrees) => degrees * math.pi / 180;
    final dLat = rad(other.latitude - latitude);
    final dLng = rad(other.longitude - longitude);
    final a =
        math.pow(math.sin(dLat / 2), 2) +
        math.cos(rad(latitude)) *
            math.cos(rad(other.latitude)) *
            math.pow(math.sin(dLng / 2), 2);
    return 2 * earthRadius * math.asin(math.min(1, math.sqrt(a)));
  }
}

/// 지도에 보일 네모난 범위.
@immutable
class GeoBounds {
  const GeoBounds(this.southWest, this.northEast);

  /// [points]가 모두 들어가는 범위. 한 점이나 가까운 점들이어도 [minSpan]도보다 좁아지지 않는다.
  factory GeoBounds.around(List<GeoPoint> points, {required double minSpan}) {
    (double, double) range(Iterable<double> values) {
      final low = values.reduce(math.min), high = values.reduce(math.max);
      final spare = math.max(0.0, minSpan - (high - low)) / 2;
      return (low - spare, high + spare);
    }

    final (south, north) = range(points.map((p) => p.latitude));
    final (west, east) = range(points.map((p) => p.longitude));
    return GeoBounds(GeoPoint(south, west), GeoPoint(north, east));
  }

  static const korea = GeoBounds(GeoPoint(33.0, 124.5), GeoPoint(38.7, 131.95));

  final GeoPoint southWest;
  final GeoPoint northEast;

  bool contains(GeoPoint p) =>
      p.latitude >= southWest.latitude &&
      p.latitude <= northEast.latitude &&
      p.longitude >= southWest.longitude &&
      p.longitude <= northEast.longitude;
}

/// 병원 목록을 나누는 큰 지역. 한꺼번에 하나만 본다.
enum HospitalArea {
  korea(Duration(hours: 9)),

  /// 중국 본토, 홍콩, 대만. 병원에 확인을 마친 곳만 보여 준다. 좌표는 모른다.
  chinese(Duration(hours: 8));

  const HospitalArea(this.zone);

  /// UTC와의 차이. 모두 서머타임이 없다.
  final Duration zone;

  /// 그곳의 벽시계로 옮긴 시각. 화면에 적거나 날짜를 비교할 때만 쓴다.
  DateTime clock(DateTime instant) => instant.toUtc().add(zone);

  DateTime midnightAfter(DateTime instant) {
    final local = clock(instant);
    return DateTime.utc(local.year, local.month, local.day + 1).subtract(zone);
  }
}

/// 서버가 쓰는 지역 코드(이름이 곧 코드다). 중국어권은 도시로 나눈다.
enum HospitalRegion {
  seoul(GeoPoint(37.55, 126.99)),
  gyeonggi(GeoPoint(37.40, 127.20)),
  incheon(GeoPoint(37.47, 126.65)),
  gangwon(GeoPoint(37.75, 128.20)),
  chungbuk(GeoPoint(36.75, 127.75)),
  chungnam(GeoPoint(36.55, 126.85)),
  daejeon(GeoPoint(36.35, 127.39)),
  sejong(GeoPoint(36.56, 127.26)),
  jeonbuk(GeoPoint(35.72, 127.15)),
  jeonnam(GeoPoint(34.95, 126.95)),
  gwangju(GeoPoint(35.16, 126.85)),
  gyeongbuk(GeoPoint(36.35, 128.75)),
  gyeongnam(GeoPoint(35.35, 128.25)),
  daegu(GeoPoint(35.87, 128.60)),
  ulsan(GeoPoint(35.55, 129.26)),
  busan(GeoPoint(35.18, 129.05)),
  jeju(GeoPoint(33.39, 126.55)),
  beijing(GeoPoint(39.90, 116.40), '北京'),
  tianjin(GeoPoint(39.12, 117.20), '天津'),
  shenyang(GeoPoint(41.80, 123.43), '沈阳'),
  zhengzhou(GeoPoint(34.75, 113.65), '郑州'),
  nanjing(GeoPoint(32.06, 118.78), '南京'),
  suzhou(GeoPoint(31.30, 120.60), '苏州'),
  shanghai(GeoPoint(31.23, 121.47), '上海'),
  hangzhou(GeoPoint(30.27, 120.16), '杭州'),
  wuhan(GeoPoint(30.59, 114.30), '武汉'),
  chengdu(GeoPoint(30.67, 104.07), '成都'),
  guangzhou(GeoPoint(23.13, 113.26), '广州'),
  dongguan(GeoPoint(23.02, 113.75), '东莞'),
  hongkong(GeoPoint(22.32, 114.17), '香港'),
  taipei(GeoPoint(25.04, 121.56), '台北');

  const HospitalRegion(this.center, [this.localName]);

  /// 지역의 대략 가운데. 가까운 지역을 고르는 데만 쓴다. 병원 거리에는 쓰지 않는다.
  final GeoPoint center;

  /// 지도 앱에서 찾을 도시 이름. 한국 지역은 null이다.
  final String? localName;

  HospitalArea get area =>
      localName == null ? HospitalArea.korea : HospitalArea.chinese;
}

enum HospitalOpenState { open, onBreak, closed, unknown }

/// 하루의 진료 시간. 시각은 `09:00` 꼴이다. [close]가 [open]보다 이르면 다음 날
/// 새벽이고 `24:00`은 자정이다.
class HospitalDayHours {
  const HospitalDayHours({this.open, this.close, this.breaks = const []});

  factory HospitalDayHours.fromJson(Map<String, dynamic> json) =>
      HospitalDayHours(
        open: json['open'] as String?,
        close: json['close'] as String?,
        breaks: [
          for (final b in (json['breaks'] as List?) ?? const [])
            (start: b['start'] as String, end: b['end'] as String),
        ],
      );

  /// 둘 다 null이면 휴진이다.
  final String? open;
  final String? close;
  final List<({String start, String end})> breaks;

  bool get closed => open == null || close == null;
  bool get allDay => open == '00:00' && close == '24:00';
  bool get closesNextDay =>
      !closed && close != '24:00' && close!.compareTo(open!) < 0;
}

/// 서버가 병원 시간대로 계산한 지금의 진료 상태.
class HospitalStatus {
  const HospitalStatus({
    required this.state,
    this.birdHours = false,
    this.today,
    this.isHoliday = false,
    this.nextOpenAt,
    this.validUntil,
    this.area = HospitalArea.korea,
  });

  factory HospitalStatus.fromJson(
    Map<String, dynamic> json, {
    required DateTime receivedAt,
    HospitalArea area = HospitalArea.korea,
  }) {
    DateTime? instant(String key) =>
        json[key] == null ? null : DateTime.parse(json[key] as String);
    final today = json['today'] as Map<String, dynamic>?;
    final change = instant('next_change_at');
    final midnight = area.midnightAfter(receivedAt);
    return HospitalStatus(
      state: switch (json['state']) {
        'open' => HospitalOpenState.open,
        'break' => HospitalOpenState.onBreak,
        'closed' => HospitalOpenState.closed,
        _ => HospitalOpenState.unknown,
      },
      birdHours: json['basis'] == 'bird',
      today: today == null ? null : HospitalDayHours.fromJson(today),
      isHoliday: json['today_holiday'] != null,
      nextOpenAt: instant('next_open_at'),
      validUntil:
          change != null && change.isBefore(midnight) ? change : midnight,
      area: area,
    );
  }

  static const unknown = HospitalStatus(state: HospitalOpenState.unknown);

  final HospitalOpenState state;

  /// 새를 보는 시간으로 계산했으면 true, 병원 전체 시간이면 false.
  final bool birdHours;

  /// null이면 오늘 시간을 모른다.
  final HospitalDayHours? today;
  final bool isHoliday;
  final DateTime? nextOpenAt;

  /// 이 시각이 지나면 다시 받아야 한다.
  final DateTime? validUntil;

  /// 진료 시간의 시간대.
  final HospitalArea area;

  /// [now]에 믿을 수 있는 상태. 새로 받지 못한 채 시간이 지났으면 모름이다.
  HospitalStatus at(DateTime now) =>
      validUntil == null || now.isBefore(validUntil!) ? this : unknown;
}

/// 전화로 확인한 새 진료의 당일 방문 방법.
enum HospitalVisitPolicy {
  /// 예약 없이 받는다.
  walkIn,

  /// 그날 전화하면 받아 준다.
  sameDayCall,

  /// 미리 예약해야 한다.
  reservation,
}

class Hospital {
  const Hospital({
    required this.id,
    required this.name,
    this.region,
    this.address,
    this.addressComplete = false,
    this.location,
    this.phone,
    this.phoneConfirmed = false,
    this.status = HospitalStatus.unknown,
    this.hoursText,
    this.open24h = false,
    this.nightBirdCare,
    this.nightBirdCareVerifiedOn,
    this.nightBirdCareValidUntil,
    this.visitPolicy,
    this.phoneConsult,
    this.confirmed = false,
    this.verifiedOn,
    this.verifiedUntil,
  });

  factory Hospital.fromJson(
    Map<String, dynamic> json, {
    required DateTime receivedAt,
  }) {
    DateTime? day(String key) =>
        json[key] == null ? null : DateTime.parse(json[key] as String);
    final latitude = json['latitude'] as num?;
    final longitude = json['longitude'] as num?;
    final region = HospitalRegion.values.asNameMap()[json['region']];
    return Hospital(
      id: json['id'] as String,
      name: json['name'] as String,
      region: region,
      address: json['address'] as String?,
      addressComplete: json['address_complete'] as bool,
      location: latitude == null || longitude == null
          ? null
          : GeoPoint(latitude.toDouble(), longitude.toDouble()),
      phone: json['phone'] as String?,
      phoneConfirmed: json['phone_confirmed'] == true,
      status: HospitalStatus.fromJson(
        json['status'] as Map<String, dynamic>,
        receivedAt: receivedAt,
        area: region?.area ?? HospitalArea.korea,
      ),
      hoursText: json['hours_text'] as String?,
      open24h: json['open_24h'] == true,
      nightBirdCare: switch (json['night_bird_care']) {
        'yes' => true,
        'no' => false,
        _ => null,
      },
      nightBirdCareVerifiedOn: day('night_bird_care_verified_on'),
      nightBirdCareValidUntil: day('night_bird_care_valid_until'),
      // 휴대폰에 저장된 옛 목록에는 이 두 항목이 없다.
      visitPolicy: switch (json['visit_policy']) {
        'walk_in' => HospitalVisitPolicy.walkIn,
        'same_day_call' => HospitalVisitPolicy.sameDayCall,
        'reservation' => HospitalVisitPolicy.reservation,
        _ => null,
      },
      phoneConsult: switch (json['phone_consult']) {
        'yes' => true,
        'no' => false,
        _ => null,
      },
      confirmed: json['verification_status'] == 'confirmed',
      verifiedOn: day('verified_on'),
      verifiedUntil: day('verified_until'),
    );
  }

  final String id;

  /// 그곳 말로 적은 이름과 주소. 번역하지 않는다.
  final String name;
  final HospitalRegion? region;
  final String? address;

  /// 지역을 모르는 병원은 한국 목록에만 있다.
  HospitalArea get area => region?.area ?? HospitalArea.korea;

  /// 번지나 건물 번호까지 있다. 아니면 시 이름뿐이거나 주소가 없다.
  final bool addressComplete;

  /// 모르면 null. 이때는 거리도 모른다.
  final GeoPoint? location;

  final String? phone;

  /// false면 공공 자료에서 옮긴 번호라 다를 수 있다.
  final bool phoneConfirmed;
  final HospitalStatus status;

  /// 병원이 적어 둔 진료 시간(그곳 말).
  final String? hoursText;

  /// 병원 운영일 뿐이다. 밤에 새를 보는지는 [nightCareConfirmedAt]으로만 안다.
  final bool open24h;

  /// 밤에 새를 보는지. 모르면 null.
  final bool? nightBirdCare;
  final DateTime? nightBirdCareVerifiedOn;

  /// 확인을 믿는 마지막 날(병원 날짜). 전화로 확인하지 않았으면 null.
  final DateTime? nightBirdCareValidUntil;

  /// 모르면 null. 오래됐는지는 [visitPolicyAt]으로 본다.
  final HospitalVisitPolicy? visitPolicy;

  /// 진료 전에 전화로 새의 상태를 물어볼 수 있는지. 모르면 null.
  final bool? phoneConsult;

  /// 운영자가 병원에 확인한 적이 있다. 아니면 "확인 예정"이다. 지금도 믿을 수 있는지는
  /// [confirmationOutdatedAt]으로 본다.
  final bool confirmed;
  final DateTime? verifiedOn;

  /// 확인을 믿는 마지막 날(병원 날짜).
  final DateTime? verifiedUntil;

  /// 확인한 지 오래됐다. 새 진료, 전화번호, 시간을 확인된 것으로 보여 주지 않는다.
  /// 기간은 서버가 정한다.
  bool confirmationOutdatedAt(DateTime now) =>
      confirmed && !_isThrough(verifiedUntil, now);

  bool _isThrough(DateTime? day, DateTime now) =>
      day != null &&
      area.clock(now)
          .isBefore(DateTime.utc(day.year, day.month, day.day + 1));

  /// 전화로 확인했고 그 확인이 오래되지 않은 야간 조류 진료. 서버의 응급 필터와 같은
  /// 조건이다. 기간은 서버가 정한다.
  bool nightCareConfirmedAt(DateTime now) =>
      nightBirdCare == true &&
      confirmed &&
      _isThrough(nightBirdCareValidUntil, now);

  bool _confirmedAt(DateTime now) =>
      confirmed && !confirmationOutdatedAt(now);

  /// 믿을 수 있는 당일 방문 방법. 확인한 지 오래됐으면 모름(null)이다.
  HospitalVisitPolicy? visitPolicyAt(DateTime now) =>
      _confirmedAt(now) ? visitPolicy : null;

  /// 믿을 수 있는 전화 상담 여부. 확인한 지 오래됐으면 모름(null)이다.
  bool? phoneConsultAt(DateTime now) => _confirmedAt(now) ? phoneConsult : null;

  /// 오늘 새를 볼 시간이 남았는지. 시간을 모르면 null.
  bool? seesBirdsLaterTodayAt(DateTime now) {
    final status = birdStatusAt(now);
    return switch (status.state) {
      HospitalOpenState.open || HospitalOpenState.onBreak => true,
      HospitalOpenState.unknown => null,
      HospitalOpenState.closed => switch (status.nextOpenAt) {
          final next? => next.isBefore(area.midnightAfter(now)),
          null => status.today == null ? null : false,
        },
    };
  }

  /// 오늘 가도 되는지. 예약 없이 또는 당일 전화로 받는다고 확인했고 오늘 진료 시간이
  /// 남았으면 true, 예약해야 하거나 오늘 진료가 끝났으면 false, 모르면 null.
  bool? sameDayVisitAt(DateTime now) {
    final today = seesBirdsLaterTodayAt(now);
    return switch (visitPolicyAt(now)) {
      _ when today == false => false,
      HospitalVisitPolicy.reservation => false,
      null => null,
      _ => today,
    };
  }

  /// 지금 새를 보는지. 밤에도 새를 본다고 확인한 병원은 새를 보는 시간으로만 판단한다.
  /// 그 시간을 모르면 병원 전체 시간으로 짐작하지 않고 모름으로 둔다. 확인한 지 오래된
  /// 시간으로도 진료 중이라고 하지 않는다.
  HospitalStatus birdStatusAt(DateTime now) {
    if (confirmationOutdatedAt(now)) return HospitalStatus.unknown;
    final current = status.at(now);
    return current.birdHours || !nightCareConfirmedAt(now)
        ? current
        : HospitalStatus.unknown;
  }

  /// 이름이나 운영 시간 때문에 밤에도 새를 볼 것처럼 보인다.
  bool get looksOpenAtNight => open24h || name.contains('24');
}

/// 목록에 쓴 자료의 출처. 라이선스가 요구하는 표시라 줄이지 않고 보여 준다.
class HospitalAttribution {
  const HospitalAttribution({
    required this.name,
    required this.url,
    required this.license,
    this.licenseUrl,
    this.modified = false,
    this.usedFor = const [],
  });

  factory HospitalAttribution.fromJson(Map<String, dynamic> json) =>
      HospitalAttribution(
        name: json['name'] as String,
        url: json['url'] as String,
        license: json['license'] as String,
        licenseUrl: json['license_url'] as String?,
        modified: json['modified'] as bool,
        usedFor: (json['used_for'] as List).cast<String>(),
      );

  final String name;
  final String url;
  final String license;
  final String? licenseUrl;
  final bool modified;

  /// `list`, `coordinates`, `phone`.
  final List<String> usedFor;
}

/// 병원 전체 목록. 백여 곳이라 한 번에 받고, 지역과 거리는 앱에서 거른다.
class HospitalDirectory {
  const HospitalDirectory({
    required this.hospitals,
    this.attributions = const [],
    this.receivedAt,
  });

  factory HospitalDirectory.fromJson(
    Map<String, dynamic> json, {
    required DateTime receivedAt,
  }) =>
      HospitalDirectory(
        hospitals: [
          for (final h in json['hospitals'] as List)
            Hospital.fromJson(
              h as Map<String, dynamic>,
              receivedAt: receivedAt,
            ),
        ],
        attributions: [
          for (final a in json['attributions'] as List)
            HospitalAttribution.fromJson(a as Map<String, dynamic>),
        ],
        receivedAt: receivedAt,
      );

  /// 이름순.
  final List<Hospital> hospitals;
  final List<HospitalAttribution> attributions;

  /// 서버에서 받은 때.
  final DateTime? receivedAt;
}

/// 틀린 정보의 종류.
enum HospitalReportKind {
  phone('phone'),
  hours('hours'),
  address('address'),
  noBirds('no_birds'),
  closed('closed'),
  other('other');

  const HospitalReportKind(this.code);

  final String code;
}
