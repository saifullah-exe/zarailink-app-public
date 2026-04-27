// ============================================================
// Auth Response Models
// ============================================================

class AuthUser {
  final String id;
  final String role;
  final String fullName;
  final String? phoneNumber;
  final String? email;

  const AuthUser({
    required this.id,
    required this.role,
    required this.fullName,
    this.phoneNumber,
    this.email,
  });

  factory AuthUser.fromJson(Map<String, dynamic> json) {
    return AuthUser(
      id:          json['id'] as String,
      role:        json['role'] as String,
      fullName:    (json['full_name'] as String?) ?? '',
      phoneNumber: json['phone_number'] as String?,
      email:       json['email'] as String?,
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
      accessToken:  json['access_token']  as String,
      refreshToken: json['refresh_token'] as String,
      tokenType:    json['token_type']    as String,
      user:         AuthUser.fromJson(json['user'] as Map<String, dynamic>),
    );
  }
}
