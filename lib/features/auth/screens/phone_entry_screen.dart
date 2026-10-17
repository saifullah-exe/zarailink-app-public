import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:zarailink_app/core/l10n/app_strings.dart';
import 'package:zarailink_app/features/auth/providers/auth_provider.dart';
import 'package:zarailink_app/features/auth/screens/otp_verification_screen.dart';
import 'package:zarailink_app/features/auth/widgets/auth_widgets.dart';
import 'package:zarailink_app/shared/widgets/widgets.dart';

/// Screen 1.2 — Farmer enters a phone number and gets a one-time code.
/// Buyers have their own BuyerLoginScreen / BuyerSignupScreen.
class PhoneEntryScreen extends ConsumerStatefulWidget {
  const PhoneEntryScreen({super.key});

  @override
  ConsumerState<PhoneEntryScreen> createState() => _PhoneEntryScreenState();
}

class _PhoneEntryScreenState extends ConsumerState<PhoneEntryScreen> {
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
            title: context.tr('welcome_farmer'),
            subtitle: context.tr('phone_entry_sub'),
            step: 0,
            totalSteps: 4,
          ),
          ZPhoneField(controller: _phone, autofocus: true, onSubmitted: (_) => _sendCode()),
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
