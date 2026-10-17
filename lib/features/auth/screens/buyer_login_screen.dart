import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';

import 'package:zarailink_app/core/l10n/app_strings.dart';
import 'package:zarailink_app/features/auth/providers/auth_provider.dart';
import 'package:zarailink_app/features/auth/widgets/auth_widgets.dart';
import 'package:zarailink_app/features/marketplace/buyerside/MainPage.dart';
import 'package:zarailink_app/shared/widgets/widgets.dart';

import 'buyer_signup_screen.dart';

/// Buyer sign-in with phone number and password.
class BuyerLoginScreen extends ConsumerStatefulWidget {
  const BuyerLoginScreen({super.key});

  @override
  ConsumerState<BuyerLoginScreen> createState() => _BuyerLoginScreenState();
}

class _BuyerLoginScreenState extends ConsumerState<BuyerLoginScreen> {
  final _phone = TextEditingController();
  final _password = TextEditingController();

  @override
  void dispose() {
    _phone.dispose();
    _password.dispose();
    super.dispose();
  }

  bool get _ready => ZPhoneField.isComplete(_phone) && _password.text.isNotEmpty;

  Future<void> _login() async {
    if (!_ready) return;
    await ref.read(authProvider.notifier).loginWithPassword(ZPhoneField.local(_phone), _password.text.trim());
  }

  @override
  Widget build(BuildContext context) {
    listenAuthErrors(context, ref);
    ref.listen<bool>(authProvider.select((s) => s.isLoggedInViaPassword), (_, ok) {
      if (!ok) return;
      ref.read(authProvider.notifier).resetPasswordLogin();
      Navigator.pushAndRemoveUntil(context, MaterialPageRoute(builder: (_) => MainPageBuyer()), (_) => false);
    });
    final loading = ref.watch(authProvider.select((s) => s.isLoading));

    return ZScaffold(
      title: '',
      body: ZScrollBody(
        children: [
          AuthHeader(title: context.tr('buyer_login'), subtitle: context.tr('buyer_login_sub')),
          ZPhoneField(controller: _phone),
          Gap(16.h),
          ZField(
            label: context.tr('password'),
            controller: _password,
            hint: context.tr('enter_password'),
            icon: ZIcons.lock,
            obscure: true,
            textInputAction: TextInputAction.done,
            onSubmitted: (_) => _login(),
          ),
          Gap(16.h),
          AuthSwitchLine(
            question: context.tr('no_account'),
            action: context.tr('create_account'),
            onTap: () => Navigator.pushReplacement(
              context,
              MaterialPageRoute(builder: (_) => const BuyerSignupScreen()),
            ),
          ),
        ],
      ),
      bottomBar: ZBottomBar(
        children: [
          ListenableBuilder(
            listenable: Listenable.merge([_phone, _password]),
            builder: (context, _) => ZButton(
              label: context.tr('login'),
              loading: loading,
              onPressed: _ready ? _login : null,
            ),
          ),
        ],
      ),
    );
  }
}
