import 'package:zarailink_app/core/l10n/app_strings.dart';
import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:zarailink_app/core/theme/app_theme.dart';
import 'package:zarailink_app/features/auth/providers/auth_provider.dart';

import 'package:zarailink_app/features/marketplace/buyerside/MainPage.dart';
import 'buyer_signup_screen.dart';

class BuyerLoginScreen extends ConsumerStatefulWidget {
  const BuyerLoginScreen({super.key});

  @override
  ConsumerState<BuyerLoginScreen> createState() => _BuyerLoginScreenState();
}

class _BuyerLoginScreenState extends ConsumerState<BuyerLoginScreen>
    with SingleTickerProviderStateMixin {
  final _phoneCtrl = TextEditingController();
  final _passCtrl = TextEditingController();
  final _phoneFocus = FocusNode();
  final _passFocus = FocusNode();

  late AnimationController _anim;
  late Animation<double> _fade;
  late Animation<Offset> _slide;
  bool _obscure = true;

  bool get _canLogin =>
      _phoneCtrl.text.replaceAll(' ', '').length >= 10 &&
      _passCtrl.text.isNotEmpty;

  @override
  void initState() {
    super.initState();
    SystemChrome.setSystemUIOverlayStyle(
      const SystemUiOverlayStyle(
        statusBarColor: Colors.transparent,
        statusBarIconBrightness: Brightness.dark,
      ),
    );
    _anim = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 450),
    );
    _fade = CurvedAnimation(parent: _anim, curve: Curves.easeOut);
    _slide = Tween<Offset>(
      begin: const Offset(0, 0.06),
      end: Offset.zero,
    ).animate(CurvedAnimation(parent: _anim, curve: Curves.easeOut));
    _anim.forward();
    _phoneCtrl.addListener(() => setState(() {}));
    _passCtrl.addListener(() => setState(() {}));
  }

  @override
  void dispose() {
    _phoneCtrl.dispose();
    _passCtrl.dispose();
    _phoneFocus.dispose();
    _passFocus.dispose();
    _anim.dispose();
    super.dispose();
  }

  Future<void> _onLogin() async {
    if (!_canLogin) return;
    String digits = _phoneCtrl.text.trim().replaceAll(' ', '');
    if (digits.startsWith('0')) {
      digits = digits.substring(1);
    }
    final phone = '0$digits';
    await ref
        .read(authProvider.notifier)
        .loginWithPassword(phone, _passCtrl.text.trim());
  }

  @override
  Widget build(BuildContext context) {
    final authState = ref.watch(authProvider);
    final bottomInset = MediaQuery.of(context).viewInsets.bottom;
    final safePad = MediaQuery.of(context).padding.bottom;

    // ── Password correct → go straight to buyer dashboard
    ref.listen<AuthState>(authProvider, (prev, next) {
      if (!next.isLoggedInViaPassword) return;
      ref.read(authProvider.notifier).resetPasswordLogin();
      Navigator.pushAndRemoveUntil(
        context,
        MaterialPageRoute(builder: (_) => MainPageBuyer()),
        (r) => false,
      );
    });

    // ── Error snackbar
    ref.listen<AuthState>(authProvider, (prev, next) {
      if (next.error == null || next.error == prev?.error) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(next.error!),
          backgroundColor: Colors.red.shade800,
          behavior: SnackBarBehavior.floating,
        ),
      );
      ref.read(authProvider.notifier).clearError();
    });

    return Scaffold(
      backgroundColor: AppColors.backgroundColor,
      resizeToAvoidBottomInset: true,
      body: SafeArea(
        child: FadeTransition(
          opacity: _fade,
          child: SlideTransition(
            position: _slide,
            child: Column(
              children: [
                // ── Back bar
                Padding(
                  padding: EdgeInsets.fromLTRB(8.w, 8.h, 16.w, 0),
                  child: Row(
                    children: [
                      IconButton(
                        icon: Icon(
                          Icons.arrow_back_rounded,
                          size: 22.sp,
                          color: AppColors.textPrimary,
                        ),
                        onPressed: () => Navigator.pop(context),
                      ),
                      const Spacer(),
                      Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(
                            Icons.eco_rounded,
                            size: 18.sp,
                            color: AppColors.deepGreen,
                          ),
                          SizedBox(width: 4.w),
                          Text(
                            'ZaraiLink',
                            style: GoogleFonts.inter(
                              fontSize: 15.sp,
                              fontWeight: FontWeight.w700,
                              color: AppColors.deepGreen,
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),

                // ── Scrollable form
                Expanded(
                  child: SingleChildScrollView(
                    padding: EdgeInsets.fromLTRB(24.w, 32.h, 24.w, 0),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.center,
                      children: [
                        // Icon
                        Container(
                          width: 72.w,
                          height: 72.w,
                          decoration: BoxDecoration(
                            color: AppColors.mintCream,
                            shape: BoxShape.circle,
                          ),
                          child: Icon(
                            Icons.shopping_cart_outlined,
                            size: 34.sp,
                            color: AppColors.pineGreen,
                          ),
                        ),
                        SizedBox(height: 20.h),

                        Text(
                          context.tr('buyer_login'),
                          style: GoogleFonts.inter(
                            fontSize: 26.sp,
                            fontWeight: FontWeight.w700,
                            color: AppColors.primaryDark,
                          ),
                        ),
                        SizedBox(height: 8.h),
                        Text(
                          context.tr('buyer_login_sub'),
                          style: GoogleFonts.inter(
                            fontSize: 13.sp,
                            color: AppColors.textSecondary,
                            height: 1.5,
                          ),
                          textAlign: TextAlign.center,
                        ),

                        SizedBox(height: 32.h),

                        // ── Phone
                        _fieldLabel(context.tr('phone_number')),
                        SizedBox(height: 8.h),
                        _phoneRow(),

                        SizedBox(height: 16.h),

                        // ── Password
                        _fieldLabel(context.tr('password')),
                        SizedBox(height: 8.h),
                        SizedBox(
                          height: 52.h,
                          child: TextField(
                            controller: _passCtrl,
                            focusNode: _passFocus,
                            obscureText: _obscure,
                            style: GoogleFonts.inter(
                              fontSize: 15.sp,
                              color: AppColors.textPrimary,
                            ),
                            decoration: _inputDeco(
                              hint: context.tr('enter_password'),
                              prefix: Icons.lock_outline_rounded,
                              suffix: IconButton(
                                icon: Icon(
                                  _obscure
                                      ? Icons.visibility_off_outlined
                                      : Icons.visibility_outlined,
                                  size: 18.sp,
                                  color: AppColors.textSecondary,
                                ),
                                onPressed: () =>
                                    setState(() => _obscure = !_obscure),
                              ),
                            ),
                          ),
                        ),

                        SizedBox(height: 28.h),

                        // ── Login button
                        AnimatedOpacity(
                          opacity: _canLogin ? 1.0 : 0.55,
                          duration: const Duration(milliseconds: 200),
                          child: SizedBox(
                            width: double.infinity,
                            height: 54.h,
                            child: ElevatedButton(
                              onPressed: (_canLogin && !authState.isLoading)
                                  ? _onLogin
                                  : null,
                              style: ElevatedButton.styleFrom(
                                backgroundColor: AppColors.deepGreen,
                                disabledBackgroundColor: AppColors.deepGreen,
                                foregroundColor: Colors.white,
                                disabledForegroundColor: Colors.white,
                                elevation: 0,
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(10.r),
                                ),
                                padding: EdgeInsets.zero,
                              ),
                              child: authState.isLoading
                                  ? SizedBox(
                                      width: 24.sp,
                                      height: 24.sp,
                                      child: const CircularProgressIndicator(
                                        color: Colors.white,
                                        strokeWidth: 2.5,
                                      ),
                                    )
                                  : Row(
                                      mainAxisAlignment:
                                          MainAxisAlignment.center,
                                      children: [
                                        Text(
                                          context.tr('login'),
                                          style: GoogleFonts.inter(
                                            fontSize: 15.sp,
                                            fontWeight: FontWeight.w600,
                                            color: Colors.white,
                                          ),
                                        ),
                                        SizedBox(width: 8.w),
                                        Icon(
                                          Icons.arrow_forward_rounded,
                                          size: 18.sp,
                                          color: Colors.white,
                                        ),
                                      ],
                                    ),
                            ),
                          ),
                        ),

                        SizedBox(height: 20.h),

                        // ── Sign up link
                        Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Text(
                              "Don't have an account? ",
                              style: GoogleFonts.inter(
                                fontSize: 13.sp,
                                color: AppColors.textSecondary,
                              ),
                            ),
                            GestureDetector(
                              onTap: () => Navigator.pushReplacement(
                                context,
                                MaterialPageRoute(
                                  builder: (_) => const BuyerSignupScreen(),
                                ),
                              ),
                              child: Text(
                                context.tr('create_account'),
                                style: GoogleFonts.inter(
                                  fontSize: 13.sp,
                                  fontWeight: FontWeight.w700,
                                  color: AppColors.primaryDark,
                                  decoration: TextDecoration.underline,
                                  decorationColor: AppColors.primaryDark,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ),

                // ── Bottom safe area
                SizedBox(height: bottomInset > 0 ? 16.h : safePad + 16.h),
              ],
            ),
          ),
        ),
      ),
    );
  }

  // ── Helpers ────────────────────────────────────────────────

  Widget _fieldLabel(String text) => Align(
    alignment: Alignment.centerLeft,
    child: Text(
      text,
      style: GoogleFonts.inter(
        fontSize: 14.sp,
        fontWeight: FontWeight.w600,
        color: AppColors.textPrimary,
      ),
    ),
  );

  Widget _phoneRow() {
    return Row(
      children: [
        // Country code
        Container(
          height: 52.h,
          padding: EdgeInsets.symmetric(horizontal: 12.w),
          decoration: BoxDecoration(
            color: AppColors.surfaceColor,
            borderRadius: BorderRadius.circular(10.r),
            border: Border.all(color: AppColors.dividerColor),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text('🇵🇰', style: TextStyle(fontSize: 20.sp)),
              SizedBox(width: 6.w),
              Text(
                '+92',
                style: GoogleFonts.inter(
                  fontSize: 15.sp,
                  fontWeight: FontWeight.w600,
                  color: AppColors.textPrimary,
                ),
              ),
              SizedBox(width: 4.w),
              Icon(
                Icons.keyboard_arrow_down_rounded,
                size: 18.sp,
                color: AppColors.textSecondary,
              ),
            ],
          ),
        ),
        SizedBox(width: 10.w),
        Expanded(
          child: SizedBox(
            height: 52.h,
            child: TextField(
              controller: _phoneCtrl,
              focusNode: _phoneFocus,
              keyboardType: TextInputType.phone,
              inputFormatters: [
                FilteringTextInputFormatter.digitsOnly,
                _PhoneFmt(),
              ],
              style: GoogleFonts.inter(
                fontSize: 15.sp,
                fontWeight: FontWeight.w500,
                color: AppColors.textPrimary,
              ),
              decoration: _inputDeco(hint: '300 1234567'),
            ),
          ),
        ),
      ],
    );
  }

  InputDecoration _inputDeco({
    required String hint,
    IconData? prefix,
    Widget? suffix,
  }) => InputDecoration(
    hintText: hint,
    hintStyle: GoogleFonts.inter(fontSize: 14.sp, color: AppColors.textHint),
    prefixIcon: prefix != null
        ? Icon(prefix, size: 18.sp, color: AppColors.textSecondary)
        : null,
    suffixIcon: suffix,
    filled: true,
    fillColor: AppColors.surfaceColor,
    contentPadding: EdgeInsets.symmetric(horizontal: 16.w, vertical: 0),
    border: OutlineInputBorder(
      borderRadius: BorderRadius.circular(10.r),
      borderSide: const BorderSide(color: AppColors.dividerColor, width: 1),
    ),
    enabledBorder: OutlineInputBorder(
      borderRadius: BorderRadius.circular(10.r),
      borderSide: const BorderSide(color: AppColors.dividerColor, width: 1),
    ),
    focusedBorder: OutlineInputBorder(
      borderRadius: BorderRadius.circular(10.r),
      borderSide: const BorderSide(color: AppColors.primaryDark, width: 1.5),
    ),
  );
}

class _PhoneFmt extends TextInputFormatter {
  @override
  TextEditingValue formatEditUpdate(TextEditingValue o, TextEditingValue n) {
    final d = n.text.replaceAll(' ', '');
    if (d.isEmpty) return n.copyWith(text: '');
    final buf = StringBuffer();
    for (int i = 0; i < d.length && i < 10; i++) {
      if (i == 3) buf.write(' ');
      buf.write(d[i]);
    }
    final f = buf.toString();
    return n.copyWith(
      text: f,
      selection: TextSelection.collapsed(offset: f.length),
    );
  }
}
