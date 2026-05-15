// ============================================================
// Auth Response Models
// ============================================================

class AuthUser {
  final String id;

  /// The API returns `roles` as an array, e.g. ["farmer"] or ["buyer"].
  final List<String> roles;

  final String fullName;
  final String? phoneNumber;
  final String? province;
  final String? district;
  final String? preferredLanguage;

  const AuthUser({
    required this.id,
    required this.roles,
    required this.fullName,
    this.phoneNumber,
    this.province,
    this.district,
    this.preferredLanguage,
  });

  /// Returns the first role in the list ('farmer' | 'buyer') for UI decisions.
  String get primaryRole => roles.isNotEmpty ? roles.first : 'buyer';

  /// Convenience: does this user have the farmer role?
  bool get isFarmer => roles.contains('farmer');

  /// Convenience: does this user have the buyer role?
  bool get isBuyer => roles.contains('buyer');

  factory AuthUser.fromJson(Map<String, dynamic> json) {
    // API returns `roles` as List<dynamic>
    final rawRoles = json['roles'];
    final List<String> roles = rawRoles is List
        ? rawRoles.map((e) => e.toString()).toList()
        : (json['role'] != null ? [json['role'].toString()] : ['buyer']);

    return AuthUser(
      // id may be absent in some responses — default to empty string
      id:                (json['id'] as String?) ?? (json['user_id'] as String?) ?? '',
      roles:             roles,
      fullName:          (json['full_name'] as String?) ?? (json['name'] as String?) ?? '',
      // server sends 'phone' not 'phone_number' in the user object
      phoneNumber:       (json['phone_number'] as String?) ?? (json['phone'] as String?),
      province:          json['province'] as String?,
      district:          json['district'] as String?,
      preferredLanguage: json['preferred_language'] as String?,
    );
  }
}

class AuthResponse {
  final String accessToken;
  final String refreshToken;
  final String tokenType;
  final AuthUser user;

  const AuthResponse({
    required this.accessToken,
    required this.refreshToken,
    required this.tokenType,
    required this.user,
  });

  factory AuthResponse.fromJson(Map<String, dynamic> json) {
    return AuthResponse(
      accessToken:  ((json['access_token']  as String?) ?? '').trim(),
      refreshToken: ((json['refresh_token'] as String?) ?? '').trim(),
      tokenType:    ((json['token_type']    as String?) ?? 'bearer').trim(),
      user: json['user'] is Map<String, dynamic>
          ? AuthUser.fromJson(json['user'] as Map<String, dynamic>)
          : AuthUser(id: '', roles: ['buyer'], fullName: ''),
    );
  }
}
