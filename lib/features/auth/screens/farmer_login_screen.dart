import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';

import 'package:zarailink_app/core/l10n/app_strings.dart';
import 'package:zarailink_app/features/auth/providers/auth_provider.dart';
import 'package:zarailink_app/features/auth/screens/farmer_signup_screen.dart';
import 'package:zarailink_app/features/auth/screens/otp_verification_screen.dart';
import 'package:zarailink_app/features/auth/widgets/auth_widgets.dart';
import 'package:zarailink_app/shared/widgets/widgets.dart';

/// Screen 1.2a — Returning farmer: phone number, then a one-time code.
class FarmerLoginScreen extends ConsumerStatefulWidget {
  const FarmerLoginScreen({super.key});

  @override
  ConsumerState<FarmerLoginScreen> createState() => _FarmerLoginScreenState();
}

class _FarmerLoginScreenState extends ConsumerState<FarmerLoginScreen> {
  final _phone = TextEditingController();

  @override
  void dispose() {
    _phone.dispose();
    super.dispose();
  }

  Future<void> _sendCode() async {
    if (!ZPhoneField.isComplete(_phone)) return;
    await ref.read(authProvider.notifier).requestFarmerLoginOtp(ZPhoneField.e164(_phone));
  }

  @override
  Widget build(BuildContext context) {
    listenAuthErrors(context, ref);
    ref.listen<bool>(authProvider.select((s) => s.isOtpSent), (_, sent) {
      if (!sent) return;
      ref.read(authProvider.notifier).resetOtpSent();
      Navigator.push(context, MaterialPageRoute(builder: (_) => const OtpVerificationScreen()));
    });
    final loading = ref.watch(authProvider.select((s) => s.isLoading));

    return ZScaffold(
      title: '',
      body: ZScrollBody(
        children: [
          AuthHeader(
            title: context.tr('farmer_login'),
            subtitle: context.tr('farmer_login_sub'),
            step: 0,
            totalSteps: 4,
          ),
          ZPhoneField(controller: _phone, autofocus: true, onSubmitted: (_) => _sendCode()),
          Gap(16.h),
          AuthSwitchLine(
            question: context.tr('no_account'),
            action: context.tr('sign_up'),
            onTap: () => Navigator.pushReplacement(
              context,
              MaterialPageRoute(builder: (_) => const FarmerSignupScreen()),
            ),
          ),
        ],
      ),
      bottomBar: ZBottomBar(
        above: const AuthTermsLine(),
        children: [
          ValueListenableBuilder(
            valueListenable: _phone,
            builder: (context, _, _) => ZButton(
              label: context.tr('send_otp'),
              loading: loading,
              onPressed: ZPhoneField.isComplete(_phone) ? _sendCode : null,
            ),
          ),
        ],
      ),
    );
  }
}
