import 'dart:convert';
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
// ============================================================

class ApiClient {
  ApiClient._();
  static final ApiClient instance = ApiClient._();

  String get _base =>
      dotenv.maybeGet('API_BASE_URL') ?? 'http://localhost:8000';

  // ── Build headers, optionally injecting Bearer token ───────
  Future<Map<String, String>> _headers({bool auth = true}) async {
    final headers = <String, String>{
      'Content-Type': 'application/json',
      'Accept':       'application/json',
    };
    if (auth) {
      final token = await StorageService.instance.getAccessToken();
      if (token != null) headers['Authorization'] = 'Bearer $token';
    }
    return headers;
  }

  // ── Parse response — throws ApiException on non-2xx ───────
  dynamic _parse(http.Response response) {
    final body = utf8.decode(response.bodyBytes);
    if (response.statusCode >= 200 && response.statusCode < 300) {
      return body.isNotEmpty ? jsonDecode(body) : null;
    }
    String message = 'Something went wrong (${response.statusCode})';
    try {
      final json = jsonDecode(body) as Map<String, dynamic>;
      message = (json['detail'] ?? message).toString();
    } catch (_) {}
    throw ApiException(response.statusCode, message);
  }

  // ── GET ─────────────────────────────────────────────────────
  Future<dynamic> get(String path, {bool auth = true}) async {
    final response = await http.get(
      Uri.parse('$_base$path'),
      headers: await _headers(auth: auth),
    );
    return _parse(response);
  }

  // ── POST (JSON) ─────────────────────────────────────────────
  Future<dynamic> post(
    String path,
    Map<String, dynamic> body, {
    bool auth = true,
  }) async {
    final response = await http.post(
      Uri.parse('$_base$path'),
      headers: await _headers(auth: auth),
      body: jsonEncode(body),
    );
    return _parse(response);
  }

  // ── PATCH (JSON) ────────────────────────────────────────────
  Future<dynamic> patch(
    String path,
    Map<String, dynamic> body, {
    bool auth = true,
  }) async {
    final response = await http.patch(
      Uri.parse('$_base$path'),
      headers: await _headers(auth: auth),
      body: jsonEncode(body),
    );
    return _parse(response);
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
