import 'dart:convert';
import 'dart:developer' as dev;
import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:http/http.dart' as http;
import 'storage_service.dart';

// ============================================================
// API Exception — carries HTTP status + server message
// ============================================================

class ApiException implements Exception {
  final int statusCode;
  final String message;
  const ApiException(this.statusCode, this.message);

  @override
  String toString() => 'ApiException($statusCode): $message';
}

// ============================================================
// API Client — base HTTP layer for all ZaraiLink API calls
// Includes automatic token refresh on 401 Unauthorized.
// ============================================================

class ApiClient {
  ApiClient._();
  static final ApiClient instance = ApiClient._();

  String get _base =>
      dotenv.maybeGet('API_BASE_URL') ?? 'http://localhost:8000';

  bool _isRefreshing = false;

  // ── Build headers, optionally injecting Bearer token ───────
  Future<Map<String, String>> _headers({
    bool auth = true,
    String? overrideToken,
  }) async {
    final headers = <String, String>{
      'Content-Type': 'application/json',
      'Accept': 'application/json',
    };
    if (auth) {
      final token =
          overrideToken ?? await StorageService.instance.getAccessToken();
      if (token != null && token.isNotEmpty) {
        headers['Authorization'] = 'Bearer $token';
      }
    }
    return headers;
  }

  // ── Parse response — throws ApiException on non-2xx ───────
  dynamic _parse(http.Response response) {
    final body = utf8.decode(response.bodyBytes);
    if (response.statusCode >= 200 && response.statusCode < 300) {
      return body.isNotEmpty ? jsonDecode(body) : null;
    }
    // Log full raw error body to help debug server-side issues
    dev.log(
      '[ApiClient] HTTP ${response.statusCode} ${response.request?.url}\n$body',
      name: 'ApiClient',
    );
    String message = 'Something went wrong (${response.statusCode})';
    try {
      final json = jsonDecode(body) as Map<String, dynamic>;
      // Try common error message field names in order of preference
      message = (json['detail'] ??
              json['error'] ??
              json['message'] ??
              json['msg'] ??
              message)
          .toString();
    } catch (_) {}
    throw ApiException(response.statusCode, message);
  }

  // ── Try refreshing the access token silently ───────────────
  // Returns the new access token on success, null on failure.
  // On failure, clears local storage (forces re-login).
  Future<String?> _tryRefresh() async {
    if (_isRefreshing) return null;
    _isRefreshing = true;
    try {
      final refreshToken = await StorageService.instance.getRefreshToken();
      if (refreshToken == null || refreshToken.isEmpty) {
        await StorageService.instance.clearAll();
        return null;
      }

      final response = await http.post(
        Uri.parse('$_base/api/v1/auth/refresh'),
        headers: {
          'Content-Type': 'application/json',
          'Accept': 'application/json',
        },
        body: jsonEncode({'refresh_token': refreshToken}),
      );

      if (response.statusCode >= 200 && response.statusCode < 300) {
        final data = jsonDecode(response.body) as Map<String, dynamic>;
        final newToken = data['access_token'] as String?;
        if (newToken != null && newToken.isNotEmpty) {
          final prefs = await StorageService.instance.prefsInstance;
          await prefs.setString('access_token', newToken);
          if (data.containsKey('refresh_token')) {
            await prefs.setString(
                'refresh_token', data['refresh_token'] as String);
          }
          return newToken;
        }
      }
      // Refresh token itself is expired — force re-login
      await StorageService.instance.clearAll();
      return null;
    } catch (_) {
      await StorageService.instance.clearAll();
      return null;
    } finally {
      _isRefreshing = false;
    }
  }

  // ── Execute request with auto-retry on 401 ─────────────────
  Future<dynamic> _executeWithRetry(
    Future<http.Response> Function(Map<String, String> headers) request, {
    bool auth = true,
  }) async {
    final headers = await _headers(auth: auth);
    var response = await request(headers);

    if (response.statusCode == 401 && auth) {
      final newToken = await _tryRefresh();
      if (newToken != null) {
        final retryHeaders =
            await _headers(auth: true, overrideToken: newToken);
        response = await request(retryHeaders);
      }
    }
    return _parse(response);
  }

  // ── GET ─────────────────────────────────────────────────────
  Future<dynamic> get(String path, {bool auth = true}) async {
    return _executeWithRetry(
      (h) => http.get(Uri.parse('$_base$path'), headers: h),
      auth: auth,
    );
  }

  // ── POST (JSON) ─────────────────────────────────────────────
  Future<dynamic> post(
    String path,
    Map<String, dynamic> body, {
    bool auth = true,
  }) async {
    final encoded = jsonEncode(body);
    return _executeWithRetry(
      (h) => http.post(Uri.parse('$_base$path'), headers: h, body: encoded),
      auth: auth,
    );
  }

  // ── PATCH (JSON) ────────────────────────────────────────────
  Future<dynamic> patch(
    String path,
    Map<String, dynamic> body, {
    bool auth = true,
  }) async {
    final encoded = jsonEncode(body);
    return _executeWithRetry(
      (h) => http.patch(Uri.parse('$_base$path'), headers: h, body: encoded),
      auth: auth,
    );
  }

  // ── POST multipart (file uploads) ───────────────────────────
  Future<dynamic> postMultipart(
    String path, {
    required Map<String, String> fields,
    List<http.MultipartFile> files = const [],
    bool auth = true,
  }) async {
    final token = auth ? await StorageService.instance.getAccessToken() : null;
    final request = http.MultipartRequest('POST', Uri.parse('$_base$path'));
    if (token != null) request.headers['Authorization'] = 'Bearer $token';
    request.fields.addAll(fields);
    request.files.addAll(files);
    final streamed = await request.send();
    final response = await http.Response.fromStream(streamed);
    return _parse(response);
  }
}
