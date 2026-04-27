import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:zarailink_app/core/theme/app_theme.dart';
import 'package:zarailink_app/features/auth/screens/otp_verification_screen.dart';
import 'package:zarailink_app/features/auth/repositories/auth_repository.dart';

// ============================================================
// Screen 1.2 — Phone Number Entry
// Layout: Back + Progress bar | Title | Phone row | CTA pinned
// ============================================================

class PhoneEntryScreen extends StatefulWidget {
  /// 'farmer' | 'buyer' — selected on RoleSelectionScreen
  final String role;
  const PhoneEntryScreen({super.key, this.role = 'farmer'});

  @override
  State<PhoneEntryScreen> createState() => _PhoneEntryScreenState();
}

class _PhoneEntryScreenState extends State<PhoneEntryScreen>
    with SingleTickerProviderStateMixin {
  final TextEditingController _phoneController = TextEditingController();
  final FocusNode _phoneFocus = FocusNode();

  late AnimationController _animController;
  late Animation<double> _fadeIn;
  late Animation<Offset> _slideUp;

  bool _isLoading = false;

  bool get _canProceed => _phoneController.text.replaceAll(' ', '').length >= 10;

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
    if (!_canProceed || _isLoading) return;
    
    setState(() => _isLoading = true);
    
    final phone = '+92${_phoneController.text.trim().replaceAll(' ', '')}';
    
    try {
      await AuthRepository.instance.requestOtp(phone, role: widget.role);
      
      if (!mounted) return;
      Navigator.push(
        context,
        MaterialPageRoute(
          builder: (_) => OtpVerificationScreen(
            phoneNumber: phone,
            role: widget.role,
          ),
        ),
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(e.toString()),
          backgroundColor: Colors.red.shade800,
        ),
      );
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final bottomInset = MediaQuery.of(context).viewInsets.bottom;
    final bottomPadding = MediaQuery.of(context).padding.bottom;

    return Scaffold(
      backgroundColor: ZaraiColors.pageBg,
      resizeToAvoidBottomInset: true,
      body: SafeArea(
        child: FadeTransition(
          opacity: _fadeIn,
          child: SlideTransition(
            position: _slideUp,
            child: Column(
              children: [
                // ── Top bar: Back + Progress
                _TopBar(onBack: () => Navigator.pop(context)),

                // ── Scrollable content
                Expanded(
                  child: SingleChildScrollView(
                    padding: EdgeInsets.fromLTRB(24.w, 36.h, 24.w, 0),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.center,
                      children: [
                        // Title
                        Text(
                          'Welcome!',
                          style: GoogleFonts.inter(
                            fontSize: 28.sp,
                            fontWeight: FontWeight.w700,
                            color: ZaraiColors.primaryDark,
                            height: 1.2,
                          ),
                          textAlign: TextAlign.center,
                        ),

                        SizedBox(height: 10.h),

                        // Subtitle
                        Text(
                          'Enter your phone number to get started.',
                          style: GoogleFonts.inter(
                            fontSize: 14.sp,
                            fontWeight: FontWeight.w400,
                            color: ZaraiColors.textSecondary,
                            height: 1.5,
                          ),
                          textAlign: TextAlign.center,
                        ),

                        SizedBox(height: 32.h),

                        // Label
                        Align(
                          alignment: Alignment.centerLeft,
                          child: Text(
                            'Phone Number',
                            style: GoogleFonts.inter(
                              fontSize: 14.sp,
                              fontWeight: FontWeight.w600,
                              color: ZaraiColors.textPrimary,
                            ),
                          ),
                        ),

                        SizedBox(height: 8.h),

                        // Country code + Phone input row
                        _PhoneInputRow(
                          controller: _phoneController,
                          focusNode: _phoneFocus,
                        ),
                      ],
                    ),
                  ),
                ),

                // ── Pinned bottom: button + T&C
                _BottomCta(
                  canProceed: _canProceed,
                  isLoading: _isLoading,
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
// Top Bar — Back button + 3-step progress pills
// ============================================================

class _TopBar extends StatelessWidget {
  final VoidCallback onBack;
  const _TopBar({required this.onBack});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.fromLTRB(16.w, 12.h, 20.w, 0),
      child: Row(
        children: [
          // Back button
          GestureDetector(
            onTap: onBack,
            behavior: HitTestBehavior.opaque,
            child: Row(
              children: [
                Icon(
                  Icons.arrow_back_rounded,
                  size: 20.sp,
                  color: ZaraiColors.textPrimary,
                ),
                SizedBox(width: 6.w),
                Text(
                  'Back',
                  style: GoogleFonts.inter(
                    fontSize: 14.sp,
                    fontWeight: FontWeight.w500,
                    color: ZaraiColors.textPrimary,
                  ),
                ),
              ],
            ),
          ),

          const Spacer(),

          // Progress pills — step 1 of 3
          _ProgressPills(currentStep: 0, totalSteps: 3),
        ],
      ),
    );
  }
}

// ============================================================
// Progress Pills
// ============================================================

class _ProgressPills extends StatelessWidget {
  final int currentStep;
  final int totalSteps;
  const _ProgressPills({required this.currentStep, required this.totalSteps});

  @override
  Widget build(BuildContext context) {
    return Row(
      children: List.generate(totalSteps, (i) {
        final isActive = i == currentStep;
        return Container(
          margin: EdgeInsets.only(left: i == 0 ? 0 : 5.w),
          width: isActive ? 28.w : 20.w,
          height: 4.h,
          decoration: BoxDecoration(
            color: isActive
                ? ZaraiColors.primaryDark
                : ZaraiColors.divider,
            borderRadius: BorderRadius.circular(10.r),
          ),
        );
      }),
    );
  }
}

// ============================================================
// Phone Input Row — [🇵🇰 +92 ▾] [number field]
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
        // Country code picker
        _CountryCodeBox(),

        SizedBox(width: 10.w),

        // Number input field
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
                color: ZaraiColors.textPrimary,
                letterSpacing: 0.5,
              ),
              decoration: InputDecoration(
                hintText: '300 1234567',
                hintStyle: GoogleFonts.inter(
                  fontSize: 15.sp,
                  color: ZaraiColors.textHint,
                  letterSpacing: 0.5,
                ),
                filled: true,
                fillColor: ZaraiColors.cardSurface,
                contentPadding: EdgeInsets.symmetric(
                  horizontal: 16.w,
                  vertical: 0,
                ),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(10.r),
                  borderSide: const BorderSide(
                      color: ZaraiColors.divider, width: 1),
                ),
                enabledBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(10.r),
                  borderSide: const BorderSide(
                      color: ZaraiColors.divider, width: 1),
                ),
                focusedBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(10.r),
                  borderSide: const BorderSide(
                      color: ZaraiColors.primaryDark, width: 1.5),
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }
}

// ============================================================
// Country Code Box — 🇵🇰 +92 ▾
// ============================================================

class _CountryCodeBox extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Container(
      height: 52.h,
      padding: EdgeInsets.symmetric(horizontal: 12.w),
      decoration: BoxDecoration(
        color: ZaraiColors.cardSurface,
        borderRadius: BorderRadius.circular(10.r),
        border: Border.all(color: ZaraiColors.divider, width: 1),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          // Pakistan flag emoji
          Text('🇵🇰', style: TextStyle(fontSize: 20.sp)),

          SizedBox(width: 6.w),

          Text(
            '+92',
            style: GoogleFonts.inter(
              fontSize: 15.sp,
              fontWeight: FontWeight.w600,
              color: ZaraiColors.textPrimary,
            ),
          ),

          SizedBox(width: 4.w),

          Icon(
            Icons.keyboard_arrow_down_rounded,
            size: 18.sp,
            color: ZaraiColors.textSecondary,
          ),
        ],
      ),
    );
  }
}

