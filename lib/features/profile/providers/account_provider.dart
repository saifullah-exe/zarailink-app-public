import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/services/storage_service.dart';
import '../../auth/repositories/auth_repository.dart';

/// The signed-in user as stored on the phone.
class AccountInfo {
  final String? name;
  final String? phone;
  final List<String> roles;
  const AccountInfo({this.name, this.phone, this.roles = const []});

  bool get isFarmer => roles.contains('farmer');
  bool get isBuyer => roles.contains('buyer');
}

final accountProvider = FutureProvider.autoDispose<AccountInfo>((ref) async {
  final s = StorageService.instance;
  return AccountInfo(name: await s.getUserName(), phone: await s.getPhoneNumber(), roles: await s.getUserRoles());
});

/// Account actions. `state` is loading while one runs, so screens can show a
/// spinner on the button that started it.
class AccountController extends AutoDisposeAsyncNotifier<void> {
  @override
  Future<void> build() async {}

  Future<bool> _run(Future<void> Function() action) async {
    state = const AsyncLoading();
    state = await AsyncValue.guard(action);
    if (!state.hasError) ref.invalidate(accountProvider);
    return !state.hasError;
  }

  /// Adds the buyer role to a farmer account (needs a password for buyer sign-in).
  Future<bool> upgradeToBuyer(String password) => _run(() async {
        await AuthRepository.instance.upgradeToBuyer(password: password);
        await AuthRepository.instance.refreshToken();
      });

  /// Adds the farmer role to a buyer account.
  Future<bool> upgradeToFarmer() => _run(() async {
        await AuthRepository.instance.upgradeToFarmer();
        await AuthRepository.instance.refreshToken();
      });

  /// Stops pushes for this user on this phone, then clears the session.
  Future<void> logout() => AuthRepository.instance.logout();
}

final accountControllerProvider =
    AutoDisposeAsyncNotifierProvider<AccountController, void>(AccountController.new);
