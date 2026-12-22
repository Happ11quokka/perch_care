import 'dart:async';
import 'dart:convert';

import 'package:crypto/crypto.dart';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';
import 'package:uuid/uuid.dart';

import '../../config/environment.dart';
import '../../models/nearby_shelter.dart';
import '../api/api_client.dart';
import 'shelter_link.dart';

enum VirtualSitResult {
  saved,

  /// 서버가 받았지만 어느 새인지 정하지 못했다.
  waiting,
  ignored,

  /// 보내지 못해 기기에 남겨 두었다. 다음에 함께 보낸다.
  queued,

  /// 등록이 풀린 기기다. 다시 연결해야 한다.
  cutOff,
}

/// 시험용 쉼터. 휴대폰 안에서 펌웨어가 할 일을 그대로 한다.
///
/// 실제 기기처럼 자기 토큰으로 서버에 직접 보내고, 응답을 받을 때까지 측정을 지우지
/// 않는다. 로그인한 사용자가 바뀌어도 같은 기기로 남는다. 서버는 테스트 사용자에게만
/// 가상 기기를 만들어 준다.
class VirtualShelter implements ShelterLink, NearbyShelter {
  VirtualShelter({
    http.Client? client,
    Future<Map<String, dynamic>> Function()? manufacture,
    String? baseUrl,
    this.pace = const Duration(milliseconds: 1500),
  }) : _client = client ?? http.Client(),
       _baseUrl = baseUrl,
       _manufacture =
           manufacture ??
           (() async =>
               await ApiClient.instance.post('/shelters/virtual-device')
                   as Map<String, dynamic>);

  static const _storageKey = 'virtual_shelter';

  /// 기기가 찾고, 연결하고, 영점을 맞추는 데 걸리는 척하는 시간.
  final Duration pace;
  final http.Client _client;
  final String? _baseUrl;

  /// 서버에서 일련번호와 공장 키를 받아 온다.
  final Future<Map<String, dynamic>> Function() _manufacture;

  _Memory? _memory;

  // ── ShelterLink ──────────────────────────────────────────────────

  @override
  bool get usesWifi => true;

  @override
  Future<List<NearbyShelter>> scan() async {
    await Future<void>.delayed(pace);
    if (await _load() == null) {
      final made = await _manufacture();
      _memory = _Memory(
        serial: made['serial'] as String,
        key: made['key'] as String,
      );
      await _save();
    }
    return [this];
  }

  // ── NearbyShelter ────────────────────────────────────────────────

  @override
  String get serial => _memory!.serial;

  @override
  Future<String> prove(String challenge) async {
    final key = _memory!.key;
    final bytes = [
      for (var i = 0; i < key.length; i += 2)
        int.parse(key.substring(i, i + 2), radix: 16),
    ];
    final message = 'perch-shelter-claim-v1:$serial:$challenge';
    return Hmac(sha256, bytes).convert(utf8.encode(message)).toString();
  }

  @override
  Future<void> register({
    required String token,
    required String claimId,
  }) async {
    final memory = _memory!;
    if (memory.claimId != claimId) memory.readings.clear();
    memory
      ..token = token
      ..claimId = claimId;
    await _save();
  }

  @override
  Future<List<WifiNetwork>> scanWifi() async {
    await Future<void>.delayed(pace);
    return const [
      WifiNetwork('Perch_2.4G'),
      WifiNetwork('Perch_5G', supported: false),
      WifiNetwork('Guest'),
    ];
  }

  /// 여덟 글자가 안 되면 틀린 비밀번호로 친다. 실제 와이파이의 가장 짧은 길이다.
  @override
  Future<void> joinWifi(String network, String password) async {
    await Future<void>.delayed(pace);
    if (password.length < 8) throw const WifiPasswordException();
  }

  @override
  Future<double> setZero() async {
    await Future<void>.delayed(pace);
    return 0;
  }

  @override
  Future<void> close() async {}

  // ── 새가 앉았을 때 ───────────────────────────────────────────────────

