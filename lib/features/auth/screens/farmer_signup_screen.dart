import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';

import 'package:zarailink_app/core/l10n/app_strings.dart';
import 'package:zarailink_app/features/auth/providers/auth_provider.dart';
import 'package:zarailink_app/features/auth/screens/farmer_login_screen.dart';
import 'package:zarailink_app/features/auth/screens/otp_verification_screen.dart';
import 'package:zarailink_app/features/auth/widgets/auth_widgets.dart';
import 'package:zarailink_app/shared/widgets/widgets.dart';

/// Screen 1.2b — New farmer: phone number, then a one-time code. The name is
/// filled in on the profile step after verification.
class FarmerSignupScreen extends ConsumerStatefulWidget {
  const FarmerSignupScreen({super.key});

  @override
  ConsumerState<FarmerSignupScreen> createState() => _FarmerSignupScreenState();
}

class _FarmerSignupScreenState extends ConsumerState<FarmerSignupScreen> {
  final _phone = TextEditingController();

  @override
  void dispose() {
    _phone.dispose();
    super.dispose();
  }

  Future<void> _sendCode() async {
    if (!ZPhoneField.isComplete(_phone)) return;
    await ref.read(authProvider.notifier).requestFarmerSignupOtp(
          phoneNumber: ZPhoneField.e164(_phone),
          fullName: 'New User', // replaced on the profile step
        );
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
            title: context.tr('create_farmer_account'),
            subtitle: context.tr('farmer_signup_sub'),
            step: 0,
            totalSteps: 4,
          ),
          ZPhoneField(controller: _phone, autofocus: true, onSubmitted: (_) => _sendCode()),
          Gap(16.h),
          AuthSwitchLine(
            question: context.tr('have_account'),
            action: context.tr('login'),
            onTap: () => Navigator.pushReplacement(
              context,
              MaterialPageRoute(builder: (_) => const FarmerLoginScreen()),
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
