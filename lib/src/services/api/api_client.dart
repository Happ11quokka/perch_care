import 'dart:async';
import 'dart:convert';
import 'dart:ui' as ui;
import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;
import 'package:http_parser/http_parser.dart';
import '../../config/environment.dart';
import 'token_service.dart';

/// FastAPI 백엔드와 통신하는 HTTP 클라이언트
class ApiClient {
  static ApiClient? _instance;
  static ApiClient get instance => _instance ??= ApiClient._();

  ApiClient._();

  static void initialize() {
    _instance?._httpClient.close();
    _instance = ApiClient._();
  }

  /// 커넥션 재사용(keep-alive) 클라이언트 — 요청마다 TLS 핸드셰이크 반복 방지
  final http.Client _httpClient = http.Client();

  /// 앱 언어 코드 resolver (composition root에서 주입, main.dart 참고)
  /// null 반환 시 플랫폼 로케일로 폴백
  static String? Function()? languageCodeResolver;

  static const _requestTimeout = Duration(seconds: 10);
  static const _refreshTimeout = Duration(seconds: 5);
  static const _aiTimeout = Duration(seconds: 60);
  static const _fileTimeout = Duration(seconds: 60);

  String get _baseUrl => Environment.apiBaseUrl;
  final _tokenService = TokenService.instance;
  Completer<bool>? _refreshCompleter;

  Map<String, String> get _headers {
    return {
      'Content-Type': 'application/json',
      'Accept-Language': acceptLanguage,
    };
  }

  /// 서버에 보내는 앱 언어.
  String get acceptLanguage {
    final appLang = languageCodeResolver?.call();
    if (appLang != null) return appLang;
    final locale = ui.PlatformDispatcher.instance.locale;
    return locale.toLanguageTag();
  }

  Map<String, String> get _authHeaders {
    final token = _tokenService.accessToken;
    if (token == null) throw Exception('Not authenticated');
    return {
      'Content-Type': 'application/json',
      'Authorization': 'Bearer $token',
      'Accept-Language': acceptLanguage,
    };
  }

  /// GET 요청
  Future<dynamic> get(String path, {Map<String, String>? queryParams}) async {
    final uri = Uri.parse('$_baseUrl$path').replace(queryParameters: queryParams);
    final response = await _makeRequest(() => _httpClient.get(uri, headers: _authHeaders));
    return _handleResponse(response);
  }

  /// 파일을 돌려주는 GET 요청.
  Future<Uint8List> getFile(String path) async {
    final uri = Uri.parse('$_baseUrl$path');
    final response = await _makeRequest(
      () => _httpClient.get(uri, headers: _authHeaders),
      timeout: _fileTimeout,
    );
    if (response.statusCode != 200) _handleError(response);
    return response.bodyBytes;
  }

  /// POST 요청
  Future<dynamic> post(String path, {Map<String, dynamic>? body, bool auth = true}) async {
    final uri = Uri.parse('$_baseUrl$path');
    // 헤더는 클로저 안에서 매번 생성 — 401 → 토큰 갱신 후 재시도 시
    // 갱신된 access token이 반영되어야 한다 (F01 회귀 방지)
    final response = await _makeRequest(
      () => _httpClient.post(
        uri,
        headers: auth ? _authHeaders : _headers,
        body: body != null ? jsonEncode(body) : null,
      ),
    );
    return _handleResponse(response);
  }

  /// 파일을 돌려주는 POST 요청. 줄 파일이 없으면(204) null.
  Future<Uint8List?> postForFile(String path, {required Map<String, dynamic> body}) async {
    final uri = Uri.parse('$_baseUrl$path');
    final response = await _makeRequest(
      () => _httpClient.post(uri, headers: _authHeaders, body: jsonEncode(body)),
      timeout: _fileTimeout,
    );
    if (response.statusCode == 204) return null;
    if (response.statusCode != 200) _handleError(response);
    return response.bodyBytes;
  }

  /// PUT 요청
  Future<dynamic> put(String path, {Map<String, dynamic>? body}) async {
    final uri = Uri.parse('$_baseUrl$path');
    final response = await _makeRequest(
      () => _httpClient.put(uri, headers: _authHeaders, body: body != null ? jsonEncode(body) : null),
    );
    return _handleResponse(response);
  }

  /// PATCH 요청
  Future<dynamic> patch(String path, {Map<String, dynamic>? body}) async {
    final uri = Uri.parse('$_baseUrl$path');
    final response = await _makeRequest(
      () => _httpClient.patch(uri, headers: _authHeaders, body: body != null ? jsonEncode(body) : null),
    );
    return _handleResponse(response);
  }

