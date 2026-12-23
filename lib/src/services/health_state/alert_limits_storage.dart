import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

import '../../models/health_state.dart';

/// 새마다 마지막으로 받은 [AlertLimits]. 연결 없이 앱을 켠 날에도 쓰려고 기기에 둔다.
class AlertLimitsStorage {
  AlertLimitsStorage._();
  static final instance = AlertLimitsStorage._();

  static const _prefix = 'health_alert_';

  Future<void> save(String petId, AlertLimits limits) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('$_prefix$petId', jsonEncode(limits.toJson()));
  }

  Future<AlertLimits?> read(String petId) async {
    final saved =
        (await SharedPreferences.getInstance()).getString('$_prefix$petId');
    if (saved == null) return null;
    return AlertLimits.fromJson(jsonDecode(saved) as Map<String, dynamic>);
  }

  Future<void> clear() async {
    final prefs = await SharedPreferences.getInstance();
    for (final key in prefs.getKeys()) {
      if (key.startsWith(_prefix)) await prefs.remove(key);
    }
  }
}
