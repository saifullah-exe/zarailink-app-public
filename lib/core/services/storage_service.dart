import 'package:shared_preferences/shared_preferences.dart';

// ============================================================
// Storage Service — persists tokens and user info locally
// ============================================================

class StorageService {
  StorageService._();
  static final StorageService instance = StorageService._();

  static const _keyAccessToken  = 'access_token';
  static const _keyRefreshToken = 'refresh_token';
  static const _keyUserId       = 'user_id';
  // Stored as a comma-separated string, e.g. "farmer" or "farmer,buyer"
  static const _keyUserRoles    = 'user_roles';
  static const _keyUserName     = 'user_name';
  static const _keyPhoneNumber  = 'phone_number';

  Future<SharedPreferences> get _prefs => SharedPreferences.getInstance();

  /// Exposes the raw SharedPreferences instance for one-off writes
  /// (e.g. token refresh in AuthRepository).
  Future<SharedPreferences> get prefsInstance => _prefs;

  // ── Save all auth data after login / OTP verify ────────────
  Future<void> saveAuthData({
    required String accessToken,
    required String refreshToken,
    required String userId,
    required List<String> userRoles,
    required String userName,
    String? phoneNumber,
    String? activeRole,
  }) async {
    final prefs = await _prefs;
    await Future.wait([
      prefs.setString(_keyAccessToken,  accessToken),
      prefs.setString(_keyRefreshToken, refreshToken),
      prefs.setString(_keyUserId,       userId),
      prefs.setString(_keyUserRoles,    userRoles.join(',')),
      prefs.setString(_keyUserName,     userName),
      if (phoneNumber != null)
        prefs.setString(_keyPhoneNumber, phoneNumber),
      if (activeRole != null)
        prefs.setString('active_role', activeRole),
    ]);
  }

  // ── Save phone number (before OTP) ─────────────────────────
  Future<void> savePhoneNumber(String phone) async {
    final prefs = await _prefs;
    await prefs.setString(_keyPhoneNumber, phone);
  }

  // ── Save user name (during buyer signup) ────────────────────
  Future<void> saveUserName(String name) async {
    final prefs = await _prefs;
    await prefs.setString(_keyUserName, name);
  }

  // ── Getters ─────────────────────────────────────────────────
  Future<String?> getAccessToken()  async =>
      (await _prefs).getString(_keyAccessToken);
  Future<String?> getRefreshToken() async =>
      (await _prefs).getString(_keyRefreshToken);
  Future<String?> getUserId()       async =>
      (await _prefs).getString(_keyUserId);
  Future<String?> getUserName()     async =>
      (await _prefs).getString(_keyUserName);
  Future<String?> getPhoneNumber()  async =>
      (await _prefs).getString(_keyPhoneNumber);

  /// Returns the persisted roles as a List, e.g. ['farmer'] or ['buyer'].
  Future<List<String>> getUserRoles() async {
    final raw = (await _prefs).getString(_keyUserRoles);
    if (raw == null || raw.isEmpty) return [];
    return raw.split(',');
  }

  /// Returns the primary (first) role, or null if none stored.
  Future<String?> getPrimaryRole() async {
    final roles = await getUserRoles();
    return roles.isNotEmpty ? roles.first : null;
  }

  /// Returns the active role that the user logged in as, defaulting to primary role.
  Future<String?> getActiveRole() async {
    final activeRole = (await _prefs).getString('active_role');
    if (activeRole != null && activeRole.isNotEmpty) return activeRole;
    return getPrimaryRole();
  }

  // ── Check if logged in ──────────────────────────────────────
  Future<bool> isLoggedIn() async =>
      (await _prefs).containsKey(_keyAccessToken);

  // ── Role helpers ─────────────────────────────────────────────
  /// True when the stored roles include 'farmer'.
  Future<bool> isFarmer() async => (await getUserRoles()).contains('farmer');

  /// True when the stored roles include 'buyer'.
  Future<bool> isBuyer() async => (await getUserRoles()).contains('buyer');

  /// Farmers get full buyer access as well (dual-role business rule).
  Future<bool> canBuy() async {
    final roles = await getUserRoles();
    return roles.contains('buyer') || roles.contains('farmer');
  }

  // ── Clear all on logout ─────────────────────────────────────
  Future<void> clearAll() async => (await _prefs).clear();
}
