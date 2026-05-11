import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:zarailink_app/core/models/auth_response.dart';
import 'package:zarailink_app/core/services/api_service.dart';
import 'package:zarailink_app/core/services/storage_service.dart';
import 'package:zarailink_app/features/auth/repositories/auth_repository.dart';

// ============================================================
// Auth State
// ============================================================

class AuthState {
  final bool isLoading;
  final String? error;

  /// Role chosen on RoleSelectionScreen ('farmer' | 'buyer').
  final String selectedRole;

  /// Phone number entered on PhoneEntryScreen.
  final String? phoneNumber;

  /// True after requestOtp() / login() results in OTP being sent
  /// → triggers navigation to OTP screen.
  final bool isOtpSent;

  /// True after verifyOtp() succeeds → triggers navigation to Profile screen.
  final bool isVerified;

  /// True after password-login succeeds (no OTP needed)
  /// → triggers navigation directly to main app.
  final bool isLoggedInViaPassword;

  /// True if the user was just registered during this session.
  final bool isNewUser;

  /// Populated after a successful OTP verification.
  final AuthUser? user;

  /// True if the user's profile is complete (has a real name, not 'New User').
  /// Used by OtpVerificationScreen to decide: ProfileSetup vs MainPage.
  final bool profileComplete;

  const AuthState({
    this.isLoading = false,
    this.error,
    this.selectedRole = 'farmer',
    this.phoneNumber,
    this.isOtpSent = false,
    this.isVerified = false,
    this.isLoggedInViaPassword = false,
    this.isNewUser = false,
    this.profileComplete = false,
    this.user,
  });

  AuthState copyWith({
    bool? isLoading,
    String? error,
    bool clearError = false,
    String? selectedRole,
    String? phoneNumber,
    bool? isOtpSent,
    bool? isVerified,
    bool? isLoggedInViaPassword,
    bool? isNewUser,
    bool? profileComplete,
    AuthUser? user,
  }) {
    return AuthState(
      isLoading:             isLoading             ?? this.isLoading,
      error:                 clearError            ? null : (error ?? this.error),
      selectedRole:          selectedRole          ?? this.selectedRole,
      phoneNumber:           phoneNumber           ?? this.phoneNumber,
      isOtpSent:             isOtpSent             ?? this.isOtpSent,
      isVerified:            isVerified            ?? this.isVerified,
      isLoggedInViaPassword: isLoggedInViaPassword ?? this.isLoggedInViaPassword,
      isNewUser:             isNewUser             ?? this.isNewUser,
      profileComplete:       profileComplete       ?? this.profileComplete,
      user:                  user                  ?? this.user,
    );
  }
}

// ============================================================
// Auth Notifier
// ============================================================

class AuthNotifier extends Notifier<AuthState> {
  @override
  AuthState build() => const AuthState();

  // ── Select role (RoleSelectionScreen) ──────────────────────
  void selectRole(String role) {
    state = state.copyWith(selectedRole: role);
  }

  // ── Request OTP / Register (PhoneEntryScreen) ───────────────
  // Strategy:
  //  1. Try POST /auth/login with phone only.
  //     - If the user exists, the server sends OTP → isOtpSent = true.
  //  2. If the server returns 404 (user not found), attempt
  //     POST /auth/register with phone + role and a placeholder name.
  //     The profile is fully filled in on ProfileSetupScreen.
  Future<void> requestOtp(String phoneNumber) async {
    state = state.copyWith(
      isLoading: true,
      clearError: true,
      isOtpSent: false,
      isNewUser: false,
      phoneNumber: phoneNumber,
    );
    try {
      // Try login first (covers returning users)
      await AuthRepository.instance.login(phoneNumber: phoneNumber);
      // login() always returns false here (no password → OTP sent)
      state = state.copyWith(isLoading: false, isOtpSent: true, isNewUser: false);
    } on ApiException catch (e) {
      if (e.statusCode == 404) {
        // New user — register them
        try {
          final List<String> rolesToAssign = state.selectedRole == 'farmer' 
              ? ['farmer', 'buyer'] 
              : [state.selectedRole];
              
          await AuthRepository.instance.register(
            phoneNumber: phoneNumber,
            fullName:    'New User', // Updated later in ProfileSetupScreen
            roles:       rolesToAssign,
          );
          state = state.copyWith(isLoading: false, isOtpSent: true, isNewUser: true);
        } catch (regErr) {
          state = state.copyWith(
            isLoading: false,
            error: _friendlyError(regErr),
          );
        }
      } else {
        state = state.copyWith(
          isLoading: false,
          error: _friendlyError(e),
        );
      }
    } catch (e) {
      state = state.copyWith(
        isLoading: false,
        error: _friendlyError(e),
      );
    }
  }

