import 'package:zarailink_app/core/l10n/app_strings.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:zarailink_app/core/theme/app_theme.dart';
import 'package:zarailink_app/features/auth/providers/auth_provider.dart';
import 'package:zarailink_app/features/auth/screens/otp_verification_screen.dart';
import 'package:zarailink_app/features/auth/screens/farmer_login_screen.dart';
import 'package:zarailink_app/features/auth/widgets/step_progress_pills.dart';

// ============================================================
// Screen 1.2b — Farmer Signup Screen
// ============================================================

class FarmerSignupScreen extends ConsumerStatefulWidget {
  const FarmerSignupScreen({super.key});

  @override
  ConsumerState<FarmerSignupScreen> createState() => _FarmerSignupScreenState();
}

class _FarmerSignupScreenState extends ConsumerState<FarmerSignupScreen>
    with SingleTickerProviderStateMixin {
  final TextEditingController _phoneController = TextEditingController();
  final FocusNode _phoneFocus = FocusNode();

  late AnimationController _animController;
  late Animation<double> _fadeIn;
  late Animation<Offset> _slideUp;

  bool get _canProceed =>
      _phoneController.text.replaceAll(' ', '').length >= 10;

  @override
  void initState() {
    super.initState();

    SystemChrome.setSystemUIOverlayStyle(const SystemUiOverlayStyle(
      statusBarColor: Colors.transparent,
      statusBarIconBrightness: Brightness.dark,
    ));

    _animController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 500),
    );

    _fadeIn = CurvedAnimation(parent: _animController, curve: Curves.easeOut);
    _slideUp = Tween<Offset>(
      begin: const Offset(0, 0.06),
      end: Offset.zero,
    ).animate(CurvedAnimation(parent: _animController, curve: Curves.easeOut));

    _animController.forward();
    _phoneController.addListener(() => setState(() {}));
  }

  @override
  void dispose() {
    _phoneController.dispose();
    _phoneFocus.dispose();
    _animController.dispose();
    super.dispose();
  }

  Future<void> _onSendOtp() async {
    if (!_canProceed) return;
    String digits = _phoneController.text.trim().replaceAll(' ', '');
    if (digits.startsWith('0')) {
      digits = digits.substring(1);
    }
    final phone = '+92$digits';
    await ref.read(authProvider.notifier).requestFarmerSignupOtp(
      phoneNumber: phone,
      fullName: 'New User',
    );
  }

  @override
  Widget build(BuildContext context) {
    final bottomInset = MediaQuery.of(context).viewInsets.bottom;
    final bottomPadding = MediaQuery.of(context).padding.bottom;
    final authState = ref.watch(authProvider);

    // ── Navigate to OTP screen on success
    ref.listen<AuthState>(authProvider, (prev, next) {
      if (!next.isOtpSent) return;
      ref.read(authProvider.notifier).resetOtpSent();
      Navigator.push(
        context,
        MaterialPageRoute(builder: (_) => const OtpVerificationScreen()),
      );
    });

    // ── Show error SnackBar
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
          opacity: _fadeIn,
          child: SlideTransition(
            position: _slideUp,
            child: Column(
              children: [
                // ── Top bar: Back + Progress
                _TopBar(
                  onBack: () => Navigator.pop(context),
                  totalSteps: 4, // farmer always has 4 steps
                ),

                // ── Scrollable content
                Expanded(
                  child: SingleChildScrollView(
                    padding: EdgeInsets.fromLTRB(24.w, 36.h, 24.w, 0),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.center,
                      children: [
                        Text(
                          context.tr('create_farmer_account'),
                          style: GoogleFonts.inter(
                            fontSize: 26.sp,
                            fontWeight: FontWeight.w700,
                            color: AppColors.primaryDark,
                            height: 1.2,
                          ),
                          textAlign: TextAlign.center,
                        ),

                        SizedBox(height: 10.h),

                        Text(
                          context.tr('farmer_signup_sub'),
                          style: GoogleFonts.inter(
                            fontSize: 14.sp,
                            fontWeight: FontWeight.w400,
                            color: AppColors.textSecondary,
                            height: 1.5,
                          ),
                          textAlign: TextAlign.center,
                        ),

                        SizedBox(height: 32.h),

                        Align(
                          alignment: Alignment.centerLeft,
                          child: Text(
                            context.tr('phone_number'),
                            style: GoogleFonts.inter(
                              fontSize: 14.sp,
                              fontWeight: FontWeight.w600,
                              color: AppColors.textPrimary,
                            ),
                          ),
                        ),

                        SizedBox(height: 8.h),

                        _PhoneInputRow(
                          controller: _phoneController,
                          focusNode: _phoneFocus,
                        ),

                        SizedBox(height: 28.h),

                        Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Text(
                              context.tr('have_account'),
                              style: GoogleFonts.inter(
                                fontSize: 13.sp,
                                color: AppColors.textSecondary,
                              ),
                            ),
                            GestureDetector(
                              onTap: () => Navigator.pushReplacement(
                                context,
                                MaterialPageRoute(
                                  builder: (_) => const FarmerLoginScreen(),
                                ),
                              ),
                              child: Text(
                                context.tr('login'),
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
                        
                        SizedBox(height: 20.h),
                      ],
                    ),
                  ),
                ),

                // ── Pinned bottom: button + T&C
                _BottomCta(
                  canProceed: _canProceed,
                  isLoading: authState.isLoading,
                  onSendOtp: _onSendOtp,
                  bottomPadding: bottomInset > 0 ? 16.h : bottomPadding + 24.h,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

// ============================================================
// Top Bar — Back button + progress pills
// ============================================================

class _TopBar extends StatelessWidget {
  final VoidCallback onBack;
  final int totalSteps;
  const _TopBar({required this.onBack, required this.totalSteps});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.fromLTRB(16.w, 12.h, 20.w, 0),
      child: Row(
        children: [
          GestureDetector(
            onTap: onBack,
            behavior: HitTestBehavior.opaque,
            child: Row(
              children: [
                Icon(Icons.arrow_back_rounded,
                    size: 20.sp, color: AppColors.textPrimary),
                SizedBox(width: 6.w),
                Text(
                  context.tr('back'),
                  style: GoogleFonts.inter(
                    fontSize: 14.sp,
                    fontWeight: FontWeight.w500,
                    color: AppColors.textPrimary,
                  ),
                ),
              ],
            ),
          ),
          const Spacer(),
          StepProgressPills(currentStep: 0, totalSteps: totalSteps),
        ],
      ),
    );
  }
}

// ============================================================
// Phone Input Row
// ============================================================

class _PhoneInputRow extends StatelessWidget {
  final TextEditingController controller;
  final FocusNode focusNode;
  const _PhoneInputRow({required this.controller, required this.focusNode});

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        _CountryCodeBox(),
        SizedBox(width: 10.w),
        Expanded(
          child: SizedBox(
            height: 52.h,
            child: TextField(
              controller: controller,
              focusNode: focusNode,
              keyboardType: TextInputType.phone,
              inputFormatters: [
                FilteringTextInputFormatter.digitsOnly,
                _PhoneNumberFormatter(),
              ],
              style: GoogleFonts.inter(
                fontSize: 15.sp,
                fontWeight: FontWeight.w500,
                color: AppColors.textPrimary,
                letterSpacing: 0.5,
              ),
              decoration: InputDecoration(
                hintText: '300 1234567',
                hintStyle: GoogleFonts.inter(
                    fontSize: 15.sp,
                    color: AppColors.textHint,
                    letterSpacing: 0.5),
                filled: true,
                fillColor: AppColors.surfaceColor,
                contentPadding:
                    EdgeInsets.symmetric(horizontal: 16.w, vertical: 0),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(10.r),
                  borderSide:
                      const BorderSide(color: AppColors.dividerColor, width: 1),
                ),
                enabledBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(10.r),
                  borderSide:
                      const BorderSide(color: AppColors.dividerColor, width: 1),
                ),
                focusedBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(10.r),
                  borderSide: const BorderSide(
                      color: AppColors.primaryDark, width: 1.5),
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }
}

class _CountryCodeBox extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Container(
      height: 52.h,
      padding: EdgeInsets.symmetric(horizontal: 12.w),
      decoration: BoxDecoration(
        color: AppColors.surfaceColor,
        borderRadius: BorderRadius.circular(10.r),
        border: Border.all(color: AppColors.dividerColor, width: 1),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text('🇵🇰', style: TextStyle(fontSize: 20.sp)),
          SizedBox(width: 6.w),
          Text('+92',
              style: GoogleFonts.inter(
                  fontSize: 15.sp,
                  fontWeight: FontWeight.w600,
                  color: AppColors.textPrimary)),
          SizedBox(width: 4.w),
          Icon(Icons.keyboard_arrow_down_rounded,
              size: 18.sp, color: AppColors.textSecondary),
        ],
      ),
    );
  }
}

class _PhoneNumberFormatter extends TextInputFormatter {
  @override
  TextEditingValue formatEditUpdate(
      TextEditingValue oldValue, TextEditingValue newValue) {
    final digits = newValue.text.replaceAll(' ', '');
    if (digits.isEmpty) return newValue.copyWith(text: '');
    final buffer = StringBuffer();
    for (int i = 0; i < digits.length && i < 10; i++) {
      if (i == 3) buffer.write(' ');
      buffer.write(digits[i]);
    }
    final formatted = buffer.toString();
    return newValue.copyWith(
      text: formatted,
      selection: TextSelection.collapsed(offset: formatted.length),
    );
  }
}

// ============================================================
// Pinned Bottom CTA
// ============================================================

class _BottomCta extends StatelessWidget {
  final bool canProceed;
  final bool isLoading;
  final VoidCallback onSendOtp;
  final double bottomPadding;

  const _BottomCta({
    required this.canProceed,
    required this.isLoading,
    required this.onSendOtp,
    required this.bottomPadding,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      color: AppColors.backgroundColor,
      padding: EdgeInsets.fromLTRB(24.w, 12.h, 24.w, bottomPadding),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          AnimatedOpacity(
            opacity: canProceed ? 1.0 : 0.55,
            duration: const Duration(milliseconds: 200),
            child: SizedBox(
              width: double.infinity,
              height: 54.h,
              child: ElevatedButton(
                onPressed: (canProceed && !isLoading) ? onSendOtp : null,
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
                child: isLoading
                    ? SizedBox(
                        width: 24.sp,
                        height: 24.sp,
                        child: const CircularProgressIndicator(
                            color: Colors.white, strokeWidth: 2.5),
                      )
                    : Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Text(context.tr('send_otp'),
                              style: GoogleFonts.inter(
                                  fontSize: 15.sp,
                                  fontWeight: FontWeight.w600,
                                  color: Colors.white,
                                  letterSpacing: 0.1)),
                          SizedBox(width: 8.w),
                          Icon(Icons.arrow_forward_rounded,
                              size: 18.sp, color: Colors.white),
                        ],
                      ),
              ),
            ),
          ),

          SizedBox(height: 14.h),

          RichText(
            textAlign: TextAlign.center,
            text: TextSpan(
              style: GoogleFonts.inter(
                  fontSize: 12.sp,
                  color: AppColors.textSecondary,
                  height: 1.5),
              children: [
                TextSpan(text: context.tr('terms_prefix')),
                TextSpan(
                  text: context.tr('terms_conditions'),
                  style: GoogleFonts.inter(
                    fontSize: 12.sp,
                    fontWeight: FontWeight.w600,
                    color: AppColors.primaryDark,
                    decoration: TextDecoration.underline,
                    decorationColor: AppColors.primaryDark,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
