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
  static const _keyUserRole     = 'user_role';
  static const _keyUserName     = 'user_name';
  static const _keyPhoneNumber  = 'phone_number';

  Future<SharedPreferences> get _prefs => SharedPreferences.getInstance();

  // ── Save all auth data after login / OTP verify ────────────
  Future<void> saveAuthData({
    required String accessToken,
    required String refreshToken,
    required String userId,
    required String userRole,
    required String userName,
    String? phoneNumber,
  }) async {
    final prefs = await _prefs;
    await Future.wait([
      prefs.setString(_keyAccessToken,  accessToken),
      prefs.setString(_keyRefreshToken, refreshToken),
      prefs.setString(_keyUserId,       userId),
      prefs.setString(_keyUserRole,     userRole),
      prefs.setString(_keyUserName,     userName),
      if (phoneNumber != null)
        prefs.setString(_keyPhoneNumber, phoneNumber),
    ]);
  }

  // ── Save phone number (before OTP) ─────────────────────────
  Future<void> savePhoneNumber(String phone) async {
    final prefs = await _prefs;
    await prefs.setString(_keyPhoneNumber, phone);
  }

  // ── Getters ─────────────────────────────────────────────────
  Future<String?> getAccessToken()  async =>
      (await _prefs).getString(_keyAccessToken);
  Future<String?> getRefreshToken() async =>
      (await _prefs).getString(_keyRefreshToken);
  Future<String?> getUserId()       async =>
      (await _prefs).getString(_keyUserId);
  Future<String?> getUserRole()     async =>
      (await _prefs).getString(_keyUserRole);
  Future<String?> getUserName()     async =>
      (await _prefs).getString(_keyUserName);
  Future<String?> getPhoneNumber()  async =>
      (await _prefs).getString(_keyPhoneNumber);

  // ── Check if logged in ──────────────────────────────────────
  Future<bool> isLoggedIn() async =>
      (await _prefs).containsKey(_keyAccessToken);

  // ── Role helpers ─────────────────────────────────────────────
  /// True when the stored role is 'farmer'.
  Future<bool> isFarmer() async => (await getUserRole()) == 'farmer';

  /// True when the stored role is 'buyer'.
  Future<bool> isBuyer() async => (await getUserRole()) == 'buyer';

  /// Farmers get full buyer access as well (dual-role business rule).
  /// NOTE: The backend currently stores a single role ('farmer' | 'buyer').
  /// This helper encapsulates the dual-role logic on the client side so all
  /// screens can call canBuy() without knowing the underlying rule.
  /// TODO: Ask backend team to expose a 'permissions' array in /api/v1/users/me
  ///       once multi-role is supported server-side.
  Future<bool> canBuy() async {
    final role = await getUserRole();
    return role == 'buyer' || role == 'farmer';
  }

  // ── Clear all on logout ─────────────────────────────────────
  Future<void> clearAll() async => (await _prefs).clear();
}
