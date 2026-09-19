import 'package:zarailink_app/core/models/auth_response.dart';
import 'package:zarailink_app/core/services/api_service.dart';
import 'package:zarailink_app/core/services/storage_service.dart';

class AuthRepository {
  AuthRepository._();
  static final AuthRepository instance = AuthRepository._();

  final ApiClient _api = ApiClient.instance;
  final StorageService _storage = StorageService.instance;

  // ── 1. Farmer Signup ───────────────────────────────────────
  // Returns void on 201. Server sends OTP to the phone.
  // Throws ApiException(409) if phone already registered.
  Future<void> farmerSignup({
    required String phoneNumber,
    required String fullName,
    String preferredLanguage = 'ur',
    String? province,
    String? district,
  }) async {
    final body = <String, dynamic>{
      'phone_number': phoneNumber,
      'full_name': fullName,
      'preferred_language': preferredLanguage,
      if (province != null) 'province': province,
      if (district != null) 'district': district,
    };

    await _api.post('/api/v1/auth/farmer/signup', body, auth: false);
    await _storage.savePhoneNumber(phoneNumber);
  }

  // ── 2. Farmer Login ────────────────────────────────────────
  // Returns void on 200. Server sends OTP to the phone.
  // Throws ApiException(404) if not registered.
  // Throws ApiException(403) if user has only buyer role.
  Future<void> farmerLogin({required String phoneNumber}) async {
    await _api.post('/api/v1/auth/farmer/login', {
      'phone_number': phoneNumber,
    }, auth: false);
    await _storage.savePhoneNumber(phoneNumber);
  }

  // ── 3. Farmer Verify OTP ────────────────────────────────────
  // Returns AuthResponse with tokens + user info.
  // Throws ApiException(401) if OTP invalid/expired.
  Future<AuthResponse> farmerVerifyOtp(String phoneNumber, String otp) async {
    final res = await _api.post('/api/v1/auth/farmer/verify-otp', {
      'phone_number': phoneNumber,
      'otp': otp,
    }, auth: false);

    if (res == null) {
      throw ApiException(
        200,
        'Server returned empty response after OTP verification.',
      );
    }

    final json = res as Map<String, dynamic>;
    final flat = _flattenAuthResponse(json, phoneNumber, defaultRole: 'farmer');
    try {
      final authRes = AuthResponse.fromJson(flat);
      if (authRes.accessToken.isEmpty) {
        throw ApiException(
          200,
          'Login succeeded but no access token was returned.',
        );
      }
      await _persistAuth(authRes, activeRole: 'farmer');
      return authRes;
    } catch (e) {
      throw ApiException(200, 'Session parse error: $e');
    }
  }

  // ── 4. Buyer Signup ────────────────────────────────────────
  // Per authentication_flow.md, POST /buyer/signup should return tokens (201).
  // However, the server may still send OTP instead of tokens.
  //
  // Returns:
  //   AuthResponse — server returned tokens directly (log in immediately)
  //   null         — server sent OTP instead (proceed to OTP screen)
  //
  // Throws ApiException(409) if phone already registered.
  Future<AuthResponse?> buyerSignup({
    required String phoneNumber,
    required String fullName,
    required String password,
    String? province,
    String? district,
  }) async {
    final body = <String, dynamic>{
      'phone_number': phoneNumber,
      'full_name': fullName,
      'password': password,
      if (province != null) 'province': province,
      if (district != null) 'district': district,
    };

    final res = await _api.post('/api/v1/auth/buyer/signup', body, auth: false);
    await _storage.savePhoneNumber(phoneNumber);
    await _storage.saveUserName(fullName);

    // If server returns null body or a message-only body → OTP was sent
    if (res == null) return null;

    final json = res as Map<String, dynamic>;

    // Check whether any token is present before attempting to parse
    final hasToken =
        json.containsKey('access_token') ||
        json.containsKey('token') ||
        (json['session'] is Map && json['session']['access_token'] != null);

    if (!hasToken) {
      // Server sent a confirmation message (OTP flow) rather than tokens
      return null;
    }

    final flat = _flattenAuthResponse(json, phoneNumber, defaultRole: 'buyer');
    try {
      final authRes = AuthResponse.fromJson(flat);
      if (authRes.accessToken.isEmpty) return null; // treat as OTP sent
      await _persistAuth(authRes, activeRole: 'buyer');
      return authRes;
    } catch (_) {
      return null; // parse failed — fall back to OTP flow
    }
  }

