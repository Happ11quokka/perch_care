import 'dart:convert';

import 'sync_service.dart';

/// 기기에 두는 서버 목록에 아직 서버가 모르는 저장, 수정, 삭제를 얹는 방법.
class LocalChanges<T> {
  const LocalChanges({
    required this.idOf,
    required this.toJson,
    required this.apply,
  });

  /// null이면 서버의 것을 그대로 쓴다.
  final String? Function(T) idOf;
  final Map<String, dynamic> Function(T) toJson;

  /// 큐의 항목 하나를 [current]에 반영한다. 지웠으면 null을 돌려준다.
  final T? Function(T? current, SyncItem item) apply;

  /// 방금 받은 [server] 목록을 고친다.
  ///
  /// [before]와 [unsentBefore]는 요청하기 전, [now]와 [unsentNow]는 답이 온 뒤의 기기 목록과
  /// 큐다. 받아 오는 동안 바꾸고 전송까지 끝난 것은 큐에 없어서 기기 목록이 달라졌는지 본다.
  List<T> over(
    List<T> server, {
    required List<T> before,
    required List<T> now,
    required List<SyncItem> unsentBefore,
    required List<SyncItem> unsentNow,
  }) {
    final received = _byId(server);
    final was = _byId(before);
    final here = _byId(now);
    final queued = {for (final i in unsentBefore) i.entityId: i};
    final stillQueued = {for (final i in unsentNow) i.entityId: i};

    T? resolve(String id) {
      final base = received[id] ?? here[id];
      if (stillQueued[id] case final item?) return apply(base, item);
      if (_content(was[id]) != _content(here[id])) return here[id];
      if (queued[id] case final item?) return apply(base, item);
      return received[id];
    }

    return [
      for (final item in server)
        if (idOf(item) case final id?) ?resolve(id) else item,
      for (final id in {...here.keys, ...queued.keys, ...stillQueued.keys})
        if (!received.containsKey(id)) ?resolve(id),
    ];
  }

  Map<String, T> _byId(List<T> items) => {
        for (final item in items)
          if (idOf(item) case final id?) id: item,
      };

  String? _content(T? item) => item == null ? null : jsonEncode(toJson(item));
}

/// 고치거나 지운 순간([at], 생략하면 지금). 기기 시계가 느려도 [seen](보고 있던 값의
/// 시각)보다는 늦다. 그래야 서버가 앞선 값으로 보고 버리지 않는다.
DateTime changeTimeAfter(DateTime? seen, [DateTime? at]) {
  final changed = (at ?? DateTime.now()).toUtc();
  return seen == null || changed.isAfter(seen)
      ? changed
      : seen.toUtc().add(const Duration(milliseconds: 1));
}
