import 'package:zarailink_app/core/l10n/app_strings.dart';
import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:zarailink_app/core/theme/app_theme.dart';
import 'package:zarailink_app/features/auth/providers/auth_provider.dart';
import 'package:zarailink_app/features/auth/screens/profile_setup_screen.dart';
import 'package:zarailink_app/features/auth/widgets/step_progress_pills.dart';
import 'package:zarailink_app/features/marketplace/buyerside/MainPage.dart';
import 'package:zarailink_app/features/home/MainPage.dart';

// ============================================================
// Screen 1.3 — OTP Verification
// ============================================================

class OtpVerificationScreen extends ConsumerStatefulWidget {
  const OtpVerificationScreen({super.key});

  @override
  ConsumerState<OtpVerificationScreen> createState() =>
      _OtpVerificationScreenState();
}

class _OtpVerificationScreenState extends ConsumerState<OtpVerificationScreen>
    with SingleTickerProviderStateMixin {
  static const int _otpLength = 6;
  static const int _timerSeconds = 300;

  final List<TextEditingController> _controllers = List.generate(
    _otpLength,
    (_) => TextEditingController(),
  );
  final List<FocusNode> _focusNodes = List.generate(
    _otpLength,
    (_) => FocusNode(),
  );

  int _secondsLeft = _timerSeconds;
  Timer? _timer;

  late AnimationController _animController;
  late Animation<double> _cardFade;
  late Animation<Offset> _cardSlide;

  String get _otp => _controllers.map((c) => c.text).join();
  bool get _isComplete => _otp.length == _otpLength;

  @override
  void initState() {
    super.initState();
    SystemChrome.setSystemUIOverlayStyle(
      const SystemUiOverlayStyle(
        statusBarColor: Colors.transparent,
        statusBarIconBrightness: Brightness.dark,
      ),
    );
    _animController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 500),
    );
    _cardFade = CurvedAnimation(parent: _animController, curve: Curves.easeOut);
    _cardSlide = Tween<Offset>(
      begin: const Offset(0, 0.08),
      end: Offset.zero,
    ).animate(CurvedAnimation(parent: _animController, curve: Curves.easeOut));
    _animController.forward();
    _startTimer();
    for (final c in _controllers) {
      c.addListener(() => setState(() {}));
    }
  }

  void _startTimer() {
    _timer?.cancel();
    _secondsLeft = _timerSeconds;
    _timer = Timer.periodic(const Duration(seconds: 1), (t) {
      if (!mounted) {
        t.cancel();
        return;
      }
      setState(() {
        if (_secondsLeft > 0) {
          _secondsLeft--;
        } else {
          t.cancel();
        }
      });
    });
  }

  Future<void> _resendOtp() async {
    if (_secondsLeft > 0) return;
    await ref.read(authProvider.notifier).resendOtp();
    _startTimer();
  }

  void _onKeyInput(int index, String value) {
    if (value.isEmpty) {
      if (index > 0) {
        _controllers[index].clear();
        _focusNodes[index - 1].requestFocus();
      }
      return;
    }
    final digit = value.replaceAll(RegExp(r'[^0-9]'), '');
    if (digit.isEmpty) {
      _controllers[index].clear();
      return;
    }
    _controllers[index].text = digit[0];
    _controllers[index].selection = TextSelection.fromPosition(
      TextPosition(offset: 1),
    );
    if (index < _otpLength - 1) {
      _focusNodes[index + 1].requestFocus();
    } else {
      _focusNodes[index].unfocus();
    }
  }

  Future<void> _onVerify() async {
    if (!_isComplete) return;
    await ref.read(authProvider.notifier).verifyOtp(_otp);
  }

  String get _timerLabel {
    final m = (_secondsLeft ~/ 60).toString().padLeft(2, '0');
    final s = (_secondsLeft % 60).toString().padLeft(2, '0');
    return '$m:$s';
  }

  @override
  void dispose() {
    _timer?.cancel();
    for (final c in _controllers) {
      c.dispose();
    }
    for (final f in _focusNodes) {
      f.dispose();
    }
    _animController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final authState = ref.watch(authProvider);
    final phoneNumber = authState.phoneNumber ?? '+92 300 0000000';

    // ── Navigate after OTP success:
    //   Farmer (isNewUser=false) → MainPage (farmer dashboard)
    //   Farmer (isNewUser=true)  → ProfileSetupScreen
    //   Buyer  (OTP fallback)    → MainPageBuyer
    ref.listen<AuthState>(authProvider, (prev, next) {
      if (!next.isVerified) return;
      ref.read(authProvider.notifier).resetVerified();
      if (next.selectedRole == 'buyer') {
        Navigator.pushAndRemoveUntil(
          context,
          MaterialPageRoute(builder: (_) => MainPageBuyer()),
          (r) => false,
        );
      } else if (!next.isNewUser) {
        // Returning farmer → straight to dashboard
        Navigator.pushAndRemoveUntil(
          context,
          MaterialPageRoute(builder: (_) => MainPage()),
          (r) => false,
        );
      } else {
        // New farmer → needs to set up profile
        Navigator.push(
          context,
          MaterialPageRoute(builder: (_) => const ProfileSetupScreen()),
        );
      }
    });

    // ── Show error SnackBar + clear boxes
    ref.listen<AuthState>(authProvider, (prev, next) {
      if (next.error == null || next.error == prev?.error) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(next.error!),
          backgroundColor: Colors.red.shade800,
          behavior: SnackBarBehavior.floating,
        ),
      );
      for (final c in _controllers) {
        c.clear();
      }
      _focusNodes.first.requestFocus();
      ref.read(authProvider.notifier).clearError();
    });

    return Scaffold(
      backgroundColor: AppColors.backgroundColor,
      appBar: _buildAppBar(context),
      body: FadeTransition(
        opacity: _cardFade,
        child: SlideTransition(
          position: _cardSlide,
          child: Center(
            child: SingleChildScrollView(
              padding: EdgeInsets.symmetric(horizontal: 24.w, vertical: 32.h),
              child: _OtpCard(
                phoneNumber: phoneNumber,
                controllers: _controllers,
                focusNodes: _focusNodes,
                isComplete: _isComplete,
                isLoading: authState.isLoading,
                secondsLeft: _secondsLeft,
                timerLabel: _timerLabel,
                onKeyInput: _onKeyInput,
                onVerify: _onVerify,
                onResend: _resendOtp,
                onChangeNumber: () => Navigator.pop(context),
              ),
            ),
          ),
        ),
      ),
    );
  }

  PreferredSizeWidget _buildAppBar(BuildContext context) {
    final role = ref.read(authProvider).selectedRole;
    final totalSteps = role == 'farmer' ? 4 : 3;
    return PreferredSize(
      preferredSize: Size.fromHeight(56.h),
      child: Container(
        decoration: BoxDecoration(
          color: AppColors.backgroundColor,
          border: Border(
            bottom: BorderSide(color: AppColors.dividerColor, width: 0.8),
          ),
        ),
        child: SafeArea(
          child: Padding(
            padding: EdgeInsets.symmetric(horizontal: 8.w),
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
                StepProgressPills(currentStep: 1, totalSteps: totalSteps),
                const Spacer(),
                SizedBox(width: 48.w),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

// ============================================================
// OTP Card
// ============================================================

class _OtpCard extends StatelessWidget {
  final String phoneNumber;
  final List<TextEditingController> controllers;
  final List<FocusNode> focusNodes;
  final bool isComplete;
  final bool isLoading;
  final int secondsLeft;
  final String timerLabel;
  final void Function(int index, String value) onKeyInput;
  final VoidCallback onVerify;
  final VoidCallback onResend;
  final VoidCallback onChangeNumber;

  const _OtpCard({
    required this.phoneNumber,
    required this.controllers,
    required this.focusNodes,
    required this.isComplete,
    required this.isLoading,
    required this.secondsLeft,
    required this.timerLabel,
    required this.onKeyInput,
    required this.onVerify,
    required this.onResend,
    required this.onChangeNumber,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: EdgeInsets.fromLTRB(20.w, 28.h, 20.w, 24.h),
      decoration: BoxDecoration(
        color: AppColors.surfaceColor,
        borderRadius: BorderRadius.circular(16.r),
        border: Border.all(color: AppColors.dividerColor, width: 1),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.04),
            blurRadius: 16,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          // Lock icon
          Container(
            width: 64.w,
            height: 64.w,
            decoration: BoxDecoration(
              color: AppColors.green50,
              shape: BoxShape.circle,
            ),
            child: Icon(
              Icons.lock_rounded,
              size: 30.sp,
              color: AppColors.primaryDark,
            ),
          ),

          SizedBox(height: 18.h),

          Text(
            context.tr('verify_phone'),
            style: GoogleFonts.inter(
              fontSize: 20.sp,
              fontWeight: FontWeight.w700,
              color: AppColors.textPrimary,
              height: 1.2,
            ),
            textAlign: TextAlign.center,
          ),

          SizedBox(height: 8.h),

          Text(
            context.tr('otp_sent'),
            style: GoogleFonts.inter(
              fontSize: 13.sp,
              color: AppColors.textSecondary,
            ),
            textAlign: TextAlign.center,
          ),

          SizedBox(height: 4.h),

          Text(
            phoneNumber,
            style: GoogleFonts.inter(
              fontSize: 14.sp,
              fontWeight: FontWeight.w700,
              color: AppColors.textPrimary,
            ),
            textAlign: TextAlign.center,
          ),

          SizedBox(height: 24.h),

          // 6 OTP boxes
          _OtpBoxRow(
            controllers: controllers,
            focusNodes: focusNodes,
            onKeyInput: onKeyInput,
          ),

          SizedBox(height: 20.h),

          // Verify button
          SizedBox(
            width: double.infinity,
            height: 52.h,
            child: AnimatedOpacity(
              opacity: isComplete ? 1.0 : 0.50,
              duration: const Duration(milliseconds: 200),
              child: ElevatedButton(
                onPressed: (isComplete && !isLoading) ? onVerify : null,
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
                          color: Colors.white,
                          strokeWidth: 2.5,
                        ),
                      )
                    : Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Text(
                            context.tr('verify'),
                            style: GoogleFonts.inter(
                              fontSize: 15.sp,
                              fontWeight: FontWeight.w600,
                              color: Colors.white,
                            ),
                          ),
                          SizedBox(width: 8.w),
                          Icon(
                            Icons.check_circle_rounded,
                            size: 18.sp,
                            color: Colors.white,
                          ),
                        ],
                      ),
              ),
            ),
          ),

          SizedBox(height: 16.h),

          // Resend countdown
          GestureDetector(
            onTap: secondsLeft == 0 ? onResend : null,
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(
                  Icons.timer_outlined,
                  size: 15.sp,
                  color: AppColors.textSecondary,
                ),
                SizedBox(width: 5.w),
                Text(
                  context.tr('resend_in'),
                  style: GoogleFonts.inter(
                    fontSize: 13.sp,
                    color: AppColors.textSecondary,
                  ),
                ),
                Text(
                  timerLabel,
                  style: GoogleFonts.inter(
                    fontSize: 13.sp,
                    fontWeight: FontWeight.w700,
                    color: secondsLeft > 0
                        ? AppColors.orange800
                        : AppColors.deepGreen,
                  ),
                ),
              ],
            ),
          ),

          SizedBox(height: 10.h),

          GestureDetector(
            onTap: onChangeNumber,
            child: Text(
              context.tr('change_phone'),
              style: GoogleFonts.inter(
                fontSize: 13.sp,
                fontWeight: FontWeight.w600,
                color: AppColors.textPrimary,
                decoration: TextDecoration.underline,
                decorationColor: AppColors.textPrimary,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

// ============================================================
// OTP Box Row
// ============================================================

class _OtpBoxRow extends StatelessWidget {
  final List<TextEditingController> controllers;
  final List<FocusNode> focusNodes;
  final void Function(int index, String value) onKeyInput;

  const _OtpBoxRow({
    required this.controllers,
    required this.focusNodes,
    required this.onKeyInput,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: List.generate(
        6,
        (i) => _OtpBox(
          controller: controllers[i],
          focusNode: focusNodes[i],
          onChanged: (val) => onKeyInput(i, val),
        ),
      ),
    );
  }
}

class _OtpBox extends StatelessWidget {
  final TextEditingController controller;
  final FocusNode focusNode;
  final ValueChanged<String> onChanged;

  const _OtpBox({
    required this.controller,
    required this.focusNode,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    final isFilled = controller.text.isNotEmpty;
    return SizedBox(
      width: 44.w,
      height: 52.h,
      child: TextField(
        controller: controller,
        focusNode: focusNode,
        textAlign: TextAlign.center,
        keyboardType: TextInputType.number,
        maxLength: 1,
        onChanged: onChanged,
        inputFormatters: [FilteringTextInputFormatter.digitsOnly],
        style: GoogleFonts.inter(
          fontSize: 20.sp,
          fontWeight: FontWeight.w700,
          color: AppColors.textPrimary,
        ),
        decoration: InputDecoration(
          counterText: '',
          filled: true,
          fillColor: isFilled ? AppColors.slate50 : AppColors.surfaceColor,
          contentPadding: EdgeInsets.zero,
          border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(10.r),
            borderSide: BorderSide(color: AppColors.dividerColor, width: 1),
          ),
          enabledBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(10.r),
            borderSide: BorderSide(
              color: isFilled ? AppColors.primaryDark : AppColors.dividerColor,
              width: isFilled ? 1.5 : 1.0,
            ),
          ),
          focusedBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(10.r),
            borderSide: BorderSide(color: AppColors.primaryDark, width: 1.8),
          ),
        ),
      ),
    );
  }
}
