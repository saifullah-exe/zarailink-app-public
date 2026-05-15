import 'dart:developer' as dev;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:zarailink_app/core/models/auth_response.dart';
import 'package:zarailink_app/core/services/api_service.dart';
import 'package:zarailink_app/features/auth/repositories/auth_repository.dart';

// ============================================================
// Auth State
// ============================================================

class AuthState {
  final bool isLoading;
  final String? error;

  /// Role chosen on RoleSelectionScreen ('farmer' | 'buyer').
  final String selectedRole;

  /// Phone number entered on FarmerLoginScreen or FarmerSignupScreen.
  final String? phoneNumber;

  /// Buyer signup credentials kept in memory so OTP screen can resend
  /// the buyer signup OTP (used only when server sends OTP on buyer signup).
  final String? pendingBuyerFullName;
  final String? pendingBuyerPassword;

  /// True after OTP has been sent (farmer flow, or buyer OTP fallback).
  /// Triggers navigation to OtpVerificationScreen.
  final bool isOtpSent;

  /// True after OTP verification succeeds → navigate to Profile/MainPage.
  final bool isVerified;

  /// True after buyer login OR buyer signup returns tokens directly.
  /// Triggers navigation directly to buyer dashboard.
  final bool isLoggedInViaPassword;

  /// True if the user was just registered during this session.
  /// For farmers: new → ProfileSetupScreen; returning → MainPage (farmer).
  final bool isNewUser;

  /// Populated after a successful OTP verification, buyer login, or buyer signup.
  final AuthUser? user;

  /// True if the farmer's profile is complete (has a real name, not 'New User').
  /// Used by OtpVerificationScreen to decide: ProfileSetupScreen vs MainPage.
  final bool profileComplete;

