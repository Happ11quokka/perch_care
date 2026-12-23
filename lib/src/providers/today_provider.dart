import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// 지금 시각. 테스트에서 바꿔 끼운다.
final clockProvider = Provider<DateTime Function()>((ref) => DateTime.now);

/// 기기 현지 날짜(자정). `TodayWatcher`가 자정과 앱 복귀 때 [refresh]를 부른다.
class TodayNotifier extends Notifier<DateTime> {
  @override
  DateTime build() => _read();

  void refresh() => state = _read();

  /// 앱으로 돌아올 때마다 읽으므로 날짜가 바뀐 때만 알린다.
  @override
  bool updateShouldNotify(DateTime previous, DateTime next) => previous != next;

  DateTime _read() => DateUtils.dateOnly(ref.read(clockProvider)());
}

/// 오늘 날짜로 정해지는 것은 `DateTime.now()` 대신 이것을 watch한다.
final todayProvider =
    NotifierProvider<TodayNotifier, DateTime>(TodayNotifier.new);
