import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:zarailink_app/core/theme/app_theme.dart';
import 'package:zarailink_app/features/auth/screens/profile_setup_screen.dart';
import 'package:zarailink_app/features/auth/repositories/auth_repository.dart';

// ============================================================
// Screen 1.3 — OTP Verification
// Layout: AppBar | pageBg | centered white card
// ============================================================

class OtpVerificationScreen extends StatefulWidget {
  final String phoneNumber;
  final String role;
  const OtpVerificationScreen({
    super.key,
    this.phoneNumber = '+92 300 1234567',
    this.role = 'farmer',
  });

  @override
  State<OtpVerificationScreen> createState() => _OtpVerificationScreenState();
}

class _OtpVerificationScreenState extends State<OtpVerificationScreen>
    with SingleTickerProviderStateMixin {
  static const int _otpLength = 6;
  static const int _timerSeconds = 60;

  // One controller + focus node per box
  final List<TextEditingController> _controllers =
      List.generate(_otpLength, (_) => TextEditingController());
  final List<FocusNode> _focusNodes =
      List.generate(_otpLength, (_) => FocusNode());

  // Countdown timer
  int _secondsLeft = _timerSeconds;
  Timer? _timer;

  // Entry animation
  late AnimationController _animController;
  late Animation<double> _cardFade;
  late Animation<Offset> _cardSlide;

  bool _isLoading = false;

  String get _otp => _controllers.map((c) => c.text).join();
  bool get _isComplete => _otp.length == _otpLength;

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
    _cardFade = CurvedAnimation(parent: _animController, curve: Curves.easeOut);
    _cardSlide = Tween<Offset>(
      begin: const Offset(0, 0.08),
      end: Offset.zero,
    ).animate(CurvedAnimation(parent: _animController, curve: Curves.easeOut));

    _animController.forward();
    _startTimer();

    // Listen for changes on each controller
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

  void _resendOtp() {
    if (_secondsLeft > 0) return;
    // TODO: trigger actual resend
    _startTimer();
  }

  void _onKeyInput(int index, String value) {
    if (value.isEmpty) {
      // Backspace — move to previous
      if (index > 0) {
        _controllers[index].clear();
        _focusNodes[index - 1].requestFocus();
      }
      return;
    }

    // Accept only one digit
    final digit = value.replaceAll(RegExp(r'[^0-9]'), '');
    if (digit.isEmpty) {
      _controllers[index].clear();
      return;
    }

    _controllers[index].text = digit[0];
    _controllers[index].selection = TextSelection.fromPosition(
      TextPosition(offset: 1),
    );

    // Advance to next box
    if (index < _otpLength - 1) {
      _focusNodes[index + 1].requestFocus();
    } else {
      _focusNodes[index].unfocus();
    }
  }

  Future<void> _onVerify() async {
    if (!_isComplete || _isLoading) return;
    
    setState(() => _isLoading = true);
    
    try {
      await AuthRepository.instance.verifyOtp(widget.phoneNumber, _otp);
      
      if (!mounted) return;
      Navigator.push(
        context,
        MaterialPageRoute(builder: (_) => const ProfileSetupScreen()),
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(e.toString()),
          backgroundColor: Colors.red.shade800,
        ),
      );
      // Clear controllers on error for a fresh attempt
      for (final c in _controllers) c.clear();
      _focusNodes.first.requestFocus();
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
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
    return Scaffold(
      backgroundColor: ZaraiColors.pageBg,
      appBar: _buildAppBar(context),
      body: FadeTransition(
        opacity: _cardFade,
        child: SlideTransition(
          position: _cardSlide,
          child: Center(
            child: SingleChildScrollView(
              padding: EdgeInsets.symmetric(horizontal: 24.w, vertical: 32.h),
              child: _OtpCard(
                phoneNumber: widget.phoneNumber,
                controllers: _controllers,
                focusNodes: _focusNodes,
                isComplete: _isComplete,
                isLoading: _isLoading,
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
    return PreferredSize(
      preferredSize: Size.fromHeight(56.h),
      child: Container(
        decoration: BoxDecoration(
          color: ZaraiColors.pageBg,
          border: Border(
            bottom: BorderSide(color: ZaraiColors.divider, width: 0.8),
          ),
        ),
        child: SafeArea(
          child: Padding(
            padding: EdgeInsets.symmetric(horizontal: 8.w),
            child: Row(
              children: [
                // Back
                IconButton(
                  icon: Icon(
                    Icons.arrow_back_rounded,
                    size: 22.sp,
                    color: ZaraiColors.textPrimary,
                  ),
                  onPressed: () => Navigator.pop(context),
                ),

                // Centered title
                Expanded(
                  child: Text(
                    'ZaraiLink',
                    textAlign: TextAlign.center,
                    style: GoogleFonts.inter(
                      fontSize: 17.sp,
                      fontWeight: FontWeight.w700,
                      color: ZaraiColors.textPrimary,
                      letterSpacing: -0.3,
                    ),
                  ),
                ),

                // Spacer to balance back button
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
// OTP Card — white rounded card containing everything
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
        color: ZaraiColors.cardSurface,
        borderRadius: BorderRadius.circular(16.r),
        border: Border.all(color: ZaraiColors.divider, width: 1),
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
          // Lock icon in green circle
          Container(
            width: 64.w,
            height: 64.w,
            decoration: BoxDecoration(
              color: ZaraiColors.primaryTint,
              shape: BoxShape.circle,
            ),
            child: Icon(
              Icons.lock_rounded,
              size: 30.sp,
              color: ZaraiColors.primaryDark,
            ),
          ),

          SizedBox(height: 18.h),

          // Title
          Text(
            'Verify Phone Number',
            style: GoogleFonts.inter(
              fontSize: 20.sp,
              fontWeight: FontWeight.w700,
              color: ZaraiColors.textPrimary,
              height: 1.2,
            ),
            textAlign: TextAlign.center,
          ),

          SizedBox(height: 8.h),

          // Subtitle
          Text(
            'We sent a 6-digit code to',
            style: GoogleFonts.inter(
              fontSize: 13.sp,
              fontWeight: FontWeight.w400,
              color: ZaraiColors.textSecondary,
            ),
            textAlign: TextAlign.center,
          ),

          SizedBox(height: 4.h),

          // Phone number (bold)
          Text(
            phoneNumber,
            style: GoogleFonts.inter(
              fontSize: 14.sp,
              fontWeight: FontWeight.w700,
              color: ZaraiColors.textPrimary,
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
                onPressed: isComplete ? onVerify : null,
                style: ElevatedButton.styleFrom(
                  backgroundColor: ZaraiColors.primaryDark,
                  disabledBackgroundColor: ZaraiColors.primaryDark,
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
                        child: CircularProgressIndicator(
                          color: Colors.white,
                          strokeWidth: 2.5,
                        ),
                      )
                    : Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Text(
                            'Verify',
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
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(
                Icons.timer_outlined,
                size: 15.sp,
                color: ZaraiColors.textSecondary,
              ),
              SizedBox(width: 5.w),
              Text(
                'Resend code in ',
                style: GoogleFonts.inter(
                  fontSize: 13.sp,
                  color: ZaraiColors.textSecondary,
                ),
              ),
              Text(
                timerLabel,
                style: GoogleFonts.inter(
                  fontSize: 13.sp,
                  fontWeight: FontWeight.w700,
                  color: secondsLeft > 0
                      ? ZaraiColors.warningText
                      : ZaraiColors.primary,
                ),
              ),
            ],
          ),

          SizedBox(height: 10.h),

          // Change phone number link
          GestureDetector(
            onTap: onChangeNumber,
            child: Text(
              'Change Phone Number',
              style: GoogleFonts.inter(
                fontSize: 13.sp,
                fontWeight: FontWeight.w600,
                color: ZaraiColors.textPrimary,
                decoration: TextDecoration.underline,
                decorationColor: ZaraiColors.textPrimary,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

// ============================================================
// OTP Box Row — 6 individual digit boxes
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
      children: List.generate(6, (i) {
        return _OtpBox(
          controller: controllers[i],
          focusNode: focusNodes[i],
          onChanged: (val) => onKeyInput(i, val),
        );
      }),
    );
  }
}

// ============================================================
// Single OTP Box
// ============================================================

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
          color: ZaraiColors.textPrimary,
        ),
        decoration: InputDecoration(
          counterText: '',
          filled: true,
          fillColor: isFilled ? ZaraiColors.subtleSurface : ZaraiColors.cardSurface,
          contentPadding: EdgeInsets.zero,
          border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(10.r),
            borderSide: BorderSide(color: ZaraiColors.divider, width: 1),
          ),
          enabledBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(10.r),
            borderSide: BorderSide(
              color: isFilled ? ZaraiColors.primaryDark : ZaraiColors.divider,
              width: isFilled ? 1.5 : 1.0,
            ),
          ),
          focusedBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(10.r),
            borderSide: BorderSide(
              color: ZaraiColors.primaryDark,
              width: 1.8,
            ),
          ),
        ),
      ),
    );
  }
}
