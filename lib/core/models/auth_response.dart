class AuthUser {
  final String id;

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


  String get primaryRole => roles.isNotEmpty ? roles.first : 'buyer';


  bool get isFarmer => roles.contains('farmer');


  bool get isBuyer => roles.contains('buyer');

  factory AuthUser.fromJson(Map<String, dynamic> json) {

    final rawRoles = json['roles'];
    final List<String> roles = rawRoles is List
        ? rawRoles.map((e) => e.toString()).toList()
        : (json['role'] != null ? [json['role'].toString()] : ['buyer']);

    return AuthUser(

      id:                (json['id'] as String?) ?? (json['user_id'] as String?) ?? '',
      roles:             roles,
      fullName:          (json['full_name'] as String?) ?? (json['name'] as String?) ?? '',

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