  // ── Login with password (buyer login screen) ────────────────
  // ✔ Correct password → tokens returned immediately → isLoggedInViaPassword.
  // ✗ Wrong password  → 400/401 → show "Incorrect password" (NOT "Invalid OTP").
  // ✗ User not found  → 404 → tell them to sign up.
  Future<void> loginWithPassword(String phoneNumber, String password) async {
    state = state.copyWith(
      isLoading: true,
      clearError: true,
      isOtpSent: false,
      isLoggedInViaPassword: false,
      phoneNumber: phoneNumber,
    );
    try {
      final gotTokens = await AuthRepository.instance.login(
        phoneNumber: phoneNumber,
        password: password,
      );
      if (gotTokens) {
        // Password correct — tokens persisted, go straight to dashboard
        state = state.copyWith(isLoading: false, isLoggedInViaPassword: true);
      } else {
        // Server sent OTP as fallback (password not set on the account)
        state = state.copyWith(isLoading: false, isOtpSent: true);
      }
    } on ApiException catch (e) {
      // Use buyer-login specific messages — NOT the generic OTP wording
      String msg;
      if (e.statusCode == 400 || e.statusCode == 401) {
        msg = 'Incorrect password. Please try again.';
      } else if (e.statusCode == 404) {
        msg = 'No account found with this number. Please sign up first.';
      } else if (e.statusCode >= 500) {
        msg = 'Server error. Please try again in a moment.';
      } else {
        msg = e.message.isNotEmpty ? e.message : 'Login failed. Please try again.';
      }
      state = state.copyWith(isLoading: false, error: msg);
    } catch (e) {
      state = state.copyWith(isLoading: false, error: _friendlyError(e));
    }
  }

  // ── Register Buyer (BuyerSignupScreen) ─────────────────────
  // POST /auth/register with role=buyer and password.
  // Server always sends OTP → isOtpSent = true.
  Future<void> registerBuyer({
    required String phoneNumber,
    required String fullName,
    required String password,
  }) async {
    state = state.copyWith(
      isLoading: true,
      clearError: true,
      isOtpSent: false,
      phoneNumber: phoneNumber,
      selectedRole: 'buyer',
    );
    try {
      await AuthRepository.instance.register(
        phoneNumber: phoneNumber,
        fullName: fullName,
        roles: ['buyer'],
        password: password,
      );
      await StorageService.instance.saveUserName(fullName);
      state = state.copyWith(isLoading: false, isOtpSent: true, isNewUser: true);
    } catch (e) {
      state = state.copyWith(isLoading: false, error: _friendlyError(e));
    }
  }

  // ── Verify OTP (OtpVerificationScreen) ─────────────────────
  Future<void> verifyOtp(String otp) async {
    if (state.phoneNumber == null) return;
    state = state.copyWith(
      isLoading: true,
      clearError: true,
      isVerified: false,
    );
    try {
      final res = await AuthRepository.instance.verifyOtp(
        state.phoneNumber!,
        otp,
      );
      // _persistAuth inside verifyOtp fetches /users/me and returns the real name.
      // We use that to decide if the profile is complete (not a placeholder).
      final realName = await AuthRepository.instance.getRealFullName();
      final hasProfile = realName != null &&
          realName.isNotEmpty &&
          realName != 'New User';

      state = state.copyWith(
        isLoading: false,
        isVerified: true,
        profileComplete: hasProfile,
        user: res.user,
      );
    } catch (e) {
      state = state.copyWith(
        isLoading: false,
        error: _friendlyError(e),
      );
    }
  }

  // ── Reset navigation flags (called after navigating) ───────
  void resetOtpSent()  => state = state.copyWith(isOtpSent: false);
  void resetVerified() => state = state.copyWith(isVerified: false);
  void resetPasswordLogin() =>
      state = state.copyWith(isLoggedInViaPassword: false);

  // ── Clear displayed error ───────────────────────────────────
  void clearError() => state = state.copyWith(clearError: true);

  // ── Logout ──────────────────────────────────────────────────
  Future<void> logout() async {
    await AuthRepository.instance.logout();
    state = const AuthState();
  }

  // ── Helper ──────────────────────────────────────────────────
  String _friendlyError(Object e) {
    if (e is ApiException) {
      if (e.statusCode == 409) return 'An account with this number already exists.';
      if (e.statusCode == 401 || e.statusCode == 400) {
        return 'Invalid OTP. Please try again.';
      }
      if (e.statusCode == 404) return 'Phone number not registered.';
      if (e.statusCode >= 500) return 'Server error. Please try again in a moment.';
      return e.message;
    }
    final msg = e.toString();
    // Connection refused usually means wrong URL / localhost on device
    if (msg.contains('Connection refused') || msg.contains('ECONNREFUSED')) {
      return 'Cannot reach the server. Please contact support.';
    }
    if (msg.contains('SocketException') || msg.contains('NetworkException') ||
        msg.contains('No address associated')) {
      return 'No internet connection. Please check your network.';
    }
    if (msg.contains('HandshakeException') || msg.contains('CERTIFICATE')) {
      return 'Secure connection failed. Please try again.';
    }
    if (msg.contains('TimeoutException') || msg.contains('timed out')) {
      return 'Request timed out. Please try again.';
    }
    final match = RegExp(r'ApiException\(\d+\): (.+)').firstMatch(msg);
    return match?.group(1) ?? 'Something went wrong. Please try again.';
  }
}

// ============================================================
// Provider
// ============================================================

final authProvider = NotifierProvider<AuthNotifier, AuthState>(
  AuthNotifier.new,
);
