import 'package:zarailink_app/core/l10n/app_strings.dart';
import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import '../../../core/services/storage_service.dart';
import '../../../core/theme/app_theme.dart';
import '../../auth/screens/welcome_screen.dart';
import '../../auth/repositories/auth_repository.dart';

class ProfilePage extends StatefulWidget {
  State<StatefulWidget> createState() => ProfileState();
}

class ProfileState extends State<ProfilePage> {
  // ── Color aliases ──
  static const Color _bg = AppColors.floralWhite;
  static const Color _green = AppColors.pineGreen;
  static const Color _textDark = AppColors.almostBlack;
  static const Color _textGrey = AppColors.slate500;
  static const Color _border = AppColors.slate200;

  // ── Live data from SharedPreferences ──
  String _name = '...';
  String _phone = '...';
  List<String> _roles = ['buyer'];

  @override
  void initState() {
    super.initState();
    _loadProfile();
  }

  Future<void> _loadProfile() async {
    final name  = await StorageService.instance.getUserName();
    final phone = await StorageService.instance.getPhoneNumber();
    final roles = await StorageService.instance.getUserRoles();
    if (mounted) {
      setState(() {
        _name  = (name?.isNotEmpty == true)  ? name!  : 'User';
        _phone = (phone?.isNotEmpty == true) ? phone! : '—';
        _roles = roles.isNotEmpty ? roles : ['buyer'];
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: _bg,
      body: SafeArea(
        child: SingleChildScrollView(
          padding: EdgeInsets.symmetric(horizontal: 16.w, vertical: 16.h),
          child: Column(
            children: [
              _buildProfileHeader(),
              SizedBox(height: 20.h),
              _buildPersonalInfoCard(),
              SizedBox(height: 12.h),
              _buildAccountSettingsCard(),
              SizedBox(height: 20.h),
              _buildLogoutButton(),
              SizedBox(height: 80.h),
            ],
          ),
        ),
      ),
    );
  }

  // ─────────────────────────────────────────────
  // Profile Header
  // ─────────────────────────────────────────────
  Widget _buildProfileHeader() {
    return Column(
      children: [
        // Avatar
        Container(
          width: 88.w,
          height: 88.w,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            border: Border.all(color: _border, width: 2),
            boxShadow: [
              BoxShadow(
                color: AppColors.matBlack.withOpacity(0.08),
                blurRadius: 12,
                offset: const Offset(0, 4),
              ),
            ],
          ),
          child: CircleAvatar(
            radius: 44.r,
            backgroundColor: AppColors.mintCream,
            child: Text(
              _name.isNotEmpty ? _name[0].toUpperCase() : 'U',
              style: TextStyle(fontSize: 32.sp, fontWeight: FontWeight.w700,
                  color: _green),
            ),
          ),
        ),
        SizedBox(height: 12.h),
        // Name
        Text(
          _name,
          style: TextStyle(
            fontSize: 22.sp,
            fontWeight: FontWeight.w700,
            color: _textDark,
          ),
        ),
        SizedBox(height: 6.h),
        // Buyer badge
        Container(
          padding: EdgeInsets.symmetric(horizontal: 12.w, vertical: 5.h),
          decoration: BoxDecoration(
            color: AppColors.mintCream,
            borderRadius: BorderRadius.circular(20.r),
            border: Border.all(color: AppColors.lightMint),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(Icons.shopping_cart_outlined, color: _green, size: 14.sp),
              SizedBox(width: 4.w),
              Text(
                context.tr('buyer'),
                style: TextStyle(
                  fontSize: 12.sp,
                  fontWeight: FontWeight.w600,
                  color: _green,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  // ─────────────────────────────────────────────
  // Personal Information Card
  // ─────────────────────────────────────────────
  Widget _buildPersonalInfoCard() {
    return _buildCard(
      title: context.tr('personal_info'),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.start,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _buildInfoRow(label: 'FULL NAME', value: _name),
          SizedBox(height: 14.h),
          _buildInfoRow(label: 'PHONE NUMBER', value: _phone),
        ],
      ),
    );
  }

  // ─────────────────────────────────────────────
  // Account Settings Card
  // ─────────────────────────────────────────────
  Widget _buildAccountSettingsCard() {
    return _buildCard(
      title: context.tr('account_settings'),
      child: Column(
        children: [
          _buildSettingsTile(
            icon: Icons.notifications_none_rounded,
            label: context.tr('notification_settings'),
            subtitle: null,
            onTap: () {},
          ),
          Divider(height: 1, color: _border),
          _buildSettingsTile(
            icon: Icons.language_rounded,
            label: context.tr('language'),
            subtitle: context.tr('lang_name'),
            // switch the app between Urdu and English
            onTap: () => toggleAppLanguage(context),
          ),
          Divider(height: 1, color: _border),
          _buildSettingsTile(
            icon: Icons.lock_outline_rounded,
            label: context.tr('security_privacy'),
            subtitle: null,
            onTap: () {},
          ),
          Divider(height: 1, color: _border),
          if (_roles.contains('farmer'))
            _buildSettingsTile(
              icon: Icons.swap_horiz_rounded,
              label: context.tr('switch_farmer'),
              subtitle: context.tr('switch_farmer_sub'),
              onTap: () {
                Navigator.pushReplacementNamed(context, '/farmer_dashboard');
              },
            )
          else
            _buildSettingsTile(
              icon: Icons.agriculture_rounded,
              label: context.tr('upgrade_farmer_account'),
              subtitle: context.tr('upgrade_farmer_sub'),
              onTap: _upgradeToFarmer,
            ),
        ],
      ),
    );
  }

  Future<void> _upgradeToFarmer() async {
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (_) => AlertDialog(
        backgroundColor: AppColors.matWhite,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14.r)),
        title: Text(context.tr('upgrading'), style: TextStyle(fontSize: 16.sp, color: _textDark)),
        content: Row(
          children: [
            CircularProgressIndicator(color: AppColors.forestGreen),
            SizedBox(width: 16),
            Text(context.tr('please_wait'))
          ],
        ),
      ),
    );

    try {
      await AuthRepository.instance.upgradeToFarmer();
      await AuthRepository.instance.refreshToken();
      
      if (mounted) {
        Navigator.pop(context); // close dialog
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(context.tr('upgrade_farmer_ok'))),
        );
        _loadProfile(); // reload roles
      }
    } catch (e) {
      if (mounted) {
        Navigator.pop(context); // close dialog
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('${context.tr('upgrade_failed')}: $e')),
        );
      }
    }
  }

  Widget _buildSettingsTile({
    required IconData icon,
    required String label,
    String? subtitle,
    required VoidCallback onTap,
  }) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(8.r),
      child: Padding(
        padding: EdgeInsets.symmetric(vertical: 13.h),
        child: Row(
          children: [
            Icon(icon, size: 20.sp, color: _textDark),
            SizedBox(width: 14.w),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    label,
                    style: TextStyle(
                      fontSize: 14.sp,
                      fontWeight: FontWeight.w500,
                      color: _textDark,
                    ),
                  ),
                  if (subtitle != null) ...[
                    SizedBox(height: 1.h),
                    Text(
                      subtitle,
                      style: TextStyle(fontSize: 12.sp, color: _textGrey),
                    ),
                  ],
                ],
              ),
            ),
            Icon(Icons.chevron_right, size: 20.sp, color: _textGrey),
          ],
        ),
      ),
    );
  }

  // ─────────────────────────────────────────────
  // Logout Button
  // ─────────────────────────────────────────────
  Widget _buildLogoutButton() {
    return SizedBox(
      width: double.infinity,
      height: 52.h,
      child: OutlinedButton.icon(
        onPressed: () {
          showDialog(
            context: context,
            builder: (_) => AlertDialog(
              backgroundColor: AppColors.matWhite,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14.r)),
              title: Text(
                context.tr('logout'),
                style: TextStyle(fontSize: 17.sp, fontWeight: FontWeight.w700, color: _textDark),
              ),
              content: Text(
                context.tr('logout_q_short'),
                style: TextStyle(fontSize: 13.sp, color: _textGrey),
              ),
              actions: [
                TextButton(
                  onPressed: () => Navigator.pop(context),
                  child: Text(context.tr('cancel'), style: TextStyle(color: _textGrey)),
                ),
                TextButton(
                  onPressed: () async {
                    Navigator.pop(context); // close dialog
                    await StorageService.instance.clearAll();
                    if (mounted) {
                      Navigator.pushAndRemoveUntil(
                        context,
                        MaterialPageRoute(builder: (_) => const WelcomeScreen()),
                        (route) => false,
                      );
                    }
                  },
                  child: Text(
                    context.tr('logout'),
                    style: TextStyle(color: AppColors.errorColor, fontWeight: FontWeight.w700),
                  ),
                ),
              ],
            ),
          );
        },
        style: OutlinedButton.styleFrom(
          foregroundColor: AppColors.errorColor,
          side: BorderSide(color: AppColors.errorColor, width: 1.2),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12.r)),
        ),
        icon: Icon(Icons.logout_rounded, size: 18.sp, color: AppColors.errorColor),
        label: Text(
          context.tr('logout'),
          style: TextStyle(
            fontSize: 15.sp,
            fontWeight: FontWeight.w700,
            color: AppColors.errorColor,
          ),
        ),
      ),
    );
  }

  // ─────────────────────────────────────────────
  // Shared Helpers
  // ─────────────────────────────────────────────
  Widget _buildCard({required String title, required Widget child}) {
    return Container(
      width: double.infinity,
      padding: EdgeInsets.all(16.w),
      decoration: BoxDecoration(
        color: AppColors.matWhite,
        borderRadius: BorderRadius.circular(14.r),
        border: Border.all(color: _border),
        boxShadow: [
          BoxShadow(
            color: AppColors.matBlack.withOpacity(0.04),
            blurRadius: 8,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            title,
            style: TextStyle(
              fontSize: 16.sp,
              fontWeight: FontWeight.w700,
              color: _textDark,
            ),
          ),
          SizedBox(height: 14.h),
          child,
        ],
      ),
    );
  }

  Widget _buildInfoRow({required String label, required String value}) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: TextStyle(
            fontSize: 10.sp,
            fontWeight: FontWeight.w600,
            color: _textGrey,
            letterSpacing: 0.6,
          ),
        ),
        SizedBox(height: 3.h),
        Text(
          value,
          style: TextStyle(
            fontSize: 14.sp,
            fontWeight: FontWeight.w500,
            color: _textDark,
          ),
        ),
      ],
    );
  }
}