// ============================================================
// Phone Number Formatter — formats as "3XX XXXXXXX"
// ============================================================

class _PhoneNumberFormatter extends TextInputFormatter {
  @override
  TextEditingValue formatEditUpdate(
    TextEditingValue oldValue,
    TextEditingValue newValue,
  ) {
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
// Pinned Bottom CTA — Send OTP button + T&C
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
      color: ZaraiColors.pageBg,
      padding: EdgeInsets.fromLTRB(24.w, 12.h, 24.w, bottomPadding),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          // Send OTP button
          AnimatedOpacity(
            opacity: canProceed ? 1.0 : 0.55,
            duration: const Duration(milliseconds: 200),
            child: SizedBox(
              width: double.infinity,
              height: 54.h,
              child: ElevatedButton(
                onPressed: canProceed ? onSendOtp : null,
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
                            'Send OTP',
                            style: GoogleFonts.inter(
                              fontSize: 15.sp,
                              fontWeight: FontWeight.w600,
                              color: Colors.white,
                              letterSpacing: 0.1,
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

          SizedBox(height: 14.h),

          // T&C text
          RichText(
            textAlign: TextAlign.center,
            text: TextSpan(
              style: GoogleFonts.inter(
                fontSize: 12.sp,
                color: ZaraiColors.textSecondary,
                height: 1.5,
              ),
              children: [
                const TextSpan(text: 'By continuing, you agree to our '),
                TextSpan(
                  text: 'Terms & Conditions',
                  style: GoogleFonts.inter(
                    fontSize: 12.sp,
                    fontWeight: FontWeight.w600,
                    color: ZaraiColors.primaryDark,
                    decoration: TextDecoration.underline,
                    decorationColor: ZaraiColors.primaryDark,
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
