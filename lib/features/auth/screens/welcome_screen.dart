import 'package:zarailink_app/core/l10n/app_strings.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:zarailink_app/core/theme/app_theme.dart';
import 'package:zarailink_app/features/auth/screens/phone_entry_screen.dart';
import 'package:zarailink_app/features/auth/screens/role_selection_screen.dart';

// ============================================================
// Screen 1.1b — Welcome Screen
// Layout: Column — top 60% hero image, bottom 40% CTA
// ============================================================

class WelcomeScreen extends StatefulWidget {
  const WelcomeScreen({super.key});

  @override
  State<WelcomeScreen> createState() => _WelcomeScreenState();
}

class _WelcomeScreenState extends State<WelcomeScreen>
    with SingleTickerProviderStateMixin {
  late AnimationController _controller;
  late Animation<double> _fadeIn;
  late Animation<Offset> _slideUp;

  String _lang = 'ur';

  @override
  void initState() {
    super.initState();

    SystemChrome.setSystemUIOverlayStyle(const SystemUiOverlayStyle(
      statusBarColor: Colors.transparent,
      statusBarIconBrightness: Brightness.light,
    ));

    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 600),
    );

    _fadeIn = CurvedAnimation(parent: _controller, curve: Curves.easeOut);
    _slideUp = Tween<Offset>(
      begin: const Offset(0, 0.06),
      end: Offset.zero,
    ).animate(CurvedAnimation(parent: _controller, curve: Curves.easeOut));

    Future.delayed(const Duration(milliseconds: 120), () {
      if (mounted) _controller.forward();
    });
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _toggleLanguage() {
    final next = toggleAppLanguage(context);
    setState(() => _lang = next);
  }

  @override
  Widget build(BuildContext context) {
    final screenHeight = 1.sh;

    return Scaffold(
      backgroundColor: AppColors.backgroundColor,
      body: Column(
        children: [
          // ── TOP 60%: Hero image with gradient fade at bottom
          SizedBox(
            height: screenHeight * 0.60,
            width: double.infinity,
            child: Stack(
              fit: StackFit.expand,
              children: [
                // Farmer photo
                Image.asset(
                  'assets/images/farmer_hero.jpg',
                  fit: BoxFit.cover,
                  alignment: Alignment.topCenter,
                  errorBuilder: (_, __, ___) => Container(
                    decoration: const BoxDecoration(
                      gradient: LinearGradient(
                        begin: Alignment.topCenter,
                        end: Alignment.bottomCenter,
                        colors: [Color(0xFF2D6A4F), Color(0xFF1B4332)],
                      ),
                    ),
                    child: Center(
                      child: Icon(
                        Icons.agriculture_rounded,
                        size: 90.sp,
                        color: Colors.white24,
                      ),
                    ),
                  ),
                ),

                // White gradient fade — bottom of image into pageBg
                Positioned(
                  bottom: 0,
                  left: 0,
                  right: 0,
                  height: 140.h,
                  child: DecoratedBox(
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        begin: Alignment.topCenter,
                        end: Alignment.bottomCenter,
                        colors: [
                          Colors.transparent,
                          AppColors.backgroundColor.withValues(alpha: 0.55),
                          AppColors.backgroundColor.withValues(alpha: 0.90),
                          AppColors.backgroundColor,
                        ],
                        stops: const [0.0, 0.45, 0.78, 1.0],
                      ),
                    ),
                  ),
                ),

                // Language toggle — floats top-right
                Positioned(
                  top: MediaQuery.of(context).padding.top + 12.h,
                  right: 16.w,
                  child: _LanguageToggle(
                    lang: _lang,
                    onToggle: _toggleLanguage,
                  ),
                ),
              ],
            ),
          ),

          // ── BOTTOM 40%: Logo + taglines + buttons
          Expanded(
            child: FadeTransition(
              opacity: _fadeIn,
              child: SlideTransition(
                position: _slideUp,
                child: _BottomContent(lang: _lang),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

// ============================================================
// Language Toggle — top-right pill
// ============================================================

class _LanguageToggle extends StatelessWidget {
  final String lang;
  final VoidCallback onToggle;
  const _LanguageToggle({required this.lang, required this.onToggle});

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onToggle,
      child: Container(
        padding: EdgeInsets.symmetric(horizontal: 14.w, vertical: 9.h),
        decoration: BoxDecoration(
          color: Colors.white.withValues(alpha: 0.90),
          borderRadius: BorderRadius.circular(30.r),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.10),
              blurRadius: 10,
              offset: const Offset(0, 2),
            ),
          ],
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              Icons.language_rounded,
              size: 16.sp,
              color: AppColors.textSecondary,
            ),
            SizedBox(width: 6.w),
            Text(
              'اردو / English',
              style: GoogleFonts.inter(
                fontSize: 13.sp,
                fontWeight: FontWeight.w500,
                color: AppColors.textPrimary,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// ============================================================
// Bottom Content — logo, taglines, buttons (fills 40%)
// ============================================================

class _BottomContent extends StatelessWidget {
  final String lang;
  const _BottomContent({required this.lang});

  @override
  Widget build(BuildContext context) {
    final bottomPadding = MediaQuery.of(context).padding.bottom;

    return Container(
      color: AppColors.backgroundColor,
      padding: EdgeInsets.fromLTRB(24.w, 4.h, 24.w, 0),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          // ── Logo
          _LogoRow(),

          SizedBox(height: 12.h),

          // ── English tagline
          Text(
            'Empowering Farmers, Bridging Markets',
            style: GoogleFonts.inter(
              fontSize: 15.sp,
              fontWeight: FontWeight.w400,
              color: AppColors.textSecondary,
              height: 1.5,
            ),
            textAlign: TextAlign.center,
          ),

          SizedBox(height: 2.h),

          // ── Urdu tagline
          Text(
            'کسانوں کی طاقت، منڈیوں کا ساتھ',
            style: GoogleFonts.notoNastaliqUrdu(
              fontSize: 14.sp,
              color: AppColors.textSecondary,
              height: 2.0,
            ),
            textAlign: TextAlign.center,
            textDirection: TextDirection.rtl,
          ),

          SizedBox(height: 24.h),

          // ── Get Started
          _GetStartedButton(),

          SizedBox(height: 12.h),

          // ── Already Have Account
          _AlreadyHaveAccountButton(),

          SizedBox(height: bottomPadding + 20.h),
        ],
      ),
    );
  }
}

// ============================================================
// Logo Row
// ============================================================

class _LogoRow extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        Icon(
          Icons.eco_rounded,
          color: AppColors.deepGreen,
          size: 30.sp,
        ),
        SizedBox(width: 8.w),
        Text(
          'ZaraiLink',
          style: GoogleFonts.inter(
            fontSize: 26.sp,
            fontWeight: FontWeight.w700,
            color: AppColors.deepGreen,
            letterSpacing: -0.5,
            height: 1.0,
          ),
        ),
      ],
    );
  }
}

