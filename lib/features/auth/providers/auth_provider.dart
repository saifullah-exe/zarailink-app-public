import 'dart:developer' as dev;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:zarailink_app/core/l10n/app_strings.dart';
import 'package:zarailink_app/core/models/auth_response.dart';
import 'package:zarailink_app/core/services/api_service.dart';
import 'package:zarailink_app/features/auth/repositories/auth_repository.dart';
import 'package:zarailink_app/core/errors/app_error.dart';

class AuthState {
  final bool isLoading;
  /// Worded for the user by describeError (an ApiException, or an AppError
  /// for messages specific to sign-in).
  final Object? error;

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
    Object? error,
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
      Object msg = e;
      if (e.statusCode == 404) {
        msg = _ae('err_t_not_found', 'err_not_registered_signup');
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
      Object msg = e;
      if (e.statusCode == 409) {
        msg = _ae('err_t_changed', 'err_already_registered_login');
      }
      state = state.copyWith(isLoading: false, error: msg);
    } catch (e) {
      dev.log('[AuthNotifier.requestFarmerSignupOtp] unexpected: $e', name: 'AuthNotifier');
      state = state.copyWith(isLoading: false, error: _friendlyError(e));
    }
  }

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
      
      if (e.statusCode == 503 && state.isNewUser && e.message.contains('provision')) {
        dev.log('[AuthNotifier.verifyOtp] Attempting 503 provision recovery...', name: 'AuthNotifier');
        try {
          await AuthRepository.instance.farmerLogin(phoneNumber: state.phoneNumber!);
          state = state.copyWith(
            isLoading: false,
            isNewUser: false,
            error: _ae('err_t_check', 'err_exists_new_otp'),
          );
          return;
        } catch (recoveryErr) {
          dev.log('[AuthNotifier.verifyOtp] Recovery failed: $recoveryErr', name: 'AuthNotifier');
          // Sign-in exists on the server but the farmer record does not: say so.
          if (recoveryErr is ApiException && recoveryErr.statusCode == 404) {
            state = state.copyWith(isLoading: false, error: _ae('err_t_cannot', 'err_half_registered'));
            return;
          }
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
      Object msg;
      if (e.statusCode == 401) {
        msg = _ae('err_t_check', 'err_wrong_password');
      } else if (e.statusCode == 403) {
        msg = _ae('err_t_not_allowed', 'err_not_buyer');
      } else if (e.statusCode == 404) {
        msg = _ae('err_t_not_found', 'err_no_account');
      } else if (e.statusCode >= 500) {
        msg = e;
      } else {
        msg = e;
      }
      state = state.copyWith(isLoading: false, error: msg);
    } catch (e) {
      state = state.copyWith(isLoading: false, error: _friendlyError(e));
    }
  }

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
      Object msg;
      if (e.statusCode == 409) {
        msg = _ae('err_t_changed', 'err_already_registered_login');
      } else if (e.statusCode >= 500) {
        msg = e;
      } else {
        msg = e;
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

  // ── Helper: what to tell the user ───────────────────────
  /// An error for the dialog (see core/errors/app_error.dart). Status codes
  /// mean something specific during sign-in; everything else (no internet,
  /// timeouts, server down) is worded centrally.
  Object _friendlyError(Object e) {
    if (e is ApiException) {
      if (e.statusCode == 409) return _ae('err_t_changed', 'err_already_registered_login');
      if (e.statusCode == 403) return _ae('err_t_not_allowed', 'err_wrong_login_method');
      if (e.statusCode == 401) return _ae('err_t_check', 'err_otp_or_password');
      if (e.statusCode == 429) return _ae('err_t_wait', 'err_otp_wait');
      if (e.statusCode == 404) return _ae('err_t_not_found', 'err_not_registered_signup');
    }
    return e;
  }

  static AppError _ae(String title, String message) => AppError(title: tr(title), message: tr(message));
}

final authProvider = NotifierProvider<AuthNotifier, AuthState>(
  AuthNotifier.new,
);
