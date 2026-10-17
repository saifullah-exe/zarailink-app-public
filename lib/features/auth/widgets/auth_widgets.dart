import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';

import '../../../core/l10n/app_strings.dart';
import '../../../shared/widgets/widgets.dart';
import '../providers/auth_provider.dart';

/// Pakistani mobile number field: fixed +92, digits only, "300 1234567".
/// Always left-to-right, also in Urdu.
class ZPhoneField extends StatelessWidget {
  final TextEditingController controller;
  final String? label;
  final ValueChanged<String>? onSubmitted;
  final bool autofocus;
  const ZPhoneField({super.key, required this.controller, this.label, this.onSubmitted, this.autofocus = false});

  /// Digits typed after +92 (spaces removed).
  static String digits(TextEditingController c) => c.text.replaceAll(' ', '');

  /// Full international number, e.g. +923001234567.
  static String e164(TextEditingController c) => '+92${digits(c)}';

  /// Local format the password endpoints expect, e.g. 03001234567.
  static String local(TextEditingController c) => '0${digits(c)}';

  static bool isComplete(TextEditingController c) => digits(c).length >= 10;

  @override
  Widget build(BuildContext context) {
    return ZField(
      label: label ?? context.tr('phone_number'),
      controller: controller,
      hint: '300 1234567',
      keyboardType: TextInputType.phone,
      textDirection: TextDirection.ltr,
      textInputAction: TextInputAction.done,
      onSubmitted: onSubmitted,
      autofocus: autofocus,
      inputFormatters: [FilteringTextInputFormatter.digitsOnly, PkPhoneFormatter()],
      prefix: Directionality(
        textDirection: TextDirection.ltr,
        child: Padding(
          padding: EdgeInsetsDirectional.only(start: 14.w, end: 10.w),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text('+92', style: ZType.body.copyWith(fontWeight: FontWeight.w600)),
              Gap(10.w),
              Container(width: 1, height: 22.h, color: ZaraiColors.rule),
            ],
          ),
        ),
      ),
    );
  }
}

/// Formats up to 10 digits as "300 1234567". A leading 0 ("0300...") is
/// dropped, since +92 already stands in for it.
class PkPhoneFormatter extends TextInputFormatter {
  @override
  TextEditingValue formatEditUpdate(TextEditingValue oldValue, TextEditingValue newValue) {
    final digits = newValue.text.replaceAll(' ', '').replaceFirst(RegExp(r'^0+'), '');
    if (digits.isEmpty) return newValue.copyWith(text: '');
    final buffer = StringBuffer();
    for (var i = 0; i < digits.length && i < 10; i++) {
      if (i == 3) buffer.write(' ');
      buffer.write(digits[i]);
    }
    final formatted = buffer.toString();
    return newValue.copyWith(text: formatted, selection: TextSelection.collapsed(offset: formatted.length));
  }
}

/// Shows [AuthState.error] in an alert (English or Urdu) once, then clears it.
/// Call at the top of build() in any auth screen.
void listenAuthErrors(BuildContext context, WidgetRef ref) {
  ref.listen<Object?>(authProvider.select((s) => s.error), (prev, next) {
    if (next == null || identical(next, prev)) return;
    showZErrorDialog(context, next);
    ref.read(authProvider.notifier).clearError();
  });
}

/// Title block used at the top of each sign-in step.
class AuthHeader extends StatelessWidget {
  final String title;
  final String? subtitle;
  final int? step; // 0-based
  final int? totalSteps;
  const AuthHeader({super.key, required this.title, this.subtitle, this.step, this.totalSteps});

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (step != null && totalSteps != null) ...[
          ZSteps(current: step!, total: totalSteps!),
          Gap(20.h),
        ],
        Text(title, style: ZType.h1),
        if (subtitle != null) ...[
          Gap(4.h),
          Text(subtitle!, style: ZType.body.copyWith(color: ZaraiColors.matti)),
        ],
        Gap(24.h),
      ],
    );
  }
}

/// "Question? Action" line, e.g. "Don't have an account? Sign up".
class AuthSwitchLine extends StatelessWidget {
  final String question;
  final String action;
  final VoidCallback onTap;
  const AuthSwitchLine({super.key, required this.question, required this.action, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return Wrap(
      alignment: WrapAlignment.center,
      crossAxisAlignment: WrapCrossAlignment.center,
      children: [
        Text(question, style: ZType.bodySm.copyWith(color: ZaraiColors.matti)),
        TextButton(
          onPressed: onTap,
          style: TextButton.styleFrom(minimumSize: const Size(0, 40), padding: EdgeInsets.symmetric(horizontal: 6.w)),
          child: Text(action, style: ZType.label.copyWith(color: ZaraiColors.nehar)),
        ),
      ],
    );
  }
}

/// Terms line under the main button.
class AuthTermsLine extends StatelessWidget {
  const AuthTermsLine({super.key});

  @override
  Widget build(BuildContext context) {
    return Text(
      '${context.tr('terms_prefix')}${context.tr('terms_conditions')}',
      textAlign: TextAlign.center,
      style: ZType.caption,
    );
  }
}
