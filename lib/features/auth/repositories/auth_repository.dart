import 'package:zarailink_app/core/models/auth_response.dart';
import 'package:zarailink_app/core/services/api_service.dart';
import 'package:zarailink_app/core/services/storage_service.dart';

// ============================================================
// Auth Repository
// Implements the /auth endpoints from the ZaraiLink API docs:
//
//  POST /auth/register   → register new user, triggers OTP (201)
//  POST /auth/login      → login with phone (+ optional password);
//                          returns tokens if password valid,
//                          or {"message":"OTP sent"} otherwise (200)
//  POST /auth/verify-otp → verify OTP → returns access + refresh tokens
//  POST /auth/refresh    → exchange refresh token for new access token
// ============================================================

class AuthRepository {
  AuthRepository._();
  static final AuthRepository instance = AuthRepository._();

  final ApiClient _api = ApiClient.instance;
  final StorageService _storage = StorageService.instance;

  // ── 1. Register a new user ─────────────────────────────────
  // Sends OTP on success (201). Throws ApiException on error.
  Future<void> register({
    required String phoneNumber,
    required String fullName,
    required List<String> roles,
    String? password,
    String preferredLanguage = 'ur',
    String? province,
    String? district,
  }) async {
    final body = <String, dynamic>{
      'phone_number':      phoneNumber,
      'full_name':         fullName,
      'roles':             roles,
      'preferred_language': preferredLanguage,
      if (password  != null) 'password': password,
      if (province  != null) 'province': province,
      if (district  != null) 'district': district,
    };

    await _api.post('/api/v1/auth/register', body, auth: false);

    // Save phone locally so OTP screen can read it
    await _storage.savePhoneNumber(phoneNumber);
  }

  // ── 2. Login — returns tokens instantly (password login) ───
  // or {"message":"OTP sent"} when password is absent/wrong.
  // Returns true if tokens were issued, false if OTP was sent.
  Future<bool> login({
    required String phoneNumber,
    String? password,
  }) async {
    final body = <String, dynamic>{
      'phone_number': phoneNumber,
      if (password != null) 'password': password,
    };

    final res = await _api.post('/api/v1/auth/login', body, auth: false);

    // Save phone locally
    await _storage.savePhoneNumber(phoneNumber);

    // If the server returned tokens, persist them and return true
    if (res is Map && res.containsKey('access_token')) {
      final authRes = AuthResponse.fromJson(res as Map<String, dynamic>);
      await _persistAuth(authRes);
      return true; // logged in via password — no OTP needed
    }

    // Otherwise the server sent an OTP → caller should show OTP screen
    return false;
  }

  // ── 3. Verify OTP ──────────────────────────────────────────
  Future<AuthResponse> verifyOtp(String phoneNumber, String otp) async {
    final res = await _api.post(
      '/api/v1/auth/verify-otp',
      {
        'phone_number': phoneNumber,
        'otp':          otp,
      },
      auth: false,
    );

    if (res == null) {
      throw ApiException(200, 'Server returned empty response after OTP verification.');
    }

    final Map<String, dynamic> json = res as Map<String, dynamic>;

    // Debug: log actual response keys to understand backend shape
    // ignore: avoid_print
    print('[ZaraiLink] verify-otp response keys: ${json.keys.toList()}');

    // Normalise: backend may nest tokens inside a "session" key (Supabase pattern)
    final Map<String, dynamic> flat = _flattenAuthResponse(json, phoneNumber);

    try {
      final authRes = AuthResponse.fromJson(flat);

      // Validate we actually got a usable token
      if (authRes.accessToken.isEmpty) {
        // ignore: avoid_print
        print('[ZaraiLink] EMPTY access_token. Full raw JSON: $json');
        throw ApiException(200,
          'Login succeeded but no access token was returned. '
          'Raw keys: ${json.keys.toList()}');
      }

      await _persistAuth(authRes);
      return authRes;
    } catch (e) {
      // ignore: avoid_print
      print('[ZaraiLink] AuthResponse.fromJson failed. Raw JSON: $json');
      throw ApiException(200, 'Session parse error: $e');
    }
  }

