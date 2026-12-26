import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'local_changes.dart';
import 'sync_service.dart';

/// 기기에 두는 서버 목록의 사본. 전송 큐가 아직 보내지 않은 변경이 반영되어 있다.
class SyncedList<T> {
  const SyncedList(
    this._key, {
    required T Function(Map<String, dynamic>) fromJson,
    required LocalChanges<T> changes,
  })  : _fromJson = fromJson,
        _changes = changes;

  final String _key;
  final T Function(Map<String, dynamic>) _fromJson;
  final LocalChanges<T> _changes;

  Future<List<T>> load() async => _read(await SharedPreferences.getInstance());

  /// 더하거나, 같은 ID가 있으면 그 자리에서 바꾼다.
  Future<void> put(T item) => _update((items) {
        final id = _changes.idOf(item);
        final at = items.indexWhere((i) => _changes.idOf(i) == id);
        return at < 0 ? [...items, item] : ([...items]..[at] = item);
      });

  Future<void> remove(String id) =>
      _update((items) => [...items.where((i) => _changes.idOf(i) != id)]);

  Future<void> clear() async =>
      (await SharedPreferences.getInstance()).remove(_key);

  /// 서버 목록으로 바꾼다. [unsent]는 이 목록에서 아직 보내지 않은 항목이다.
  Future<List<T>> refresh({
    required List<SyncItem> Function() unsent,
    required Future<List<T>> Function() fetch,
  }) async {
    final before = await load();
    final unsentBefore = unsent();
    final server = await fetch();
    return _update(
      (items) => _changes.over(
        server,
        before: before,
        now: items,
        unsentBefore: unsentBefore,
        unsentNow: unsent(),
      ),
    );
  }

  /// 읽고 쓰는 사이에 기다리지 않아서 동시에 불러도 서로의 변경을 덮지 않는다.
  Future<List<T>> _update(List<T> Function(List<T>) change) async {
    final prefs = await SharedPreferences.getInstance();
    final items = change(_read(prefs));
    await prefs.setStringList(_key, [
      for (final item in items) jsonEncode(_changes.toJson(item)),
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
