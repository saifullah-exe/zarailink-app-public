import 'package:zarailink_app/core/l10n/app_strings.dart';
import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:zarailink_app/core/services/storage_service.dart';
import 'package:zarailink_app/core/theme/app_theme.dart';
import 'package:zarailink_app/features/auth/screens/welcome_screen.dart';
import 'package:zarailink_app/features/auth/repositories/auth_repository.dart';
import 'package:zarailink_app/features/marketplace/buyerside/MainPage.dart';

class FarmerProfileScreen extends StatefulWidget {
  const FarmerProfileScreen({Key? key}) : super(key: key);

  @override
  State<FarmerProfileScreen> createState() => _FarmerProfileScreenState();
}

class _FarmerProfileScreenState extends State<FarmerProfileScreen> {
  String _name     = '';
  String _phone    = '';
  String _role     = '';
  List<String> _roles = [];
  bool   _loading  = true;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final storage = StorageService.instance;
    final name  = await storage.getUserName()     ?? 'Farmer';
    final phone = await storage.getPhoneNumber()  ?? '—';
    final roles = await storage.getUserRoles();
    final role  = roles.isNotEmpty
        ? roles.map((r) => r[0].toUpperCase() + r.substring(1)).join(' / ')
        : 'Farmer';

    if (mounted) {
      setState(() {
        _name    = name;
        _phone   = phone;
        _role    = role;
        _roles   = roles;
        _loading = false;
      });
    }
  }

  Future<void> _logout() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (_) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16.r)),
        title: Row(children: [
          Icon(Icons.logout_rounded, color: AppColors.errorColor, size: 22.sp),
          SizedBox(width: 8.w),
          Text(context.tr('logout')),
        ]),
        content: Text(context.tr('logout_q')),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: Text(context.tr('cancel'),
                style: TextStyle(color: AppColors.matGrey600, fontSize: 14.sp)),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: AppColors.errorColor,
              foregroundColor: Colors.white,
              minimumSize: Size.zero,
              padding: EdgeInsets.symmetric(horizontal: 20.w, vertical: 10.h),
              shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(10.r)),
              elevation: 0,
            ),
            onPressed: () => Navigator.pop(context, true),
            child: Text(context.tr('logout'), style: TextStyle(fontSize: 14.sp)),
          ),
        ],
      ),
    );

    if (confirmed != true) return;

    await StorageService.instance.clearAll();

    if (!mounted) return;
    Navigator.pushAndRemoveUntil(
      context,
      MaterialPageRoute(builder: (_) => const WelcomeScreen()),
      (_) => false,
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.backgroundColor,
      body: _loading
          ? const Center(child: CircularProgressIndicator(color: AppColors.forestGreen))
          : CustomScrollView(
              slivers: [
                // ── Gradient header ─────────────────────────────────────────
                SliverToBoxAdapter(
                  child: Container(
                    decoration: const BoxDecoration(
                      gradient: LinearGradient(
                        colors: [AppColors.forestGreen, AppColors.veryDarkGreen],
                        begin: Alignment.topLeft,
                        end: Alignment.bottomRight,
                      ),
                    ),
                    child: SafeArea(
                      bottom: false,
                      child: Padding(
                        padding: EdgeInsets.fromLTRB(24.w, 24.h, 24.w, 36.h),
                        child: Column(
                          children: [
                            // Avatar
                            Container(
                              width: 88.w,
                              height: 88.w,
                              decoration: BoxDecoration(
                                shape: BoxShape.circle,
                                color: Colors.white.withOpacity(0.15),
                                border: Border.all(
                                    color: Colors.white.withOpacity(0.3),
                                    width: 2.5),
                              ),
                              child: Center(
                                child: Text(
                                  _name.isNotEmpty ? _name[0].toUpperCase() : 'F',
                                  style: TextStyle(
                                    fontSize: 36.sp,
                                    fontWeight: FontWeight.w700,
                                    color: Colors.white,
                                  ),
                                ),
                              ),
                            ),
                            SizedBox(height: 14.h),
                            Text(
                              _name,
                              style: TextStyle(
                                fontSize: 22.sp,
                                fontWeight: FontWeight.w700,
                                color: Colors.white,
                              ),
                            ),
                            SizedBox(height: 6.h),
                            Container(
                              padding: EdgeInsets.symmetric(
                                  horizontal: 14.w, vertical: 4.h),
                              decoration: BoxDecoration(
                                color: Colors.white.withOpacity(0.15),
                                borderRadius: BorderRadius.circular(20.r),
                                border: Border.all(
                                    color: Colors.white.withOpacity(0.25)),
                              ),
                              child: Text(
                                _role,
                                style: TextStyle(
                                  fontSize: 12.sp,
                                  color: Colors.white.withOpacity(0.9),
                                  fontWeight: FontWeight.w600,
                                  letterSpacing: 0.5,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),

                // ── Info cards ──────────────────────────────────────────────
                SliverToBoxAdapter(
                  child: Padding(
                    padding: EdgeInsets.all(20.w),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          context.tr('account_info'),
                          style: TextStyle(
                            fontSize: 13.sp,
                            fontWeight: FontWeight.w700,
                            color: AppColors.matGrey600,
                            letterSpacing: 0.8,
                          ),
                        ),
                        SizedBox(height: 12.h),

                        // Info card
                        Container(
                          decoration: BoxDecoration(
                            color: AppColors.matWhite,
                            borderRadius: BorderRadius.circular(14.r),
                            border: Border.all(color: AppColors.slate200),
                            boxShadow: [
                              BoxShadow(
                                color: AppColors.matBlack.withOpacity(0.04),
                                blurRadius: 10,
                                offset: const Offset(0, 2),
                              ),
                            ],
                          ),
                          child: Column(
                            children: [
                              _InfoRow(
                                icon: Icons.person_outline_rounded,
                                label: context.tr('full_name'),
                                value: _name,
                              ),
                              _Divider(),
                              _InfoRow(
                                icon: Icons.phone_outlined,
                                label: context.tr('phone_number'),
                                value: _phone,
                              ),
                              _Divider(),
                              _InfoRow(
                                icon: Icons.badge_outlined,
                                label: context.tr('role'),
                                value: _role,
                              ),
                            ],
                          ),
                        ),

                        SizedBox(height: 24.h),

                        // ── Role actions ──────────────────────────────────
                        if (_roles.contains('buyer'))
                          _buildActionButton(
                            icon: Icons.swap_horiz_rounded,
                            label: context.tr('switch_buyer'),
                            color: AppColors.deepGreen,
                            onTap: () {
                              Navigator.pushAndRemoveUntil(
                                context,
                                MaterialPageRoute(builder: (_) => MainPageBuyer()),
                                (route) => false,
                              );
                            },
                          )
                        else
                          _buildActionButton(
                            icon: Icons.shopping_cart_outlined,
                            label: context.tr('upgrade_buyer_account'),
                            color: AppColors.deepGreen,
                            onTap: _upgradeToBuyer,
                          ),

                        SizedBox(height: 12.h),

                        // ── Language: Urdu <-> English ─────────────────────
                        _buildActionButton(
                          icon: Icons.language_rounded,
                          label: context.tr('switch_language'),
                          color: AppColors.deepGreen,
                          onTap: () => toggleAppLanguage(context),
                        ),

                        SizedBox(height: 12.h),

                        // ── Logout button ──────────────────────────────────
                        _buildActionButton(
                          icon: Icons.logout_rounded,
                          label: context.tr('logout'),
                          color: AppColors.errorColor,
                          onTap: _logout,
                        ),

                        SizedBox(height: 8.h),
                        Center(
                          child: Text(
                            'ZaraiLink v1.0.0',
                            style: TextStyle(
                                fontSize: 11.sp, color: AppColors.matGrey400),
                          ),
                        ),
                        SizedBox(height: 20.h),
                      ],
                    ),
                  ),
                ),
              ],
            ),
    );
  }

  Widget _buildActionButton({
    required IconData icon,
    required String label,
    required Color color,
    required VoidCallback onTap,
  }) {
    return SizedBox(
      width: double.infinity,
      height: 54.h,
      child: ElevatedButton.icon(
        onPressed: onTap,
        icon: Icon(icon, size: 20.sp, color: Colors.white),
        label: Text(
          label,
          style: TextStyle(
            fontSize: 15.sp,
            fontWeight: FontWeight.w600,
            color: Colors.white,
          ),
        ),
        style: ElevatedButton.styleFrom(
          backgroundColor: color,
          foregroundColor: Colors.white,
          minimumSize: Size.zero,
          shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(14.r)),
          elevation: 0,
        ),
      ),
    );
  }

  Future<void> _upgradeToBuyer() async {
    final passCtrl = TextEditingController();
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (_) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16.r)),
        title: Text(context.tr('upgrade_buyer'), style: TextStyle(fontSize: 18.sp)),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              context.tr('upgrade_buyer_body'),
              style: TextStyle(fontSize: 13.sp, color: AppColors.matGrey600),
            ),
            SizedBox(height: 16.h),
            TextField(
              controller: passCtrl,
              obscureText: true,
              decoration: InputDecoration(
                hintText: context.tr('password'),
                filled: true,
                fillColor: AppColors.matGrey100,
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(10.r),
                  borderSide: BorderSide.none,
                ),
              ),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: Text(context.tr('cancel'), style: TextStyle(color: AppColors.matGrey600)),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: AppColors.deepGreen,
              shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(10.r)),
            ),
            onPressed: () => Navigator.pop(context, true),
            child: Text(context.tr('upgrade'), style: TextStyle(color: Colors.white)),
          ),
        ],
      ),
    );

    if (confirmed != true) return;
    
    final password = passCtrl.text.trim();
    if (password.length < 6) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(context.tr('password_short'))),
      );
      return;
    }

    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (_) => const Center(child: CircularProgressIndicator()),
    );

    try {
      await AuthRepository.instance.upgradeToBuyer(password: password);
      await AuthRepository.instance.refreshToken();
      
      if (mounted) {
        Navigator.pop(context); // close loader
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(context.tr('upgrade_ok'))),
        );
        _load(); // reload profile
      }
    } catch (e) {
      if (mounted) {
        Navigator.pop(context); // close loader
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('${context.tr('upgrade_failed')}: $e')),
        );
      }
    }
  }
}

// ── Info Row ──────────────────────────────────────────────────────────────────
class _InfoRow extends StatelessWidget {
  final IconData icon;
  final String label;
  final String value;
  const _InfoRow(
      {required this.icon, required this.label, required this.value});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.symmetric(horizontal: 16.w, vertical: 14.h),
      child: Row(
        children: [
          Icon(icon, size: 20.sp, color: AppColors.forestGreen),
          SizedBox(width: 14.w),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(label,
                    style: TextStyle(
                        fontSize: 11.sp, color: AppColors.matGrey500)),
                SizedBox(height: 2.h),
                Text(value,
                    style: TextStyle(
                        fontSize: 14.sp,
                        fontWeight: FontWeight.w600,
                        color: AppColors.almostBlack)),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _Divider extends StatelessWidget {
  @override
  Widget build(BuildContext context) =>
      Divider(height: 1, color: AppColors.slate200, indent: 50.w);
}