  /// Flattens Supabase-style nested auth responses into a single map.
  /// Handles both flat `{access_token, user}` and nested `{session: {access_token}, user}`.
  Map<String, dynamic> _flattenAuthResponse(Map<String, dynamic> json, String phoneNumber) {
    final result = Map<String, dynamic>.from(json);

    // Lift tokens out of a "session" wrapper if present
    final session = json['session'];
    if (session is Map<String, dynamic>) {
      result['access_token']  ??= session['access_token'];
      result['refresh_token'] ??= session['refresh_token'];
      result['token_type']    ??= session['token_type'];
    }

    // Some backends return `token` instead of `access_token`
    result['access_token']  ??= json['token'];
    result['refresh_token'] ??= json['refresh_token'] ?? json['refreshToken'];

    // If user is missing, try to build minimal user from top-level fields
    if (!result.containsKey('user') || result['user'] == null) {
      result['user'] = {
        'id':           json['user_id'] ?? json['id'] ?? '',
        'full_name':    json['full_name'] ?? json['name'] ?? '',
        'roles':        json['roles'] ?? [json['role'] ?? 'buyer'],
        'phone_number': json['phone_number'] ?? phoneNumber,
      };
    }

    return result;
  }

  // ── 4. Refresh access token ────────────────────────────────
  Future<void> refreshToken() async {
    final refreshToken = await _storage.getRefreshToken();
    if (refreshToken == null) throw Exception('No refresh token stored');

    final res = await _api.post(
      '/api/v1/auth/refresh',
      {'refresh_token': refreshToken},
      auth: false,
    );

    if (res is Map && res.containsKey('access_token')) {
      final prefs = await _storage.prefsInstance;
      await prefs.setString('access_token',  res['access_token']  as String);
      if (res.containsKey('refresh_token')) {
        await prefs.setString('refresh_token', res['refresh_token'] as String);
      }
    }
  }

  // ── Get real full name from storage (set by _persistAuth) ──
  /// Returns the full_name saved after the last successful auth.
  /// This reflects the value fetched from /users/me, not the OTP response.
  Future<String?> getRealFullName() => _storage.getUserName();

  // ── Logout ──────────────────────────────────────────────────
  Future<void> logout() async {
    await _storage.clearAll();
  }

  // ── Private: persist tokens + user info ────────────────────
  Future<void> _persistAuth(AuthResponse authRes) async {
    // 1. Save tokens first so API client can use them immediately
    await _storage.saveAuthData(
      accessToken:  authRes.accessToken,
      refreshToken: authRes.refreshToken,
      userId:       authRes.user.id,
      userRoles:    authRes.user.roles,
      userName:     authRes.user.fullName,
      phoneNumber:  authRes.user.phoneNumber,
    );

    // 2. Fetch real profile from backend to get correct role + real name
    try {
      final profile = await _api.get('/api/v1/users/me');
      if (profile is Map<String, dynamic>) {
        final String realFullName = (profile['full_name'] as String?)?.trim() ?? authRes.user.fullName;
        
        // Properly parse roles: check 'roles' array, then 'role' string, fallback to authRes
        List<String> realRoles = authRes.user.roles;
        if (profile['roles'] is List) {
          realRoles = (profile['roles'] as List).map((e) => e.toString()).toList();
        } else if (profile['role'] != null) {
          realRoles = [profile['role'].toString()];
        }

        await _storage.saveAuthData(
          accessToken:  authRes.accessToken,
          refreshToken: authRes.refreshToken,
          userId:       authRes.user.id,
          userRoles:    realRoles,
          userName:     realFullName,
          phoneNumber:  authRes.user.phoneNumber,
        );
      }
    } catch (e) {
      // /users/me failed — tokens are still saved; name may be placeholder
      print('[ZaraiLink] Failed to fetch real profile during login: $e');
    }
  }
}
