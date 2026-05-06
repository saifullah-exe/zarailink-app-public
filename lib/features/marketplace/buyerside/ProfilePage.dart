import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import '../../../core/theme/app_theme.dart';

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

  // ── Dummy Data ──
  final String _name = 'Alex Rehman';
  final String _phone = '+92 300 1234567';
  final String _email = 'alex.rehman@zarailink.pk';
  final String _region = 'Punjab, Sargodha, Tehsil Bhalwal';
  final String _location = 'Sargodha, Punjab';
  final List<Map<String, dynamic>> _cropInterests = [
    {'label': 'Wheat', 'icon': Icons.grass},
    {'label': 'Cotton', 'icon': Icons.filter_vintage},
  ];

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
              _buildLocationCard(),
              SizedBox(height: 12.h),
              _buildCropInterestsCard(),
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
          child: ClipOval(
            child: Image.asset(
              'assets/images/wheatcrop.jpg',
              fit: BoxFit.cover,
              errorBuilder: (_, __, ___) => CircleAvatar(
                radius: 44.r,
                backgroundColor: AppColors.mintCream,
                child: Icon(Icons.person, size: 40.sp, color: _green),
              ),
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
        // Premium badge
        Container(
          padding: EdgeInsets.symmetric(horizontal: 12.w, vertical: 5.h),
          decoration: BoxDecoration(
            color: AppColors.orange50,
            borderRadius: BorderRadius.circular(20.r),
            border: Border.all(color: AppColors.accentLight.withOpacity(0.4)),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(Icons.star_rounded, color: AppColors.amber500, size: 14.sp),
              SizedBox(width: 4.w),
              Text(
                'Premium Member',
                style: TextStyle(
                  fontSize: 12.sp,
                  fontWeight: FontWeight.w600,
                  color: AppColors.orange800,
                ),
              ),
            ],
          ),
        ),
        SizedBox(height: 8.h),
        // Location
        Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.location_on_outlined, size: 14.sp, color: _textGrey),
            SizedBox(width: 3.w),
            Text(
              _location,
              style: TextStyle(fontSize: 13.sp, color: _textGrey),
            ),
          ],
        ),
      ],
    );
  }

  // ─────────────────────────────────────────────
  // Personal Information Card
  // ─────────────────────────────────────────────
  Widget _buildPersonalInfoCard() {
    return _buildCard(
      title: 'Personal Information',
      child: Column(
        mainAxisAlignment: .start,
        crossAxisAlignment: .start,
        children: [
          _buildInfoRow(label: 'FULL NAME', value: _name),
          SizedBox(height: 14.h),
          _buildInfoRow(label: 'PHONE NUMBER', value: _phone),
        ],
      ),
    );
  }

  // ─────────────────────────────────────────────
  // Location Details Card
  // ─────────────────────────────────────────────
  Widget _buildLocationCard() {
    return _buildCard(
      title: 'Location Details',
      child: _buildInfoRow(label: 'REGION', value: _region),
    );
  }

  // ─────────────────────────────────────────────
  // Crop Interests Card
  // ─────────────────────────────────────────────
  Widget _buildCropInterestsCard() {
    return _buildCard(
      title: 'Primary Crop Interests',
      child: Wrap(
        spacing: 10.w,
        runSpacing: 8.h,
        children: _cropInterests.map((crop) {
          return Container(
            padding: EdgeInsets.symmetric(horizontal: 14.w, vertical: 8.h),
            decoration: BoxDecoration(
              color: AppColors.orange50,
              borderRadius: BorderRadius.circular(20.r),
              border: Border.all(color: AppColors.accentLight.withOpacity(0.35)),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(crop['icon'] as IconData, size: 15.sp, color: AppColors.orange800),
                SizedBox(width: 6.w),
                Text(
                  crop['label'] as String,
                  style: TextStyle(
                    fontSize: 13.sp,
                    fontWeight: FontWeight.w600,
                    color: AppColors.orange800,
                  ),
                ),
              ],
            ),
          );
        }).toList(),
      ),
    );
  }

  // ─────────────────────────────────────────────
  // Account Settings Card
  // ─────────────────────────────────────────────
  Widget _buildAccountSettingsCard() {
    return _buildCard(
      title: 'Account Settings',
      child: Column(
        children: [
          _buildSettingsTile(
            icon: Icons.notifications_none_rounded,
            label: 'Notification Settings',
            subtitle: null,
            onTap: () {},
          ),
          Divider(height: 1, color: _border),
          _buildSettingsTile(
            icon: Icons.language_rounded,
            label: 'Language',
            subtitle: 'English',
            onTap: () {},
          ),
          Divider(height: 1, color: _border),
          _buildSettingsTile(
            icon: Icons.lock_outline_rounded,
            label: 'Security & Privacy',
            subtitle: null,
            onTap: () {},
          ),
        ],
      ),
    );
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
                'Logout',
                style: TextStyle(fontSize: 17.sp, fontWeight: FontWeight.w700, color: _textDark),
              ),
              content: Text(
                'Are you sure you want to logout?',
                style: TextStyle(fontSize: 13.sp, color: _textGrey),
              ),
              actions: [
                TextButton(
                  onPressed: () => Navigator.pop(context),
                  child: Text('Cancel', style: TextStyle(color: _textGrey)),
                ),
                TextButton(
                  onPressed: () => Navigator.pop(context),
                  child: Text(
                    'Logout',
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
          'Logout',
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