  const AuthState({
    this.isLoading = false,
    this.error,
    this.selectedRole = 'farmer',
    this.phoneNumber,
    this.pendingBuyerFullName,
    this.pendingBuyerPassword,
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
    String? pendingBuyerFullName,
    String? pendingBuyerPassword,
    bool clearPendingBuyer = false,
    bool? isOtpSent,
    bool? isVerified,
    bool? isLoggedInViaPassword,
    bool? isNewUser,
    bool? profileComplete,
    AuthUser? user,
  }) {
    return AuthState(
      isLoading: isLoading ?? this.isLoading,
      error: clearError ? null : (error ?? this.error),
      selectedRole: selectedRole ?? this.selectedRole,
      phoneNumber: phoneNumber ?? this.phoneNumber,
      pendingBuyerFullName:
          clearPendingBuyer ? null : (pendingBuyerFullName ?? this.pendingBuyerFullName),
      pendingBuyerPassword:
          clearPendingBuyer ? null : (pendingBuyerPassword ?? this.pendingBuyerPassword),
      isOtpSent: isOtpSent ?? this.isOtpSent,
      isVerified: isVerified ?? this.isVerified,
      isLoggedInViaPassword:
          isLoggedInViaPassword ?? this.isLoggedInViaPassword,
      isNewUser: isNewUser ?? this.isNewUser,
      profileComplete: profileComplete ?? this.profileComplete,
      user: user ?? this.user,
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

  // ── Explicit Request Farmer Login OTP ─────────────────────────
  Future<void> requestFarmerLoginOtp(String phoneNumber) async {
    state = state.copyWith(
      isLoading: true,
      clearError: true,
      selectedRole: 'farmer',
      isOtpSent: false,
      isNewUser: false,
      phoneNumber: phoneNumber,
    );
    try {
      await AuthRepository.instance.farmerLogin(phoneNumber: phoneNumber);
      dev.log('[AuthNotifier.requestFarmerLoginOtp] succeeded (OTP sent)', name: 'AuthNotifier');
      state = state.copyWith(
        isLoading: false,
        isOtpSent: true,
        isNewUser: false,
      );
    } on ApiException catch (e) {
      dev.log(
        '[AuthNotifier.requestFarmerLoginOtp] failed: status=${e.statusCode} msg="${e.message}"',
        name: 'AuthNotifier',
      );
      String msg = e.message;
      if (e.statusCode == 404) {
        msg = 'Phone number not registered. Please sign up first.';
      }
      state = state.copyWith(isLoading: false, error: msg);
    } catch (e) {
      dev.log('[AuthNotifier.requestFarmerLoginOtp] unexpected: $e', name: 'AuthNotifier');
      state = state.copyWith(isLoading: false, error: _friendlyError(e));
    }
  }

  // ── Explicit Request Farmer Signup OTP ─────────────────────────
  Future<void> requestFarmerSignupOtp({
    required String phoneNumber,
    required String fullName,
  }) async {
    state = state.copyWith(
      isLoading: true,
      clearError: true,
      selectedRole: 'farmer',
      isOtpSent: false,
      isNewUser: true,
      phoneNumber: phoneNumber,
    );
    try {
      await AuthRepository.instance.farmerSignup(
        phoneNumber: phoneNumber,
        fullName: fullName,
      );
      dev.log('[AuthNotifier.requestFarmerSignupOtp] succeeded (OTP sent)', name: 'AuthNotifier');
      state = state.copyWith(
        isLoading: false,
        isOtpSent: true,
        isNewUser: true,
      );
    } on ApiException catch (e) {
      dev.log(
        '[AuthNotifier.requestFarmerSignupOtp] failed: status=${e.statusCode} msg="${e.message}"',
        name: 'AuthNotifier',
      );
      String msg = e.message;
      if (e.statusCode == 409) {
        msg = 'An account with this number already exists. Please log in.';
      }
      state = state.copyWith(isLoading: false, error: msg);
    } catch (e) {
      dev.log('[AuthNotifier.requestFarmerSignupOtp] unexpected: $e', name: 'AuthNotifier');
      state = state.copyWith(isLoading: false, error: _friendlyError(e));
    }
  }

  // ── Resend OTP (OtpVerificationScreen) ──────────────────────
  // Farmers: resend via farmerLogin or farmerSignup.
  // Buyers: resend via buyerSignup (OTP fallback path).
  // Does NOT set isOtpSent again (user is already on the OTP screen).
  Future<void> resendOtp() async {
    final phoneNumber = state.phoneNumber;
    if (phoneNumber == null) return;

    state = state.copyWith(isLoading: true, clearError: true);
    try {
      if (state.selectedRole == 'buyer') {
        final fullName = state.pendingBuyerFullName;
        final password = state.pendingBuyerPassword;
        if (fullName == null || password == null) {
          throw const ApiException(
            400,
            'Please restart buyer signup to request a new OTP.',
          );
        }
        await AuthRepository.instance.buyerSignup(
          phoneNumber: phoneNumber,
          fullName: fullName,
          password: password,
        );
      } else if (state.isNewUser) {
        await AuthRepository.instance.farmerSignup(
          phoneNumber: phoneNumber,
          fullName: 'New User',
        );
      } else {
        await AuthRepository.instance.farmerLogin(phoneNumber: phoneNumber);
      }
      state = state.copyWith(isLoading: false);
    } catch (e) {
      state = state.copyWith(isLoading: false, error: _friendlyError(e));
    }
  }

  // ── Verify OTP (OtpVerificationScreen) ──────────────────────
  // Farmers always use this path.
  // Buyers reach this only when server sent OTP on signup (fallback).
  //
  // 503 "provision" recovery: if the server can't provision the account
  // during verify-otp for a NEW farmer, it likely means a previous partial
  // signup left the Supabase user already created. We try farmerLogin to
  // send a fresh OTP so the user can verify against the existing account.
  Future<void> verifyOtp(String otp) async {
    if (state.phoneNumber == null) return;
    state = state.copyWith(
      isLoading: true,
      clearError: true,
      isVerified: false,
    );
    try {
      AuthResponse res;
      if (state.selectedRole == 'buyer') {
        res = await AuthRepository.instance.buyerVerifyOtp(
          state.phoneNumber!,
          otp,
        );
      } else {
        res = await AuthRepository.instance.farmerVerifyOtp(
          state.phoneNumber!,
          otp,
        );
      }

      // Determine if profile setup is needed:
      // isNewUser=false → returning farmer → dashboard
      // isNewUser=true  → new farmer → ProfileSetupScreen
      final realName = await AuthRepository.instance.getRealFullName();
      final hasProfile =
          realName != null && realName.isNotEmpty && realName != 'New User';

      state = state.copyWith(
        isLoading: false,
        isVerified: true,
        clearPendingBuyer: true,
        profileComplete: hasProfile,
        user: res.user,
      );
    } on ApiException catch (e) {
      dev.log(
        '[AuthNotifier.verifyOtp] status=${e.statusCode} msg="${e.message}" isNewUser=${state.isNewUser}',
        name: 'AuthNotifier',
      );
      
      // 503 "provision" recovery:
      // If the backend thinks this is a signup (because of the registration cache) 
      // but Supabase says the user already exists, it returns 503.
      // We recover by switching to the login flow (which ignores the signup cache)
      // and sending a fresh OTP.
      if (e.statusCode == 503 && state.isNewUser && e.message.contains('provision')) {
        dev.log('[AuthNotifier.verifyOtp] Attempting 503 provision recovery...', name: 'AuthNotifier');
        try {
          await AuthRepository.instance.farmerLogin(phoneNumber: state.phoneNumber!);
          state = state.copyWith(
            isLoading: false,
            isNewUser: false,
            error: 'Account already exists. We have sent a new OTP. Please enter the new code to login.',
          );
          return;
        } catch (recoveryErr) {
          dev.log('[AuthNotifier.verifyOtp] Recovery failed: $recoveryErr', name: 'AuthNotifier');
          // Fall through to standard error handling if recovery fails
        }
      }
      
      state = state.copyWith(isLoading: false, error: _friendlyError(e));
    } catch (e) {
      dev.log('[AuthNotifier.verifyOtp] unexpected: $e', name: 'AuthNotifier');
      state = state.copyWith(isLoading: false, error: _friendlyError(e));
    }
  }


  // ── Buyer Login (BuyerLoginScreen) ─────────────────────────
  // POST /auth/buyer/login → returns tokens directly. No OTP step.
  Future<void> loginWithPassword(String phoneNumber, String password) async {
    state = state.copyWith(
      isLoading: true,
      clearError: true,
      isLoggedInViaPassword: false,
      phoneNumber: phoneNumber,
      selectedRole: 'buyer',
    );
    try {
      final res = await AuthRepository.instance.buyerLogin(
        phoneNumber: phoneNumber,
        password: password,
      );
      state = state.copyWith(
        isLoading: false,
        isLoggedInViaPassword: true,
        user: res.user,
      );
    } on ApiException catch (e) {
      String msg;
      if (e.statusCode == 401) {
        msg = 'Incorrect password. Please try again.';
      } else if (e.statusCode == 403) {
        msg = 'This number is not registered as a buyer. Please sign up.';
      } else if (e.statusCode == 404) {
        msg = 'No account found with this number. Please sign up first.';
      } else if (e.statusCode >= 500) {
        msg = 'Server error. Please try again in a moment.';
      } else {
        msg = e.message.isNotEmpty
            ? e.message
            : 'Login failed. Please try again.';
      }
      state = state.copyWith(isLoading: false, error: msg);
    } catch (e) {
      state = state.copyWith(isLoading: false, error: _friendlyError(e));
    }
  }

  // ── Buyer Signup (BuyerSignupScreen) ────────────────────────
  // POST /auth/buyer/signup.
  //
  // Two possible server behaviours:
  //   A) Server returns JWT tokens (per authentication_flow.md) →
  //      sets isLoggedInViaPassword = true → BuyerSignupScreen navigates
  //      straight to MainPageBuyer.
  //   B) Server sends OTP instead (current server behaviour) →
  //      sets isOtpSent = true → BuyerSignupScreen navigates to
  //      OtpVerificationScreen → verifyOtp() → MainPageBuyer.
  Future<void> registerBuyer({
    required String phoneNumber,
    required String fullName,
    required String password,
  }) async {
    state = state.copyWith(
      isLoading: true,
      clearError: true,
      isOtpSent: false,
      isLoggedInViaPassword: false,
      phoneNumber: phoneNumber,
      selectedRole: 'buyer',
      pendingBuyerFullName: fullName,
      pendingBuyerPassword: password,
    );
    try {
      final res = await AuthRepository.instance.buyerSignup(
        phoneNumber: phoneNumber,
        fullName: fullName,
        password: password,
      );

      if (res != null) {
        // Path A: server returned tokens directly → go to dashboard
        state = state.copyWith(
          isLoading: false,
          isLoggedInViaPassword: true,
          isNewUser: true,
          clearPendingBuyer: true,
          user: res.user,
        );
      } else {
        // Path B: server sent OTP → go to OTP screen
        state = state.copyWith(
          isLoading: false,
          isOtpSent: true,
          isNewUser: true,
        );
      }
    } on ApiException catch (e) {
      String msg;
      if (e.statusCode == 409) {
        msg = 'An account with this number already exists. Please log in.';
      } else if (e.statusCode >= 500) {
        msg = e.message.isNotEmpty
            ? e.message
            : 'Server error. Please try again in a moment.';
      } else {
        msg = e.message.isNotEmpty
            ? e.message
            : 'Sign up failed. Please try again.';
      }
      state = state.copyWith(isLoading: false, error: msg);
    } catch (e) {
      state = state.copyWith(isLoading: false, error: _friendlyError(e));
    }
  }

  // ── Reset navigation flags (called after navigating) ────────
  void resetOtpSent() => state = state.copyWith(isOtpSent: false);
  void resetVerified() => state = state.copyWith(isVerified: false);
  void resetPasswordLogin() =>
      state = state.copyWith(isLoggedInViaPassword: false);

  // ── Clear displayed error ────────────────────────────────────
  void clearError() => state = state.copyWith(clearError: true);

  // ── Logout ───────────────────────────────────────────────────
  Future<void> logout() async {
    await AuthRepository.instance.logout();
    state = const AuthState();
  }

  // ── Upgrades ──────────────────────────────────────────────────
  Future<bool> upgradeToBuyer(String password) async {
    state = state.copyWith(isLoading: true, error: null);
    try {
      await AuthRepository.instance.upgradeToBuyer(password: password);
      // Automatically refresh tokens to get the new role claims
      await AuthRepository.instance.refreshToken();
      state = state.copyWith(isLoading: false);
      return true;
    } catch (e) {
      state = state.copyWith(isLoading: false, error: _friendlyError(e));
      return false;
    }
  }

  Future<bool> upgradeToFarmer({String? province, String? district}) async {
    state = state.copyWith(isLoading: true, error: null);
    try {
      await AuthRepository.instance.upgradeToFarmer(
        province: province,
        district: district,
      );
      // Automatically refresh tokens to get the new role claims
      await AuthRepository.instance.refreshToken();
      state = state.copyWith(isLoading: false);
      return true;
    } catch (e) {
      state = state.copyWith(isLoading: false, error: _friendlyError(e));
      return false;
    }
  }

  // ── Helper: human-readable errors ───────────────────────────
  String _friendlyError(Object e) {
    if (e is ApiException) {
      if (e.statusCode == 409) {
        return 'An account with this number already exists.';
      }
      if (e.statusCode == 403) {
        return 'Access denied. Please use the correct login method.';
      }
      if (e.statusCode == 401) {
        return 'Invalid OTP or password. Please try again.';
      }
      if (e.statusCode == 429) {
        return 'An OTP is already active. Please wait before requesting another code.';
      }
      if (e.statusCode == 404) return 'Phone number not registered.';
      if (e.statusCode == 503) {
        return 'Server error. Please try again in a moment.';
      }
      if (e.statusCode >= 500) {
        return e.message.isNotEmpty
            ? e.message
            : 'Server error. Please try again in a moment.';
      }
      return e.message.isNotEmpty ? e.message : 'Something went wrong.';
    }
    final msg = e.toString();
    if (msg.contains('Connection refused') || msg.contains('ECONNREFUSED')) {
      return 'Cannot reach the server. Please check your connection.';
    }
    if (msg.contains('SocketException') ||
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