  /// DELETE 요청
  Future<void> delete(String path, {Map<String, dynamic>? body}) async {
    final uri = Uri.parse('$_baseUrl$path');
    final response = await _makeRequest(
      () => _httpClient.delete(uri, headers: _authHeaders, body: body != null ? jsonEncode(body) : null),
    );
    if (response.statusCode != 204 && response.statusCode != 200) {
      _handleError(response);
    }
  }

  /// 멀티파트 업로드 (여러 필드 + 파일)
  Future<dynamic> uploadMultipart(
    String path, {
    required Map<String, String> fields,
    required Uint8List fileBytes,
    required String fileName,
    String fileFieldName = 'image',
    Duration? timeout,
  }) async {
    final effectiveTimeout = timeout ?? const Duration(seconds: 60);
    final uri = Uri.parse('$_baseUrl$path');

    Future<http.Response> sendRequest() async {
      final request = http.MultipartRequest('POST', uri);
      request.headers['Authorization'] = 'Bearer ${_tokenService.accessToken}';
      request.fields.addAll(fields);
      request.files.add(
        http.MultipartFile.fromBytes(
          fileFieldName,
          fileBytes,
          filename: fileName,
          contentType: _inferMediaType(fileName),
        ),
      );
      final streamedResponse = await _httpClient.send(request).timeout(effectiveTimeout);
      return http.Response.fromStream(streamedResponse);
    }

    final user = _tokenService.userId;
    var response = await sendRequest();
    _dropIfUserChanged(user);

    // 401이면 토큰 갱신 후 재시도
    if (response.statusCode == 401 && _tokenService.refreshToken != null) {
      final refreshed = await _refreshToken();
      if (refreshed) {
        response = await sendRequest();
        _dropIfUserChanged(user);
      }
    }

    return _handleResponse(response);
  }

  /// AI 전용 POST 요청 (60초 타임아웃)
  Future<dynamic> postAI(String path, {Map<String, dynamic>? body}) async {
    final uri = Uri.parse('$_baseUrl$path');
    final response = await _makeRequest(
      () => _httpClient.post(uri, headers: _authHeaders, body: body != null ? jsonEncode(body) : null),
      timeout: _aiTimeout,
    );
    return _handleResponse(response);
  }

  /// 토큰 갱신이 포함된 요청 래퍼
  Future<http.Response> _makeRequest(Future<http.Response> Function() request, {Duration? timeout}) async {
    final effectiveTimeout = timeout ?? _requestTimeout;
    final user = _tokenService.userId;
    var response = await request().timeout(effectiveTimeout);
    _dropIfUserChanged(user);

    // 401이면 토큰 갱신 시도
    if (response.statusCode == 401 && _tokenService.refreshToken != null) {
      final refreshed = await _refreshToken();
      if (refreshed) {
        response = await request().timeout(effectiveTimeout);
        _dropIfUserChanged(user);
      }
    }

    return response;
  }

  /// 기다리는 동안 [user]가 로그아웃했거나 다른 사람이 로그인했으면 앞 사람의 답을 버린다.
  /// 다음 사람의 화면이나 저장소에 들어가지 않는다.
  void _dropIfUserChanged(String? user) {
    if (user != null && _tokenService.userId != user) {
      throw ApiException(statusCode: 401, message: 'Signed-in user changed');
    }
  }

  /// 외부에서 토큰 갱신이 필요할 때 (예: SSE 스트리밍)
  ///
  /// 갱신 성공 시 true, 서버가 refresh token을 명시적으로 거부했으면 false(토큰 삭제됨).
  /// 네트워크 오류·타임아웃·5xx 같은 일시적 실패도 false를 반환하지만
  /// 세션(토큰)은 유지된다 — 호출자는 원래 요청 실패로 처리하면 된다.
  Future<bool> tryRefreshToken() async {
    try {
      return await _refreshToken();
    } catch (e) {
      if (kDebugMode) debugPrint('[ApiClient] Token refresh unavailable: $e');
      return false;
    }
  }

