import 'package:shared_preferences/shared_preferences.dart';


class StorageService {
  StorageService._();
  static final StorageService instance = StorageService._();

  static const _keyAccessToken  = 'access_token';
  static const _keyRefreshToken = 'refresh_token';
  static const _keyUserId       = 'user_id';
  static const _keyUserRoles    = 'user_roles';
  static const _keyUserName     = 'user_name';
  static const _keyPhoneNumber  = 'phone_number';

  Future<SharedPreferences> get _prefs => SharedPreferences.getInstance();


  Future<SharedPreferences> get prefsInstance => _prefs;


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


  Future<void> saveUserId(String id) async {
    final prefs = await _prefs;
    await prefs.setString(_keyUserId, id);
  }


  Future<void> savePhoneNumber(String phone) async {
    final prefs = await _prefs;
    await prefs.setString(_keyPhoneNumber, phone);
  }


  Future<void> saveUserName(String name) async {
    final prefs = await _prefs;
    await prefs.setString(_keyUserName, name);
  }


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


  Future<List<String>> getUserRoles() async {
    final raw = (await _prefs).getString(_keyUserRoles);
    if (raw == null || raw.isEmpty) return [];
    return raw.split(',');
  }


  Future<String?> getPrimaryRole() async {
    final roles = await getUserRoles();
    return roles.isNotEmpty ? roles.first : null;
  }


  Future<String?> getActiveRole() async {
    final activeRole = (await _prefs).getString('active_role');
    if (activeRole != null && activeRole.isNotEmpty) return activeRole;
    return getPrimaryRole();
  }


  Future<bool> isLoggedIn() async =>
      (await _prefs).containsKey(_keyAccessToken);


  Future<bool> isFarmer() async => (await getUserRoles()).contains('farmer');


  Future<bool> isBuyer() async => (await getUserRoles()).contains('buyer');


  Future<bool> canBuy() async {
    final roles = await getUserRoles();
    return roles.contains('buyer') || roles.contains('farmer');
  }


  /// Ends the session: removes only what belongs to the signed-in user.
  /// Settings of the phone (language, photo-guide choice, saved weather)
  /// stay, so logging out or an expired token no longer resets the app to
  /// Urdu.
  Future<void> clearAll() async {
    final prefs = await _prefs;
    await Future.wait([
      for (final k in [
        _keyAccessToken,
        _keyRefreshToken,
        _keyUserId,
        _keyUserRoles,
        _keyUserName,
        _keyPhoneNumber,
        'active_role',
      ])
        prefs.remove(k),
    ]);
  }
}
