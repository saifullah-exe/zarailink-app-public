import 'package:zarailink_app/core/models/auth_response.dart';
import 'package:zarailink_app/core/services/api_service.dart';
import 'package:zarailink_app/core/services/storage_service.dart';

class AuthRepository {
  AuthRepository._();
  static final AuthRepository instance = AuthRepository._();

  final ApiClient _api = ApiClient.instance;
  final StorageService _storage = StorageService.instance;

  // ── Register / Initiate Login ──────────────────────────────
  // The UI only asks for phone number initially.
  // We will try to register with dummy data. If it fails due to conflict (409),
  // it means the user already exists, which is fine, we just proceed to OTP.
  // In a real production scenario, the backend would have a dedicated 'send-otp' endpoint.
  Future<void> requestOtp(String phoneNumber, {String role = 'farmer'}) async {
    try {
      await _api.post(
        '/api/v1/auth/register',
        {
          'phone_number': phoneNumber,
          'password': 'DefaultPassword123!', // Placeholder; OTP-only flow
          'full_name': 'New User',           // Updated later in ProfileSetupScreen
          'role': role,
        },
        auth: false,
      );
    } on ApiException catch (e) {
      if (e.statusCode == 409) {
        // User already exists. That's fine, we will just login/verify-otp.
        // For now, we simulate OTP sent.
      } else {
        rethrow;
      }
    }
    // Save phone number locally to be used in OTP screen
    await _storage.savePhoneNumber(phoneNumber);
  }

  // ── Verify OTP ─────────────────────────────────────────────
  Future<AuthResponse> verifyOtp(String phoneNumber, String otp) async {
    final res = await _api.post(
      '/api/v1/auth/verify-otp',
      {
        'phone_number': phoneNumber,
        'otp': otp,
      },
      auth: false,
    );

    final authRes = AuthResponse.fromJson(res);

    // Save tokens and user info
    await _storage.saveAuthData(
      accessToken: authRes.accessToken,
      refreshToken: authRes.refreshToken,
      userId: authRes.user.id,
      userRole: authRes.user.role,
      userName: authRes.user.fullName,
      phoneNumber: authRes.user.phoneNumber,
    );

    return authRes;
  }
  
  // ── Logout ──────────────────────────────────────────────────
  Future<void> logout() async {
    await _storage.clearAll();
  }
}
