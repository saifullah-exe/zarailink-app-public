import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:pinput/pinput.dart';

import 'package:zarailink_app/core/l10n/app_strings.dart';
import 'package:zarailink_app/features/auth/providers/auth_provider.dart';
import 'package:zarailink_app/features/auth/providers/otp_countdown_provider.dart';
import 'package:zarailink_app/features/auth/screens/profile_setup_screen.dart';
import 'package:zarailink_app/features/auth/widgets/auth_widgets.dart';
import 'package:zarailink_app/features/home/MainPage.dart';
import 'package:zarailink_app/features/marketplace/buyerside/MainPage.dart';
import 'package:zarailink_app/shared/widgets/widgets.dart';

/// Screen 1.3 — Enter the 6-digit code. The resend countdown lives in
/// [otpCountdownProvider]; verification state in [authProvider].
class OtpVerificationScreen extends ConsumerStatefulWidget {
  const OtpVerificationScreen({super.key});

  @override
  ConsumerState<OtpVerificationScreen> createState() =>
      _OtpVerificationScreenState();
}

class _OtpVerificationScreenState extends ConsumerState<OtpVerificationScreen> {
  static const _length = 6;
  final _code = TextEditingController();
  final _focus = FocusNode();

  @override
  void dispose() {
    _code.dispose();
    _focus.dispose();
    super.dispose();
  }

  Future<void> _verify() async {
    if (_code.text.length != _length) return;
    await ref.read(authProvider.notifier).verifyOtp(_code.text);
  }

  Future<void> _resend() async {
    await ref.read(authProvider.notifier).resendOtp();
    ref.read(otpCountdownProvider.notifier).restart();
  }

  void _onVerified(AuthState s) {
    ref.read(authProvider.notifier).resetVerified();
    final Widget next;
    if (s.selectedRole == 'buyer') {
      next = MainPageBuyer();
    } else if (!s.isNewUser) {
      next = MainPage(); // returning farmer
    } else {
      // New farmer sets up a profile first; keep this screen in the stack.
      Navigator.push(
        context,
        MaterialPageRoute(builder: (_) => const ProfileSetupScreen()),
      );
      return;
    }
    Navigator.pushAndRemoveUntil(
      context,
      MaterialPageRoute(builder: (_) => next),
      (_) => false,
    );
  }

  String _clock(int seconds) =>
      '${(seconds ~/ 60).toString().padLeft(2, '0')}:${(seconds % 60).toString().padLeft(2, '0')}';

  @override
  Widget build(BuildContext context) {
    ref.listen<AuthState>(authProvider, (prev, next) {
      if (next.isVerified && prev?.isVerified != true) _onVerified(next);
      if (next.error != null && next.error != prev?.error) {
        showZSnack(context, next.error!, tone: ZTone.bad);
        _code.clear();
        _focus.requestFocus();
        ref.read(authProvider.notifier).clearError();
      }
    });
    final auth = ref.watch(authProvider);
    final left = ref.watch(otpCountdownProvider);
    final totalSteps = auth.selectedRole == 'farmer' ? 4 : 3;

    final box = PinTheme(
      height: 58.h,
      textStyle: ZType.figure(28),
      decoration: BoxDecoration(
        color: ZaraiColors.surface,
        borderRadius: BorderRadius.circular(ZaraiRadius.input),
        border: Border.all(color: ZaraiColors.rule),
      ),
    );

    return ZScaffold(
      title: '',
      body: ZScrollBody(
        children: [
          AuthHeader(
            title: context.tr('verify_phone'),
            step: 1,
            totalSteps: totalSteps,
          ),
          Text(
            context.tr('otp_sent'),
            style: ZType.body.copyWith(color: ZaraiColors.matti),
          ),
          Text(
            auth.phoneNumber ?? '',
            textDirection: TextDirection.ltr,
            style: ZType.h3,
          ),
          Gap(24.h),
          // Codes are typed left to right in both languages. Box width comes
          // from the space available, capped so boxes stay square-ish.
          LayoutBuilder(
            builder: (context, c) {
              final gap = 8.0;
              final w = ((c.maxWidth - gap * (_length - 1)) / _length).clamp(
                36.0,
                60.0,
              );
              return Directionality(
                textDirection: TextDirection.ltr,
                child: Pinput(
                  length: _length,
                  controller: _code,
                  focusNode: _focus,
                  autofocus: true,
                  onCompleted: (_) => _verify(),
                  separatorBuilder: (_) => Gap(gap),
                  defaultPinTheme: box.copyWith(width: w),
                  focusedPinTheme: box.copyWith(
                    width: w,
                    decoration: box.decoration!.copyWith(
                      border: Border.all(color: ZaraiColors.nehar, width: 2),
                    ),
                  ),
                  submittedPinTheme: box.copyWith(
                    width: w,
                    decoration: box.decoration!.copyWith(
                      color: ZaraiColors.selectedTint,
                    ),
                  ),
                ),
              );
            },
          ),
          Gap(20.h),
          if (left > 0)
            Row(
              children: [
                Icon(ZIcons.clock, size: 18.sp, color: ZaraiColors.matti),
                Gap(6.w),
                Text(
                  context.tr('resend_in'),
                  style: ZType.bodySm.copyWith(color: ZaraiColors.matti),
                ),
                Text(
                  _clock(left),
                  textDirection: TextDirection.ltr,
                  style: ZType.label,
                ),
              ],
            )
          else
            Align(
              alignment: AlignmentDirectional.centerStart,
              child: ZButton.tonal(
                label: context.tr('resend_code'),
                icon: ZIcons.retry,
                expand: false,
                height: 44.h,
                onPressed: auth.isLoading ? null : _resend,
              ),
            ),
          Gap(8.h),
          Align(
            alignment: AlignmentDirectional.centerStart,
            child: TextButton(
              onPressed: () => Navigator.pop(context),
              child: Text(context.tr('change_phone')),
            ),
          ),
        ],
      ),
      bottomBar: ZBottomBar(
        children: [
          ValueListenableBuilder(
            valueListenable: _code,
            builder: (context, value, _) => ZButton(
              label: context.tr('verify'),
              loading: auth.isLoading,
              onPressed: value.text.length == _length ? _verify : null,
            ),
          ),
        ],
      ),
    );
  }
}
