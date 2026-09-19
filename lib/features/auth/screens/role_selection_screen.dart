import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:zarailink_app/core/theme/app_theme.dart';
import 'package:zarailink_app/features/auth/providers/auth_provider.dart';
import 'package:zarailink_app/features/auth/screens/buyer_login_screen.dart';
import 'package:zarailink_app/features/auth/screens/farmer_login_screen.dart';

// ============================================================
// Screen 1.1c — Role Selection (Farmer or Buyer)
// Comes after WelcomeScreen, before PhoneEntryScreen
// ============================================================

class RoleSelectionScreen extends ConsumerStatefulWidget {
  const RoleSelectionScreen({super.key});

  @override
  ConsumerState<RoleSelectionScreen> createState() => _RoleSelectionScreenState();
}

class _RoleSelectionScreenState extends ConsumerState<RoleSelectionScreen>
    with SingleTickerProviderStateMixin {
  late AnimationController _anim;
  late Animation<double> _fade;
  late Animation<Offset> _slide;

  @override
  void initState() {
    super.initState();
    SystemChrome.setSystemUIOverlayStyle(const SystemUiOverlayStyle(
      statusBarColor: Colors.transparent,
      statusBarIconBrightness: Brightness.dark,
    ));
    _anim = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 450),
    );
    _fade = CurvedAnimation(parent: _anim, curve: Curves.easeOut);
    _slide = Tween<Offset>(
      begin: const Offset(0, 0.05),
      end: Offset.zero,
    ).animate(CurvedAnimation(parent: _anim, curve: Curves.easeOut));
    _anim.forward();
  }

  @override
  void dispose() {
    _anim.dispose();
    super.dispose();
  }

  void _onContinue() {
    final role = ref.read(authProvider).selectedRole;
    if (role == 'buyer') {
      // Buyers have their own login/signup flow with password
      Navigator.push(
        context,
        MaterialPageRoute(builder: (_) => const BuyerLoginScreen()),
      );
    } else {
      // Farmers use OTP-only flow, start at Login screen
      Navigator.push(
        context,
        MaterialPageRoute(builder: (_) => const FarmerLoginScreen()),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final bottomPadding = MediaQuery.of(context).padding.bottom;

    return Scaffold(
      backgroundColor: AppColors.backgroundColor,
      body: SafeArea(
        child: FadeTransition(
          opacity: _fade,
          child: SlideTransition(
            position: _slide,
            child: Column(
              children: [
                // ── Top bar with back arrow
                _TopBar(onBack: () => Navigator.pop(context)),

                // ── Scrollable content
                Expanded(
                  child: SingleChildScrollView(
                    padding:
                        EdgeInsets.fromLTRB(20.w, 28.h, 20.w, 0),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        // Title
                        Text(
                          'Welcome to ZaraiLink',
                          style: GoogleFonts.inter(
                            fontSize: 26.sp,
                            fontWeight: FontWeight.w800,
                            color: AppColors.textPrimary,
                            height: 1.2,
                          ),
                        ),

                        SizedBox(height: 8.h),

                        Text(
                          'How would you like to use ZaraiLink today?',
                          style: GoogleFonts.inter(
                            fontSize: 15.sp,
                            color: AppColors.textSecondary,
                            height: 1.5,
                          ),
                        ),

                        SizedBox(height: 28.h),

                        // ── Farmer Card
                        _RoleCard(
                          role: 'farmer',
                          selectedRole: ref.watch(authProvider).selectedRole,
                          emoji: '🌾',
                          title: 'I am a Farmer',
                          description:
                              'Sell your produce directly, manage your crops with precision tools, and also browse the marketplace as a buyer.',
                          badge: 'Seller + Buyer Access',
                          onTap: () => ref.read(authProvider.notifier).selectRole('farmer'),
                        ),

                        SizedBox(height: 14.h),

                        // ── Buyer Card
                        _RoleCard(
                          role: 'buyer',
                          selectedRole: ref.watch(authProvider).selectedRole,
                          emoji: '🛒',
                          title: 'I am a Buyer',
                          description:
                              'Browse fresh harvests from local farms and purchase produce at competitive prices.',
                          badge: null,
                          onTap: () => ref.read(authProvider.notifier).selectRole('buyer'),
                        ),

                        SizedBox(height: 20.h),

                        // ── Info banner
                        _InfoBanner(),

                        SizedBox(height: 20.h),
                      ],
                    ),
                  ),
                ),

                // ── Pinned bottom CTA
                _BottomCta(
                  canProceed: true, // role always pre-selected
                  onContinue: _onContinue,
                  bottomPadding: bottomPadding,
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
// Top Bar
// ============================================================

class _TopBar extends StatelessWidget {
  final VoidCallback onBack;
  const _TopBar({required this.onBack});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.fromLTRB(8.w, 8.h, 16.w, 0),
      child: Row(
        children: [
          IconButton(
            onPressed: onBack,
            icon: Icon(
              Icons.arrow_back_rounded,
              size: 22.sp,
              color: AppColors.textPrimary,
            ),
          ),
          const Spacer(),
          // ZaraiLink logo mark
          Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(Icons.eco_rounded,
                  size: 18.sp, color: AppColors.deepGreen),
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
    );
  }
}

// ============================================================
// Role Selection Card
// ============================================================

class _RoleCard extends StatelessWidget {
  final String role;
  final String? selectedRole;
  final String emoji;
  final String title;
  final String description;
  /// Optional pill badge shown below description (e.g. 'Seller + Buyer Access')
  final String? badge;
  final VoidCallback onTap;

  const _RoleCard({
    required this.role,
    required this.selectedRole,
    required this.emoji,
    required this.title,
    required this.description,
    this.badge,
    required this.onTap,
  });

  bool get _isSelected => selectedRole == role;

  Color get _iconBg => role == 'farmer'
      ? const Color(0xFFE8F5E9)
      : const Color(0xFFFFF3E0);

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      behavior: HitTestBehavior.opaque,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        curve: Curves.easeOut,
        decoration: BoxDecoration(
          color: _isSelected
              ? AppColors.green50
              : AppColors.surfaceColor,
          borderRadius: BorderRadius.circular(14.r),
          border: Border.all(
            color: _isSelected
                ? AppColors.primaryDark
                : AppColors.dividerColor,
            width: _isSelected ? 2.0 : 1.0,
          ),
          boxShadow: _isSelected
              ? [
                  BoxShadow(
                    color: AppColors.primaryDark.withValues(alpha: 0.10),
                    blurRadius: 16,
                    offset: const Offset(0, 4),
                  )
                ]
              : [
                  BoxShadow(
                    color: Colors.black.withValues(alpha: 0.04),
                    blurRadius: 8,
                    offset: const Offset(0, 2),
                  )
                ],
        ),
        child: Padding(
          padding: EdgeInsets.all(16.w),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Emoji icon container
              Container(
                width: 64.w,
                height: 64.w,
                decoration: BoxDecoration(
                  color: _iconBg,
                  borderRadius: BorderRadius.circular(12.r),
                ),
                child: Center(
                  child: Text(
                    emoji,
                    style: TextStyle(fontSize: 30.sp),
                  ),
                ),
              ),

              SizedBox(width: 14.w),

              // Text content + optional badge
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      style: GoogleFonts.inter(
                        fontSize: 16.sp,
                        fontWeight: FontWeight.w700,
                        color: AppColors.textPrimary,
                        height: 1.2,
                      ),
                    ),
                    SizedBox(height: 6.h),
                    Text(
                      description,
                      style: GoogleFonts.inter(
                        fontSize: 13.sp,
                        color: AppColors.textSecondary,
                        height: 1.5,
                      ),
                    ),
                    // ── Dual-role badge pill (shown only for farmer)
                    if (badge != null) ...[
                      SizedBox(height: 8.h),
                      Container(
                        padding: EdgeInsets.symmetric(
                          horizontal: 8.w,
                          vertical: 4.h,
                        ),
                        decoration: BoxDecoration(
                          color: AppColors.primaryDark
                              .withValues(alpha: 0.10),
                          borderRadius: BorderRadius.circular(20.r),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(
                              Icons.verified_rounded,
                              size: 11.sp,
                              color: AppColors.primaryDark,
                            ),
                            SizedBox(width: 4.w),
                            Text(
                              badge!,
                              style: GoogleFonts.inter(
                                fontSize: 11.sp,
                                fontWeight: FontWeight.w600,
                                color: AppColors.primaryDark,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ],
                ),
              ),

              SizedBox(width: 10.w),

              // Radio indicator
              AnimatedContainer(
                duration: const Duration(milliseconds: 200),
                width: 22.w,
                height: 22.w,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: _isSelected
                      ? AppColors.primaryDark
                      : Colors.transparent,
                  border: Border.all(
                    color: _isSelected
                        ? AppColors.primaryDark
                        : AppColors.textHint,
                    width: 2.0,
                  ),
                ),
                child: _isSelected
                    ? Icon(Icons.check_rounded,
                        size: 13.sp, color: Colors.white)
                    : null,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

// ============================================================
// Info Banner
// ============================================================

class _InfoBanner extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Container(
      padding: EdgeInsets.symmetric(horizontal: 16.w, vertical: 14.h),
      decoration: BoxDecoration(
        color: const Color(0xFFFFF8E7),
        borderRadius: BorderRadius.circular(10.r),
        border: Border.all(
          color: const Color(0xFFF59E0B).withValues(alpha: 0.35),
          width: 1,
        ),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(
            Icons.info_rounded,
            size: 17.sp,
            color: const Color(0xFFF59E0B),
          ),
          SizedBox(width: 10.w),
          Expanded(
            child: Text(
              'You can change your role or add multiple profiles later in settings.',
              style: GoogleFonts.inter(
                fontSize: 13.sp,
                color: const Color(0xFF92400E),
                height: 1.5,
                fontWeight: FontWeight.w500,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

// ============================================================
// Pinned Bottom CTA
// ============================================================

class _BottomCta extends StatelessWidget {
  final bool canProceed;
  final VoidCallback onContinue;
  final double bottomPadding;

  const _BottomCta({
    required this.canProceed,
    required this.onContinue,
    required this.bottomPadding,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      color: AppColors.backgroundColor,
      padding: EdgeInsets.fromLTRB(20.w, 12.h, 20.w, bottomPadding + 20.h),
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
                onPressed: canProceed ? onContinue : null,
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppColors.deepGreen,
                  disabledBackgroundColor: AppColors.deepGreen,
                  foregroundColor: Colors.white,
                  disabledForegroundColor: Colors.white,
                  elevation: 0,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(10.r),
                  ),
                ),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Text(
                      'Continue',
                      style: GoogleFonts.inter(
                        fontSize: 15.sp,
                        fontWeight: FontWeight.w600,
                        color: Colors.white,
                      ),
                    ),
                    SizedBox(width: 8.w),
                    Icon(Icons.arrow_forward_rounded,
                        size: 18.sp, color: Colors.white),
                  ],
                ),
              ),
            ),
          ),

          SizedBox(height: 12.h),

          // T&C
          RichText(
            textAlign: TextAlign.center,
            text: TextSpan(
              style: GoogleFonts.inter(
                fontSize: 12.sp,
                color: AppColors.textSecondary,
                height: 1.5,
              ),
              children: [
                const TextSpan(text: 'By continuing, you agree to our '),
                TextSpan(
                  text: 'Terms of Service',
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