// ============================================================
// Get Started Button
// ============================================================

class _GetStartedButton extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: double.infinity,
      height: 54.h,
      child: ElevatedButton(
        onPressed: () => Navigator.push(
          context,
          MaterialPageRoute(builder: (_) => const RoleSelectionScreen()),
        ),
        style: ElevatedButton.styleFrom(
          backgroundColor: AppColors.deepGreen,
          foregroundColor: Colors.white,
          elevation: 0,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(10.r),
          ),
          padding: EdgeInsets.zero,
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Text(
              context.tr('get_started'),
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
    );
  }
}

// ============================================================
// I Already Have an Account Button
// ============================================================

class _AlreadyHaveAccountButton extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: double.infinity,
      height: 54.h,
      child: OutlinedButton(
        onPressed: () => Navigator.push(
          context,
          MaterialPageRoute(builder: (_) => const PhoneEntryScreen()),
        ),
        style: OutlinedButton.styleFrom(
          foregroundColor: AppColors.primaryDark,
          backgroundColor: Colors.transparent,
          side: BorderSide(color: AppColors.primaryDark, width: 1.5.w),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(10.r),
          ),
          padding: EdgeInsets.zero,
          elevation: 0,
        ),
        child: Text(
          context.tr('have_account_btn'),
          style: GoogleFonts.inter(
            fontSize: 15.sp,
            fontWeight: FontWeight.w600,
            color: AppColors.primaryDark,
            letterSpacing: 0.1,
          ),
        ),
      ),
    );
  }
}
