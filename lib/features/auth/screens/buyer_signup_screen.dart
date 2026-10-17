import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';

import 'package:zarailink_app/core/l10n/app_strings.dart';
import 'package:zarailink_app/features/auth/providers/auth_provider.dart';
import 'package:zarailink_app/features/auth/screens/otp_verification_screen.dart';
import 'package:zarailink_app/features/auth/widgets/auth_widgets.dart';
import 'package:zarailink_app/features/marketplace/buyerside/MainPage.dart';
import 'package:zarailink_app/shared/widgets/widgets.dart';

import 'buyer_login_screen.dart';

class BuyerSignupScreen extends ConsumerStatefulWidget {
  const BuyerSignupScreen({super.key});

  @override
  ConsumerState<BuyerSignupScreen> createState() => _BuyerSignupScreenState();
}

class _BuyerSignupScreenState extends ConsumerState<BuyerSignupScreen> {
  final _name = TextEditingController();
  final _phone = TextEditingController();
  final _password = TextEditingController();
  final _confirm = TextEditingController();

  @override
  void dispose() {
    for (final c in [_name, _phone, _password, _confirm]) {
      c.dispose();
    }
    super.dispose();
  }

  bool get _mismatch => _confirm.text.isNotEmpty && _password.text != _confirm.text;

  bool get _ready =>
      _name.text.trim().length >= 2 &&
      ZPhoneField.isComplete(_phone) &&
      _password.text.length >= 6 &&
      _password.text == _confirm.text;

  Future<void> _signUp() async {
    if (!_ready) return;
    final auth = ref.read(authProvider.notifier)..selectRole('buyer');
    await auth.registerBuyer(
      phoneNumber: ZPhoneField.local(_phone),
      fullName: _name.text.trim(),
      password: _password.text.trim(),
    );
  }

  @override
  Widget build(BuildContext context) {
    listenAuthErrors(context, ref);
    ref.listen<AuthState>(authProvider, (prev, next) {
      if (next.isLoggedInViaPassword && prev?.isLoggedInViaPassword != true) {
        ref.read(authProvider.notifier).resetPasswordLogin();
        Navigator.pushAndRemoveUntil(context, MaterialPageRoute(builder: (_) => MainPageBuyer()), (_) => false);
      } else if (next.isOtpSent && prev?.isOtpSent != true) {
        ref.read(authProvider.notifier).resetOtpSent();
        Navigator.push(context, MaterialPageRoute(builder: (_) => const OtpVerificationScreen()));
      }
    });
    final loading = ref.watch(authProvider.select((s) => s.isLoading));
    final fields = Listenable.merge([_name, _phone, _password, _confirm]);

    return ZScaffold(
      title: '',
      body: ZScrollBody(
        children: [
          AuthHeader(title: context.tr('create_buyer_account'), subtitle: context.tr('buyer_signup_sub')),
          ZField(
            label: context.tr('full_name'),
            controller: _name,
            hint: context.tr('your_full_name'),
            icon: ZIcons.user,
            textInputAction: TextInputAction.next,
          ),
          Gap(16.h),
          ZPhoneField(controller: _phone),
          Gap(16.h),
          ZField(
            label: context.tr('password'),
            controller: _password,
            hint: context.tr('min_6'),
            icon: ZIcons.lock,
            obscure: true,
            textInputAction: TextInputAction.next,
          ),
          Gap(16.h),
          ListenableBuilder(
            listenable: fields,
            builder: (context, _) => ZField(
              label: context.tr('confirm_password'),
              controller: _confirm,
              hint: context.tr('repeat_password'),
              icon: ZIcons.lock,
              obscure: true,
              errorText: _mismatch ? context.tr('passwords_mismatch') : null,
              textInputAction: TextInputAction.done,
              onSubmitted: (_) => _signUp(),
            ),
          ),
          Gap(16.h),
          AuthSwitchLine(
            question: context.tr('have_account'),
            action: context.tr('login'),
            onTap: () => Navigator.pushReplacement(
              context,
              MaterialPageRoute(builder: (_) => const BuyerLoginScreen()),
            ),
          ),
        ],
      ),
      bottomBar: ZBottomBar(
        above: const AuthTermsLine(),
        children: [
          ListenableBuilder(
            listenable: fields,
            builder: (context, _) => ZButton(
              label: context.tr('create_account'),
              loading: loading,
              onPressed: _ready ? _signUp : null,
            ),
          ),
        ],
      ),
    );
  }
}
