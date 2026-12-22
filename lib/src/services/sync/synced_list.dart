import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// 기기에 두는 서버 목록의 사본. 전송 큐가 아직 보내지 않은 추가와 삭제가 반영되어 있다.
class SyncedList<T> {
  const SyncedList(
    this._key, {
    required T Function(Map<String, dynamic>) fromJson,
    required Map<String, dynamic> Function(T) toJson,
    required String? Function(T) idOf,
  })  : _fromJson = fromJson,
        _toJson = toJson,
        _idOf = idOf;

  final String _key;
  final T Function(Map<String, dynamic>) _fromJson;
  final Map<String, dynamic> Function(T) _toJson;

  /// 서버가 ID 없이 준 항목은 null이다. 기기에서 더하거나 지울 수 없다.
  final String? Function(T) _idOf;

  Future<List<T>> load() async => _read(await SharedPreferences.getInstance());

  Future<void> add(T item) => _update((items) => [...items, item]);

  Future<void> remove(String id) =>
      _update((items) => [...items.where((item) => _idOf(item) != id)]);

  Future<void> clear() async =>
      (await SharedPreferences.getInstance()).remove(_key);

  /// 서버 목록으로 바꾼다. [unsent]는 [fetch]하기 전에 큐에 남아 있던 항목의 ID다.
  Future<List<T>> refresh({
    required Set<String> unsent,
    required Future<List<T>> Function() fetch,
  }) async {
    final before = {...(await load()).map(_idOf)};
    final server = await fetch();
    final serverIds = {...server.map(_idOf)};
    return _update((items) {
      final here = {...items.map(_idOf)};
      return [
        // 기기에서 지웠고 서버가 아직 모르는 것은 뺀다.
        for (final item in server)
          if (_idOf(item) case final id
              when id == null ||
                  here.contains(id) ||
                  !(before.contains(id) || unsent.contains(id)))
            item,
        // 아직 보내지 않았거나 받는 동안 더한 것은 남긴다.
        for (final item in items)
          if (_idOf(item) case final id?
              when !serverIds.contains(id) &&
                  (unsent.contains(id) || !before.contains(id)))
            item,
      ];
    });
  }

  /// 읽고 쓰는 사이에 기다리지 않아서 동시에 불러도 서로의 변경을 덮지 않는다.
  Future<List<T>> _update(List<T> Function(List<T>) change) async {
    final prefs = await SharedPreferences.getInstance();
    final items = change(_read(prefs));
    await prefs.setStringList(_key, [
      for (final item in items) jsonEncode(_toJson(item)),
    ]);
    return items;
  }

  List<T> _read(SharedPreferences prefs) {
    final items = <T>[];
    for (final raw in prefs.getStringList(_key) ?? const <String>[]) {
      try {
        items.add(_fromJson(jsonDecode(raw) as Map<String, dynamic>));
      } catch (e) {
        debugPrint('[SyncedList] Skipping corrupted item in $_key: $e');
      }
    }
    return items;
  }
}