  // ── 4b. Buyer Verify OTP ─────────────────────────────────────
  // Used when buyer signup sends OTP instead of tokens.
  // Verifies OTP and returns tokens.
  Future<AuthResponse> buyerVerifyOtp(String phoneNumber, String otp) async {
    final res = await _api.post('/api/v1/auth/buyer/verify-otp', {
      'phone_number': phoneNumber,
      'otp': otp,
    }, auth: false);

    if (res == null) {
      throw ApiException(
        200,
        'Server returned empty response after buyer OTP verification.',
      );
    }

    final json = res as Map<String, dynamic>;
    final flat = _flattenAuthResponse(json, phoneNumber, defaultRole: 'buyer');
    try {
      final authRes = AuthResponse.fromJson(flat);
      if (authRes.accessToken.isEmpty) {
        throw ApiException(
          200,
          'Verification succeeded but no access token was returned.',
        );
      }
      await _persistAuth(authRes, activeRole: 'buyer');
      return authRes;
    } catch (e) {
      throw ApiException(200, 'Session parse error: $e');
    }
  }

  // ── 5. Buyer Login ─────────────────────────────────────────
  // Returns AuthResponse with tokens directly.
  // Throws ApiException(404) if not registered.
  // Throws ApiException(403) if not a buyer.
  // Throws ApiException(401) if wrong password.
  Future<AuthResponse> buyerLogin({
    required String phoneNumber,
    required String password,
  }) async {
    final res = await _api.post('/api/v1/auth/buyer/login', {
      'phone_number': phoneNumber,
      'password': password,
    }, auth: false);

    if (res == null) {
      throw ApiException(
        200,
        'Server returned empty response after buyer login.',
      );
    }

    final json = res as Map<String, dynamic>;
    final flat = _flattenAuthResponse(json, phoneNumber, defaultRole: 'buyer');
    try {
      final authRes = AuthResponse.fromJson(flat);
      if (authRes.accessToken.isEmpty) {
        throw ApiException(
          200,
          'Login succeeded but no access token was returned.',
        );
      }
      await _storage.savePhoneNumber(phoneNumber);
      await _persistAuth(authRes, activeRole: 'buyer');
      return authRes;
    } catch (e) {
      throw ApiException(200, 'Session parse error: $e');
    }
  }

  // ── 6. Upgrade to Buyer ────────────────────────────────────
  Future<void> upgradeToBuyer({required String password}) async {
    await _api.post('/api/v1/auth/upgrade-to-buyer', {
      'password': password,
    }, auth: true);
  }

  // ── 7. Upgrade to Farmer ───────────────────────────────────
  Future<void> upgradeToFarmer({String? province, String? district}) async {
    final body = <String, dynamic>{};
    if (province != null) body['province'] = province;
    if (district != null) body['district'] = district;
    
    await _api.post('/api/v1/auth/upgrade-to-farmer', body, auth: true);
  }

  // ── 8. Refresh access token ────────────────────────────────
  Future<void> refreshToken() async {
    final refreshToken = await _storage.getRefreshToken();
    if (refreshToken == null) throw Exception('No refresh token stored');

    final res = await _api.post('/api/v1/auth/refresh', {
      'refresh_token': refreshToken,
    }, auth: false);

    if (res is Map && res.containsKey('access_token')) {
      final prefs = await _storage.prefsInstance;
      await prefs.setString('access_token', res['access_token'] as String);
      if (res.containsKey('refresh_token')) {
        await prefs.setString('refresh_token', res['refresh_token'] as String);
      }
    }
  }

