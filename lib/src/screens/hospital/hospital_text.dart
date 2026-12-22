import 'package:intl/intl.dart';

import '../../../l10n/app_localizations.dart';
import '../../models/hospital.dart';
import '../../view_models/hospital/hospital_search_view_model.dart';

/// 병원 화면의 글. 모르는 것은 모른다고 적는다.
extension HospitalText on AppLocalizations {
  String hospitalRegionName(HospitalRegion? region) =>
      region == null ? hospital_regionAll : hospital_region(region.name);

  /// 내 위치를 모르면 null, 병원의 위치를 모르면 "거리 모름".
  String? hospitalDistance(HospitalSearchState state, Hospital hospital) {
    final position = state.position;
    if (position == null) return null;
    final meters = state.metersTo(hospital);
    if (meters == null) return hospital_distanceUnknown;
    if (position.approximate) {
      return meters < 1000
          ? hospital_distanceUnder
          : hospital_distanceAbout(
              hospital_distanceKm('${(meters / 1000).round()}'),
            );
    }
    if (meters < 950) {
      final rounded = (meters / 100).ceil() * 100;
      return hospital_distanceMeters('$rounded');
    }
    final km = meters / 1000;
    return hospital_distanceKm(km.toStringAsFixed(km < 9.95 ? 1 : 0));
  }

  String hospitalState(HospitalOpenState state) => switch (state) {
        HospitalOpenState.open => hospital_open,
        HospitalOpenState.onBreak => hospital_onBreak,
        HospitalOpenState.closed => hospital_closed,
        HospitalOpenState.unknown => hospital_hoursUnknown,
      };

  /// 급할 때의 진료 상태. 병원이 문을 연 것과 새를 보는 것을 구분한다.
  String hospitalEmergencyStatus(HospitalStatus status, DateTime now) =>
      status.state == HospitalOpenState.open && !status.birdHours
          ? hospital_hospitalOpenOnly
          : hospitalStatus(status, now);

  /// 목록을 언제 받았는지. 알 수 없으면 null.
  String? hospitalListAge(HospitalSearchState state) {
    final receivedAt = state.directory.receivedAt?.toLocal();
    if (receivedAt == null) return null;
    final time = DateFormat.MMMd(localeName).add_jm().format(receivedAt);
    return switch (state.freshness) {
      HospitalListFreshness.current => hospital_listFrom(time),
      HospitalListFreshness.refreshing => hospital_listRefreshing(time),
      HospitalListFreshness.outdated => hospital_listOutdated(time),
    };
  }

  /// "진료 종료 · 내일 오전 9:00부터"
  String hospitalStatus(HospitalStatus status, DateTime now) {
    final opens = status.nextOpenAt;
    return [
      hospitalState(status.state),
      if (opens != null) hospital_opensAt(_when(opens, now)),
    ].join(' · ');
  }

  String _when(DateTime instant, DateTime now) {
    final at = HospitalStatus.hospitalClock(instant);
    final today = HospitalStatus.hospitalClock(now);
    final days = DateTime.utc(at.year, at.month, at.day)
        .difference(DateTime.utc(today.year, today.month, today.day))
        .inDays;
    final time = DateFormat.jm(localeName).format(at);
    return switch (days) {
      0 => time,
      1 => hospital_tomorrowAt(time),
      _ => '${DateFormat.MMMEd(localeName).format(at)} $time',
    };
  }

  /// "오전 9:00 – 오후 6:00"
  String hospitalHours(HospitalDayHours day) {
    if (day.closed) return hospital_closedToday;
    if (day.allDay) return hospital_allDay;
    final close = _clock(day.close!);
    return hospital_range(
      _clock(day.open!),
      day.closesNextDay ? hospital_nextDay(close) : close,
    );
  }

  String? hospitalBreaks(HospitalDayHours day) => day.breaks.isEmpty
      ? null
      : hospital_breakRange([
          for (final b in day.breaks)
            hospital_range(_clock(b.start), _clock(b.end)),
        ].join(', '));

  String _clock(String time) {
    if (time == '24:00') return hospital_midnight;
    final [hour, minute] = time.split(':').map(int.parse).toList();
    return DateFormat.jm(localeName).format(DateTime.utc(2000, 1, 1, hour, minute));
  }

  /// 밤에 새를 보는지. 볼 것처럼 보이지도 않고 아는 것도 없으면 null.
  String? hospitalNightCare(Hospital hospital, DateTime now) {
    if (hospital.nightBirdCareVerifiedOn case final verifiedOn?
        when hospital.nightBirdCareValidUntil != null) {
      final date = DateFormat.yMMMd(localeName).format(verifiedOn);
      return hospital.nightCareConfirmedAt(now)
          ? hospital_nightConfirmedOn(date)
          : hospital_nightOutdated(date);
    }
    if (hospital.nightBirdCare == false) return hospital_nightNo;
    return hospital.looksOpenAtNight ? hospital_nightUnknown : null;
  }
}
