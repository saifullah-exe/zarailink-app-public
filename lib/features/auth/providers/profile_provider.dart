import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:zarailink_app/features/auth/repositories/user_repository.dart';

// ============================================================
// Profile State
// ============================================================

class ProfileState {
  final bool isLoading;
  final String? error;

  /// True after updateProfile() completes successfully — triggers navigation
  final bool isSuccess;

  const ProfileState({
    this.isLoading = false,
    this.error,
    this.isSuccess = false,
  });

  ProfileState copyWith({
    bool? isLoading,
    String? error,
    bool clearError = false,
    bool? isSuccess,
  }) {
    return ProfileState(
      isLoading: isLoading ?? this.isLoading,
      error:     clearError ? null : (error ?? this.error),
      isSuccess: isSuccess  ?? this.isSuccess,
    );
  }
}

// ============================================================
// Profile Notifier
// ============================================================

class ProfileNotifier extends Notifier<ProfileState> {
  @override
  ProfileState build() => const ProfileState();

  Future<void> updateProfile({
    String? fullName,
    String? province,
    String? district,
    String? tehsil,
    String? preferredLanguage,
  }) async {
    state = state.copyWith(isLoading: true, clearError: true, isSuccess: false);
    try {
      await UserRepository.instance.updateProfile(
        fullName:          fullName,
        province:          province,
        district:          district,
        tehsil:            tehsil,
        preferredLanguage: preferredLanguage,
      );
      state = state.copyWith(isLoading: false, isSuccess: true);
      // Persist the name locally so the HomeScreen can show it without an API call
      if (fullName != null && fullName.isNotEmpty) {
        final prefs = await SharedPreferences.getInstance();
        await prefs.setString('user_name', fullName);
      }
    } catch (e) {
      state = state.copyWith(isLoading: false, error: _friendlyError(e));
    }
  }

  void resetSuccess() => state = state.copyWith(isSuccess: false);
  void clearError()   => state = state.copyWith(clearError: true);

  String _friendlyError(Object e) {
    final msg = e.toString();
    final match = RegExp(r'ApiException\(\d+\): (.+)').firstMatch(msg);
    return match?.group(1) ?? msg;
  }
}

// ============================================================
// Provider
// ============================================================

final profileProvider = NotifierProvider<ProfileNotifier, ProfileState>(
  ProfileNotifier.new,
);
