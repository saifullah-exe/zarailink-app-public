import 'dart:convert';
import 'dart:developer' as dev;
import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:http/http.dart' as http;
import 'package:http_parser/http_parser.dart' show MediaType;
import 'storage_service.dart';

class ApiException implements Exception {
  final int statusCode;
  final String message;
  const ApiException(this.statusCode, this.message);

  @override
  String toString() => 'ApiException($statusCode): $message';
}



class ApiClient {
  ApiClient._();
  static final ApiClient instance = ApiClient._();

  String get _base =>
      dotenv.maybeGet('API_BASE_URL') ?? 'http://localhost:8000';

  /// A request that hangs ends with a clear "taking too long" instead of an
  /// endless spinner (TimeoutException, see core/errors/app_error.dart).
  static const _timeout = Duration(seconds: 25);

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


  dynamic _parse(http.Response response) {
    final body = utf8.decode(response.bodyBytes);
    if (response.statusCode >= 200 && response.statusCode < 300) {
      return body.isNotEmpty ? jsonDecode(body) : null;
    }

    dev.log(
      '[ApiClient] HTTP ${response.statusCode} ${response.request?.url}\n$body',
      name: 'ApiClient',
    );
    String message = 'Something went wrong (${response.statusCode})';
    try {
      final json = jsonDecode(body) as Map<String, dynamic>;
      message = (json['detail'] ??
              json['error'] ??
              json['message'] ??
              json['msg'] ??
              message)
          .toString();
    } catch (_) {}
    throw ApiException(response.statusCode, message);
  }

  /// Requests that hit 401 together (an expired token after the app sat
  /// idle) all wait for this one refresh instead of failing.
  Future<String?>? _refreshing;

  Future<String?> _tryRefresh() =>
      _refreshing ??= _refresh().whenComplete(() => _refreshing = null);

  Future<String?> _refresh() async {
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
      ).timeout(_timeout);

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

      // Only a refused refresh ends the session; a server hiccup does not.
      if (response.statusCode == 401 || response.statusCode == 403) {
        await StorageService.instance.clearAll();
      }
      return null;
    } catch (_) {
      // No internet or a timeout: keep the tokens, the next try may work.
      return null;
    }
  }

  /// A plain-text body (CSV download); errors are parsed as usual.
  String _parseText(http.Response response) {
    if (response.statusCode >= 200 && response.statusCode < 300) return utf8.decode(response.bodyBytes);
    return _parse(response) as String; // throws ApiException
  }

  Future<dynamic> _executeWithRetry(
    Future<http.Response> Function(Map<String, String> headers) request, {
    bool auth = true,
    dynamic Function(http.Response)? parse,
    Duration timeout = _timeout,
  }) async {
    final headers = await _headers(auth: auth);
    var response = await request(headers).timeout(timeout);

    if (response.statusCode == 401 && auth) {
      // Another request may have refreshed the token while this one was out.
      final sent = headers['Authorization'];
      final current = await StorageService.instance.getAccessToken();
      final newToken = current != null && current.isNotEmpty && 'Bearer $current' != sent
          ? current
          : await _tryRefresh();
      if (newToken != null) {
        final retryHeaders =
            await _headers(auth: true, overrideToken: newToken);
        response = await request(retryHeaders).timeout(timeout);
      }
    }
    return (parse ?? _parse)(response);
  }


  Future<dynamic> get(String path, {bool auth = true}) async {
    return _executeWithRetry(
      (h) => http.get(Uri.parse('$_base$path'), headers: h),
      auth: auth,
    );
  }

  /// GET a body that is not JSON (e.g. a CSV report) as text.
  Future<String> getText(String path) async {
    return await _executeWithRetry(
      (h) => http.get(Uri.parse('$_base$path'), headers: {...h, 'Accept': 'text/csv, text/plain, */*'}),
      parse: _parseText,
    ) as String;
  }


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

  Future<dynamic> put(String path, {Map<String, dynamic>? body, bool auth = true}) async {
    final encoded = body == null ? null : jsonEncode(body);
    return _executeWithRetry(
      (h) => http.put(Uri.parse('$_base$path'), headers: h, body: encoded),
      auth: auth,
    );
  }

  Future<dynamic> delete(String path, {bool auth = true}) async {
    return _executeWithRetry(
      (h) => http.delete(Uri.parse('$_base$path'), headers: h),
      auth: auth,
    );
  }

  /// Multipart form POST that, like [post], refreshes an expired token and
  /// tries once more. [files] maps a form field to a file on the phone with
  /// its media type; the request is rebuilt for the retry because a sent
  /// file stream cannot be read twice.
  Future<dynamic> postForm(
    String path, {
    required Map<String, String> fields,
    Map<String, ({String path, MediaType type})> files = const {},
    Duration timeout = const Duration(minutes: 2),
  }) {
    return _executeWithRetry(
      (h) async {
        final request = http.MultipartRequest('POST', Uri.parse('$_base$path'))
          ..headers.addAll(Map.of(h)..remove('Content-Type')) // MultipartRequest sets its own boundary
          ..fields.addAll(fields);
        for (final f in files.entries) {
          request.files.add(await http.MultipartFile.fromPath(f.key, f.value.path, contentType: f.value.type));
        }
        return http.Response.fromStream(await request.send());
      },
      timeout: timeout,
    );
  }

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
    final streamed = await request.send().timeout(const Duration(minutes: 2));
    final response = await http.Response.fromStream(streamed);
    return _parse(response);
  }
}