  /// 토큰 갱신 (동시 요청 시 Completer로 중복 방지 — single-flight)
  ///
  /// - 200 → 새 토큰 저장, true
  /// - 명시적 거부(401/403, 또는 refresh token 무효를 알리는 4xx body) → 토큰 삭제, false
  /// - 그 외(네트워크 오류·타임아웃·5xx·429 등 일시적 실패) → 토큰 유지, 예외 전파
  ///   (네트워크 예외는 그대로, HTTP 오류는 [ApiException])
  ///
  /// 진행 중인 갱신이 있으면 그 결과(성공/실패/예외)를 모든 대기자가 공유한다.
  Future<bool> _refreshToken() {
    final existing = _refreshCompleter;
    if (existing != null) {
      return existing.future;
    }

    final completer = Completer<bool>();
    _refreshCompleter = completer;

    _performRefresh().then(
      (ok) {
        _refreshCompleter = null;
        completer.complete(ok);
      },
      onError: (Object e, StackTrace st) {
        _refreshCompleter = null;
        completer.completeError(e, st);
      },
    );

    return completer.future;
  }

  Future<bool> _performRefresh() async {
    final refreshToken = _tokenService.refreshToken;
    if (refreshToken == null) return false;

    final uri = Uri.parse('$_baseUrl/auth/refresh');
    // 네트워크 예외(ClientException/SocketException)·TimeoutException은 그대로 전파:
    // 일시적 실패이므로 저장된 세션을 절대 지우지 않는다 (F02 회귀 방지)
    final response = await _httpClient
        .post(
          uri,
          headers: {'Content-Type': 'application/json'},
          body: jsonEncode({'refresh_token': refreshToken}),
        )
        .timeout(_refreshTimeout);

    // 기다리는 동안 로그아웃했거나 다른 계정으로 로그인했으면 그 세션을 건드리지 않는다.
    if (_tokenService.refreshToken != refreshToken) return false;

    if (response.statusCode == 200) {
      final data = jsonDecode(response.body) as Map<String, dynamic>;
      await _tokenService.saveTokens(
        accessToken: data['access_token'] as String,
        refreshToken: data['refresh_token'] as String,
      );
      return true;
    }

    if (_isRefreshRejected(response)) {
      if (kDebugMode) {
        debugPrint('[ApiClient] Refresh token rejected: ${response.statusCode}');
      }
      try {
        await _tokenService.expire();
      } catch (_) {/* ignore cleanup errors */}
      return false;
    }

    if (kDebugMode) {
      debugPrint('[ApiClient] Token refresh unavailable: ${response.statusCode}');
    }
    _handleError(response);
  }

  /// 서버가 refresh token 자체를 거부했는지 판별 (세션 폐기 대상)
  ///
  /// 401/403은 항상 거부로 본다. 400/422는 body가 refresh token 무효를 명시할 때만
  /// 거부로 취급하고, 5xx·429·408 등은 일시적 실패로 본다.
  static bool _isRefreshRejected(http.Response response) {
    final code = response.statusCode;
    if (code == 401 || code == 403) return true;
    if (code == 400 || code == 422) {
      String detail = '';
      try {
        final body = jsonDecode(response.body);
        if (body is Map && body['detail'] != null) {
          detail = body['detail'].toString();
        }
      } catch (_) {
        detail = response.body;
      }
      final lower = detail.toLowerCase();
      return lower.contains('refresh') &&
          (lower.contains('invalid') ||
              lower.contains('expired') ||
              lower.contains('revoked'));
    }
    return false;
  }

  static MediaType _inferMediaType(String fileName) {
    final ext = fileName.split('.').last.toLowerCase();
    return switch (ext) {
      'jpg' || 'jpeg' => MediaType('image', 'jpeg'),
      'png' => MediaType('image', 'png'),
      'gif' => MediaType('image', 'gif'),
      'webp' => MediaType('image', 'webp'),
      'heic' || 'heif' => MediaType('image', 'jpeg'),
      _ => MediaType('application', 'octet-stream'),
    };
  }

  dynamic _handleResponse(http.Response response) {
    if (response.statusCode >= 200 && response.statusCode < 300) {
      if (response.body.isEmpty) return null;
      return jsonDecode(response.body);
    }
    _handleError(response);
  }

  Never _handleError(http.Response response) {
    String message;
    try {
      final body = jsonDecode(response.body);
      message = body['detail'] ?? 'Unknown error';
    } catch (_) {
      message = response.body;
    }
    throw ApiException(statusCode: response.statusCode, message: message);
  }
}

class ApiException implements Exception {
  final int statusCode;
  final String message;

  ApiException({required this.statusCode, required this.message});

  @override
  String toString() => 'ApiException($statusCode): $message';
}
