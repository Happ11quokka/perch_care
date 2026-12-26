import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../models/hospital.dart';
import '../services/api/api_client.dart';

/// 오늘은 틀린 정보를 더 알릴 수 없다.
class ReportLimitReached implements Exception {}

abstract class HospitalRepository {
  /// 전체 목록. 고른 지역이나 위치는 보내지 않는다. 주소에 넣으면 서버의 접속 기록에
  /// 남기 때문이다. 받은 목록은 휴대폰에 두어 인터넷이 없을 때 [lastKnown]으로 본다.
  Future<HospitalDirectory> fetchAll();

  /// 이 휴대폰이 마지막으로 받은 목록. 받은 적이 없으면 null.
  Future<HospitalDirectory?> lastKnown();

  /// 급할 때 인터넷이 없어도 볼 수 있게 목록을 미리 받아 둔다. 하루 안에 받았으면 하지
  /// 않는다. 실패해도 알리지 않는다.
  Future<void> prepareForOffline();

  /// 틀린 정보를 알린다. 하루 한도를 넘으면 [ReportLimitReached].
  Future<void> report({
    required String hospitalId,
    required HospitalReportKind kind,
    String? detail,
  });
}

class HospitalRepositoryImpl implements HospitalRepository {
  HospitalRepositoryImpl({ApiClient? api}) : _api = api ?? ApiClient.instance;

  final ApiClient _api;

  /// 이 앱은 해외 병원을 한국 병원과 나눠 보여 줄 수 있다. 누구나 같은 값을 보낸다.
  static const _withOverseas = {'overseas': 'true'};

  /// 누구에게나 같은 공개 자료라 로그아웃해도 남긴다.
  static const _savedKey = 'hospital_directory';
  static const _savedMaxAge = Duration(days: 1);

  @override
  Future<HospitalDirectory> fetchAll() async {
    final json = await _api.get(
      '/hospitals/',
      queryParams: _withOverseas,
    ) as Map<String, dynamic>;
    final receivedAt = DateTime.now();
    final directory = HospitalDirectory.fromJson(json, receivedAt: receivedAt);
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(
        _savedKey,
        jsonEncode({
          'received_at': receivedAt.toUtc().toIso8601String(),
          'directory': json,
        }),
      );
    } catch (e) {
      // 저장하지 못해도 받은 목록은 보여 준다.
      if (kDebugMode) debugPrint('[HospitalRepository] $e');
    }
    return directory;
  }

  @override
  Future<HospitalDirectory?> lastKnown() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final text = prefs.getString(_savedKey);
      if (text == null) return null;
      final saved = jsonDecode(text) as Map<String, dynamic>;
      return HospitalDirectory.fromJson(
        saved['directory'] as Map<String, dynamic>,
        receivedAt: DateTime.parse(saved['received_at'] as String),
      );
    } catch (e) {
      if (kDebugMode) debugPrint('[HospitalRepository] $e');
      return null;
    }
  }

  @override
  Future<void> prepareForOffline() async {
    final receivedAt = (await lastKnown())?.receivedAt;
    if (receivedAt != null &&
        DateTime.now().difference(receivedAt).abs() < _savedMaxAge) {
      return;
    }
    try {
      await fetchAll();
    } catch (e) {
      if (kDebugMode) debugPrint('[HospitalRepository] $e');
    }
  }

  @override
  Future<void> report({
    required String hospitalId,
    required HospitalReportKind kind,
    String? detail,
  }) async {
    try {
      await _api.post(
        '/hospitals/$hospitalId/reports',
        body: {'kind': kind.code, 'detail': ?detail},
      );
    } on ApiException catch (e) {
      if (e.statusCode == 429) throw ReportLimitReached();
      rethrow;
    }
  }
}