  // ── 7. Logout ──────────────────────────────────────────────
  Future<void> logout() async {
    await _storage.clearAll();
  }

  // ── Get real full name from storage ────────────────────────
  Future<String?> getRealFullName() => _storage.getUserName();

  // ── Private: flatten auth response ─────────────────────────
  /// Handles both flat `{access_token, user}` and nested `{session: {access_token}, user}`.
  /// Also handles the verify-otp shape: `{access_token, refresh_token, user_id, user: {id, phone}}`
  Map<String, dynamic> _flattenAuthResponse(
    Map<String, dynamic> json,
    String phoneNumber, {
    required String defaultRole,
  }) {
    final result = Map<String, dynamic>.from(json);

    // Lift tokens out of a "session" wrapper if present (Supabase pattern)
    final session = json['session'];
    if (session is Map<String, dynamic>) {
      result['access_token'] ??= session['access_token'];
      result['refresh_token'] ??= session['refresh_token'];
      result['token_type'] ??= session['token_type'];
    }

    // Handle `token` alias
    result['access_token'] ??= json['token'];
    result['refresh_token'] ??= json['refresh_token'] ?? json['refreshToken'];

    // If user is missing or minimal, build a full user object
    final existingUser = result['user'];
    if (existingUser == null || existingUser is! Map<String, dynamic>) {
      result['user'] = {
        'id': json['user_id'] ?? json['id'] ?? '',
        'full_name': json['full_name'] ?? json['name'] ?? '',
        'roles': json['roles'] ?? [defaultRole],
        'phone_number': json['phone_number'] ?? json['phone'] ?? phoneNumber,
      };
    } else {
      // user exists but may be missing fields (e.g. verify-otp returns {id, phone})
      final u = Map<String, dynamic>.from(existingUser);
      u['full_name'] ??= json['full_name'] ?? json['name'] ?? '';
      u['roles'] ??= json['roles'] ?? [defaultRole];
      u['phone_number'] ??= u['phone'] ?? json['phone_number'] ?? phoneNumber;
      if (u['id'] == null || (u['id'] as String).isEmpty) {
        u['id'] = json['user_id'] ?? json['id'] ?? '';
      }
      result['user'] = u;
    }

    return result;
  }

  // ── Private: persist tokens + fetch real profile ────────────
  Future<void> _persistAuth(
    AuthResponse authRes, {
    required String activeRole,
  }) async {
    // 1. Save tokens immediately so API client can use them
    await _storage.saveAuthData(
      accessToken: authRes.accessToken,
      refreshToken: authRes.refreshToken,
      userId: authRes.user.id,
      userRoles: authRes.user.roles,
      userName: authRes.user.fullName,
      phoneNumber: authRes.user.phoneNumber,
      activeRole: activeRole,
    );

    // 2. Fetch real profile from backend to get correct name & roles
    try {
      final profile = await _api.get('/api/v1/users/me');
      if (profile is Map<String, dynamic>) {
        final String realFullName =
            (profile['full_name'] as String?)?.trim() ?? authRes.user.fullName;

        List<String> realRoles = authRes.user.roles;
        if (profile['roles'] is List) {
          realRoles = (profile['roles'] as List)
              .map((e) => e.toString())
              .toList();
        } else if (profile['role'] != null) {
          realRoles = [profile['role'].toString()];
        }

        await _storage.saveAuthData(
          accessToken: authRes.accessToken,
          refreshToken: authRes.refreshToken,
          userId: authRes.user.id,
          userRoles: realRoles,
          userName: realFullName,
          phoneNumber: authRes.user.phoneNumber,
          activeRole: activeRole,
        );
      }
    } catch (_) {
      await _storage.saveAuthData(
        accessToken: authRes.accessToken,
        refreshToken: authRes.refreshToken,
        userId: authRes.user.id,
        userRoles: authRes.user.roles,
        userName: authRes.user.fullName,
        phoneNumber: authRes.user.phoneNumber,
        activeRole: activeRole,
      );
      // /users/me failed — tokens are still saved; continue with what we have
    }
  }
}