  /// [grams]인 새가 들어가 무게가 안정됐다. 남아 있던 측정과 함께 보낸다.
  Future<VirtualSitResult> sit(double grams) async {
    final memory = await _load();
    if (memory?.token == null) return VirtualSitResult.cutOff;
    memory!.readings.add({
      'id': const Uuid().v4(),
      'claim_id': memory.claimId,
      'weight_g': grams,
      'measured_at': DateTime.now().toUtc().toIso8601String(),
    });
    await _save();
    return _send(memory);
  }

  /// 배터리가 [percent]가 되어 상태를 알린다. 서버에 닿지 못하면 false다.
  Future<bool> reportBattery(int percent) async {
    final memory = await _load();
    if (memory?.token == null) return false;
    memory!.battery = percent;
    await _save();
    return switch (await _send(memory)) {
      VirtualSitResult.queued || VirtualSitResult.cutOff => false,
      _ => true,
    };
  }

  /// 마지막 측정의 결과를 돌려준다. 상태만 보냈으면 saved다.
  Future<VirtualSitResult> _send(_Memory memory) async {
    final sending = memory.readings.take(100).toList();
    final http.Response response;
    try {
      response = await _client
          .post(
            Uri.parse(
              '${_baseUrl ?? Environment.apiBaseUrl}/shelter-device/readings',
            ),
            headers: {
              'Content-Type': 'application/json',
              'Authorization': 'Bearer ${memory.token}',
            },
            body: jsonEncode({
              'readings': [
                for (final r in sending)
                  {
                    'id': r['id'],
                    'claim_id': r['claim_id'],
                    'weight_g': r['weight_g'],
                    'stable': true,
                    // 시각이 아니라 잰 뒤 지난 시간을 보낼 때마다 새로 센다.
                    'age_seconds':
                        DateTime.now()
                            .toUtc()
                            .difference(
                              DateTime.parse(r['measured_at'] as String),
                            )
                            .inMilliseconds /
                        1000,
                  },
              ],
              'battery_percent': memory.battery,
              'firmware': 'virtual-1',
            }),
          )
          .timeout(const Duration(seconds: 10));
    } catch (_) {
      return VirtualSitResult.queued;
    }

    if (response.statusCode == 401) {
      memory
        ..token = null
        ..claimId = null
        ..readings.clear();
      await _save();
      return VirtualSitResult.cutOff;
    }
    if (response.statusCode != 200) return VirtualSitResult.queued;

    memory.readings.removeWhere(sending.contains);
    await _save();
    if (memory.readings.isNotEmpty) return _send(memory);
    final results =
        (jsonDecode(response.body) as Map<String, dynamic>)['results'] as List;
    return switch (results.lastOrNull) {
      null || 'saved' || 'duplicate' => VirtualSitResult.saved,
      'waiting' => VirtualSitResult.waiting,
      _ => VirtualSitResult.ignored,
    };
  }

  // ── 기기의 저장 공간 ──────────────────────────────────────────────────

  Future<_Memory?> _load() async {
    if (_memory != null) return _memory;
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(_storageKey);
    if (raw == null) return null;
    return _memory = _Memory.fromJson(jsonDecode(raw) as Map<String, dynamic>);
  }

  Future<void> _save() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_storageKey, jsonEncode(_memory!.toJson()));
  }
}

class _Memory {
  _Memory({
    required this.serial,
    required this.key,
    this.token,
    this.claimId,
    this.battery = 100,
    List<Map<String, dynamic>>? readings,
  }) : readings = readings ?? [];

  factory _Memory.fromJson(Map<String, dynamic> json) => _Memory(
    serial: json['serial'] as String,
    key: json['key'] as String,
    token: json['token'] as String?,
    claimId: json['claim_id'] as String?,
    battery: json['battery'] as int? ?? 100,
    readings: (json['readings'] as List).cast<Map<String, dynamic>>(),
  );

  final String serial;
  final String key;
  String? token;
  String? claimId;
  int battery;

  /// 서버가 받았다고 할 때까지 남겨 두는 측정.
  final List<Map<String, dynamic>> readings;

  Map<String, dynamic> toJson() => {
    'serial': serial,
    'key': key,
    'token': token,
    'claim_id': claimId,
    'battery': battery,
    'readings': readings,
  };
}
