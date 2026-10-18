import 'package:zarailink_app/core/l10n/app_strings.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:zarailink_app/shared/widgets/widgets.dart';
import 'package:zarailink_app/features/auth/screens/phone_entry_screen.dart';
import 'package:zarailink_app/features/auth/screens/role_selection_screen.dart';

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

  @override
  void initState() {
    super.initState();

    SystemChrome.setSystemUIOverlayStyle(
      const SystemUiOverlayStyle(
        statusBarColor: Colors.transparent,
        statusBarIconBrightness: Brightness.light,
      ),
    );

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

  // The locale provider rebuilds the app in the new language.
  void _toggleLanguage() => toggleAppLanguage(context);

  @override
  Widget build(BuildContext context) {
    final screenHeight = 1.sh;

    return Scaffold(
      backgroundColor: ZaraiColors.chuna,
      body: Column(
        children: [
          // ── TOP 60%: Hero image with gradient fade at bottom
          SizedBox(
            height: screenHeight * 0.56,
            width: double.infinity,
            child: Stack(
              fit: StackFit.expand,
              children: [
                // Farmer photo
                Image.asset(
                  'assets/images/welcome_hero.jpg',
                  fit: BoxFit.cover,
                  alignment: Alignment.topCenter,
                  // decode at screen size, not full resolution
                  cacheWidth: (1.sw * MediaQuery.devicePixelRatioOf(context)).round(),
                  errorBuilder: (_, __, ___) => Container(
                    decoration: const BoxDecoration(
                      gradient: LinearGradient(
                        begin: Alignment.topCenter,
                        end: Alignment.bottomCenter,
                        colors: [ZaraiColors.nehar, ZaraiColors.neharDeep],
                      ),
                    ),
                    child: Center(
                      child: Icon(
                        ZIcons.tractor,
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
                          ZaraiColors.chuna.withValues(alpha: 0.55),
                          ZaraiColors.chuna.withValues(alpha: 0.90),
                          ZaraiColors.chuna,
                        ],
                        stops: const [0.0, 0.45, 0.78, 1.0],
                      ),
                    ),
                  ),
                ),

                // Language toggle — floats top-right
                PositionedDirectional(
                  top: MediaQuery.of(context).padding.top + 12.h,
                  end: 16.w,
                  child: _LanguageToggle(
                    lang: Localizations.localeOf(context).languageCode,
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
                child: _BottomContent(lang: Localizations.localeOf(context).languageCode),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _LanguageToggle extends StatelessWidget {
  final String lang;
  final VoidCallback onToggle;
  const _LanguageToggle({required this.lang, required this.onToggle});

  @override
  Widget build(BuildContext context) {
    final urdu = Localizations.localeOf(context).languageCode == 'ur';
    return Material(
      color: ZaraiColors.surface,
      shape: const StadiumBorder(),
      child: InkWell(
        customBorder: const StadiumBorder(),
        onTap: onToggle,
        child: Container(
          height: 44.h,
          padding: EdgeInsets.symmetric(horizontal: 16.w),
          alignment: Alignment.center,
          child: Text(
            urdu ? 'English' : 'اردو',
            style: TextStyle(
              fontSize: urdu ? 14.sp : 16.sp,
              height: 1.4,
              fontWeight: FontWeight.w600,
              color: ZaraiColors.nehar,
            ),
          ),
        ),
      ),
    );
  }
}

class _BottomContent extends StatelessWidget {
  final String lang;
  const _BottomContent({required this.lang});

  @override
  Widget build(BuildContext context) {
    final bottomPadding = MediaQuery.of(context).padding.bottom;

    // Buttons sit at the bottom; with large text the section scrolls instead.
    return LayoutBuilder(
      builder: (context, box) => SingleChildScrollView(
        padding: EdgeInsets.symmetric(horizontal: 24.w),
        child: ConstrainedBox(
          constraints: BoxConstraints(minHeight: box.maxHeight),
          child: IntrinsicHeight(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const _Wordmark(),
                SizedBox(height: 14.h),
                Text(
                  context.tr('welcome_line'),
                  style: TextStyle(
                    fontSize: 16.sp,
                    height: 1.75,
                    color: ZaraiColors.ink,
                  ),
                ),
                const Spacer(),
                const _GetStartedButton(),
                SizedBox(height: 12.h),
                const _AlreadyHaveAccountButton(),
                SizedBox(height: bottomPadding + 20.h),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _Wordmark extends StatelessWidget {
  const _Wordmark();

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Wrap(
          crossAxisAlignment: WrapCrossAlignment.end,
          spacing: 12.w,
          children: [
            Text(
              'زرعی لنک',
              textDirection: TextDirection.rtl,
              style: TextStyle(
                fontFamily: ZaraiFonts.urdu,
                fontSize: 40.sp,
                height: 1.55,
                color: ZaraiColors.nehar,
              ),
            ),
            Padding(
              padding: EdgeInsets.only(bottom: 14.h),
              child: Text(
                'ZaraiLink',
                style: TextStyle(
                  fontFamily: ZaraiFonts.text,
                  fontSize: 15.sp,
                  fontWeight: FontWeight.w600,
                  letterSpacing: 0.3,
                  color: ZaraiColors.matti,
                ),
              ),
            ),
          ],
        ),
        Container(
          width: 120.w,
          height: 3,
          decoration: const BoxDecoration(
            color: ZaraiColors.sarson,
            borderRadius: BorderRadius.all(Radius.circular(2)),
          ),
        ),
      ],
    );
  }
}

class _GetStartedButton extends StatelessWidget {
  const _GetStartedButton();

  @override
  Widget build(BuildContext context) {
    return ZButton(
      label: context.tr('get_started'),
      onPressed: () => Navigator.push(
        context,
        MaterialPageRoute(builder: (_) => const RoleSelectionScreen()),
      ),
    );
  }
}

class _AlreadyHaveAccountButton extends StatelessWidget {
  const _AlreadyHaveAccountButton();

  @override
  Widget build(BuildContext context) {
    return ZButton.secondary(
      label: context.tr('have_account_btn'),
      onPressed: () => Navigator.push(
        context,
        MaterialPageRoute(builder: (_) => const PhoneEntryScreen()),
      ),
    );
  }
}
