import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:zarailink_app/core/models/auth_response.dart';
import 'package:zarailink_app/features/auth/repositories/auth_repository.dart';

// ============================================================
// Auth State
// ============================================================

class AuthState {
  final bool isLoading;
  final String? error;

  /// Role chosen on RoleSelectionScreen ('farmer' | 'buyer')
  final String selectedRole;

  /// Phone number entered on PhoneEntryScreen
  final String? phoneNumber;

  /// Set to true after requestOtp() succeeds → triggers navigation to OTP screen
  final bool isOtpSent;

  /// Set to true after verifyOtp() succeeds → triggers navigation to Profile screen
  final bool isVerified;

  /// Populated after a successful OTP verification
  final AuthUser? user;

  const AuthState({
    this.isLoading = false,
    this.error,
    this.selectedRole = 'farmer',
    this.phoneNumber,
    this.isOtpSent = false,
    this.isVerified = false,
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
    AuthUser? user,
  }) {
    return AuthState(
      isLoading:    isLoading    ?? this.isLoading,
      error:        clearError   ? null : (error ?? this.error),
      selectedRole: selectedRole ?? this.selectedRole,
      phoneNumber:  phoneNumber  ?? this.phoneNumber,
      isOtpSent:    isOtpSent    ?? this.isOtpSent,
      isVerified:   isVerified   ?? this.isVerified,
      user:         user         ?? this.user,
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

  // ── Request OTP (PhoneEntryScreen) ─────────────────────────
  Future<void> requestOtp(String phoneNumber) async {
    state = state.copyWith(isLoading: true, clearError: true, isOtpSent: false);
    try {
      // ── MOCK (comment out to re-enable real API) ────────────
      await Future.delayed(const Duration(milliseconds: 800));
      // await AuthRepository.instance.requestOtp(
      //   phoneNumber,
      //   role: state.selectedRole,
      // );
      // ────────────────────────────────────────────────────────
      state = state.copyWith(
        isLoading: false,
        phoneNumber: phoneNumber,
        isOtpSent: true,
      );
    } catch (e) {
      state = state.copyWith(
        isLoading: false,
        error: _friendlyError(e),
      );
    }
  }

  // ── Verify OTP (OtpVerificationScreen) ─────────────────────
  Future<void> verifyOtp(String otp) async {
    if (state.phoneNumber == null) return;
    state = state.copyWith(isLoading: true, clearError: true, isVerified: false);
    try {
      // ── MOCK (comment out to re-enable real API) ────────────
      await Future.delayed(const Duration(milliseconds: 800));
      // final res = await AuthRepository.instance.verifyOtp(
      //   state.phoneNumber!,
      //   otp,
      // );
      // ────────────────────────────────────────────────────────
      state = state.copyWith(
        isLoading: false,
        isVerified: true,
        // user: res.user,  // uncomment when real API is enabled
      );
    } catch (e) {
      state = state.copyWith(
        isLoading: false,
        error: _friendlyError(e),
      );
    }
  }

  // ── Reset navigation flags (called after navigating) ───────
  void resetOtpSent()   => state = state.copyWith(isOtpSent: false);
  void resetVerified()  => state = state.copyWith(isVerified: false);

  // ── Clear displayed error ───────────────────────────────────
  void clearError() => state = state.copyWith(clearError: true);

  // ── Logout ──────────────────────────────────────────────────
  Future<void> logout() async {
    // await AuthRepository.instance.logout(); // uncomment when real API is enabled
    state = const AuthState();
  }

  // ── Helper ──────────────────────────────────────────────────
  String _friendlyError(Object e) {
    final msg = e.toString();
    if (msg.contains('409')) return 'An account with this number already exists.';
    if (msg.contains('401') || msg.contains('400')) return 'Invalid OTP. Please try again.';
    if (msg.contains('SocketException') || msg.contains('Connection')) {
      return 'No internet connection. Please check your network.';
    }
    // Strip "ApiException(xxx): " prefix if present
    final match = RegExp(r'ApiException\(\d+\): (.+)').firstMatch(msg);
    return match?.group(1) ?? msg;
  }
}

// ============================================================
// Provider
// ============================================================

final authProvider = NotifierProvider<AuthNotifier, AuthState>(
  AuthNotifier.new,
);
