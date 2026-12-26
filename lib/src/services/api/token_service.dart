import 'dart:async';
import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// JWT 토큰 관리 서비스
class TokenService {
  static const _accessTokenKey = 'access_token';
  static const _refreshTokenKey = 'refresh_token';
  static const _ownerKey = 'last_user_id';

  static TokenService? _instance;
  static TokenService get instance => _instance ??= TokenService._();

  TokenService._();

  final _secureStorage = const FlutterSecureStorage(
    iOptions: IOSOptions(
      accessibility: KeychainAccessibility.first_unlock_this_device,
    ),
  );
  String? _accessToken;
  String? _refreshToken;
  bool _initialized = false;
  final _currentUserId = ValueNotifier<String?>(null);

  /// 로그인한 사용자. 로그인·가입·로그아웃·탈퇴 등 사용자가 바뀔 때만 알린다.
  ValueListenable<String?> get currentUserId => _currentUserId;

  String? _ownerId;
  final _expired = ValueNotifier<bool>(false);

  /// 이 휴대폰에 쌓이는 것의 주인. 로그인한 사용자이고, 로그아웃하지 않았는데 로그인이
  /// 풀렸으면 마지막으로 로그인했던 사용자다. 앱을 다시 켜도 남는다.
  String? get ownerId => userId ?? _ownerId;

  /// 로그아웃하지 않았는데 로그인이 풀렸다. 다시 로그인하거나 로그아웃하면 꺼진다.
  ValueListenable<bool> get expired => _expired;

  Future<void> init() async {
    if (_initialized) return;

    const maxRetries = 3;
    for (var i = 0; i < maxRetries; i++) {
      try {
        _accessToken = await _secureStorage.read(key: _accessTokenKey);
        _refreshToken = await _secureStorage.read(key: _refreshTokenKey);
        debugPrint('TokenService init success: hasAccessToken=${_accessToken != null}');
        _initialized = true;
        await _restoreOwner();
        _currentUserId.value = userId;
        return;
      } catch (e, stackTrace) {
        debugPrint('TokenService init attempt ${i + 1} error: $e');
        if (i == maxRetries - 1) {
          debugPrint('TokenService stackTrace: $stackTrace');
          _accessToken = null;
          _refreshToken = null;
        } else {
          await Future.delayed(Duration(milliseconds: 100 * (i + 1)));
        }
      }
    }
    _initialized = true;
  }

  String? get accessToken => _accessToken;
  String? get refreshToken => _refreshToken;
  bool get isInitialized => _initialized;
  bool get isLoggedIn => _initialized && _accessToken != null;

  /// 토큰에서 사용자 ID 추출
  String? get userId => userIdIn(_accessToken);

  static String? userIdIn(String? accessToken) {
    if (accessToken == null) return null;
    try {
      final parts = accessToken.split('.');
      if (parts.length != 3) return null;
      final payload = utf8.decode(
        base64Url.decode(base64Url.normalize(parts[1])),
      );
      final map = jsonDecode(payload) as Map<String, dynamic>;
      return map['sub'] as String?;
    } catch (_) {
      return null;
    }
  }

  Future<void> saveTokens({
    required String accessToken,
    required String refreshToken,
  }) async {
    _accessToken = accessToken;
    _refreshToken = refreshToken;
    final newOwner = userId != _ownerId;
    _ownerId = userId;
    _expired.value = false;
    _currentUserId.value = userId;
    if (newOwner) unawaited(_rememberOwner());
    await _secureStorage.write(key: _accessTokenKey, value: accessToken);
    await _secureStorage.write(key: _refreshTokenKey, value: refreshToken);
  }

  /// 서버가 이 로그인을 더 받지 않는다. 주인은 그대로 두어, 남은 기록이 그 사람 것으로 남는다.
  Future<void> expire() async {
    _ownerId = ownerId;
    final expired = _ownerId != null;
    await _forgetTokens(then: () => _expired.value = expired);
  }

  /// 로그아웃하거나 탈퇴했다.
  Future<void> clearTokens() async {
    _ownerId = null;
    unawaited(_rememberOwner());
    await _forgetTokens(then: () => _expired.value = false);
  }

  Future<void> _restoreOwner() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final last = prefs.getString(_ownerKey);
      _ownerId = userId ?? last;
      if (_ownerId != last) await _rememberOwner();
    } catch (e) {
      debugPrint('TokenService owner read error: $e');
      _ownerId = userId;
    }
    _expired.value = userId == null && _ownerId != null;
  }

  Future<void> _rememberOwner() async {
    final owner = _ownerId;
    try {
      final prefs = await SharedPreferences.getInstance();
      owner == null
          ? await prefs.remove(_ownerKey)
          : await prefs.setString(_ownerKey, owner);
    } catch (e) {
      debugPrint('TokenService owner write error: $e');
    }
  }

  Future<void> _forgetTokens({required VoidCallback then}) async {
    _accessToken = null;
    _refreshToken = null;
    _currentUserId.value = null;
    then();
    await _secureStorage.delete(key: _accessTokenKey);
    await _secureStorage.delete(key: _refreshTokenKey);
  }
}
