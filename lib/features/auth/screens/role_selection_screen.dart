import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';

import 'package:zarailink_app/core/l10n/app_strings.dart';
import 'package:zarailink_app/features/auth/providers/auth_provider.dart';
import 'package:zarailink_app/features/auth/screens/buyer_login_screen.dart';
import 'package:zarailink_app/features/auth/screens/farmer_login_screen.dart';
import 'package:zarailink_app/shared/widgets/widgets.dart';

/// Screen 1.1c — Farmer or buyer. The choice lives in [authProvider]
/// (farmer is pre-selected), so Continue is always available.
class RoleSelectionScreen extends ConsumerWidget {
  const RoleSelectionScreen({super.key});

  void _continue(BuildContext context, WidgetRef ref) {
    final role = ref.read(authProvider).selectedRole;
    Navigator.push(
      context,
      MaterialPageRoute(
        // Buyers sign in with a password; farmers with a one-time code.
        builder: (_) => role == 'buyer' ? const BuyerLoginScreen() : const FarmerLoginScreen(),
      ),
    );
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final role = ref.watch(authProvider.select((s) => s.selectedRole));
    final auth = ref.read(authProvider.notifier);
    return ZScaffold(
      title: '',
      body: ZScrollBody(
        children: [
          Text(context.tr('welcome_zl'), style: ZType.h1),
          Gap(4.h),
          Text(context.tr('role_q'), style: ZType.body.copyWith(color: ZaraiColors.matti)),
          Gap(24.h),
          ZChoiceCard(
            icon: ZIcons.tractor,
            title: context.tr('i_farmer'),
            subtitle: context.tr('farmer_desc'),
            selected: role == 'farmer',
            onTap: () => auth.selectRole('farmer'),
            trailing: ZStatusPill(label: context.tr('seller_buyer_badge'), tone: ZTone.brand),
          ),
          Gap(12.h),
          ZChoiceCard(
            icon: ZIcons.basket,
            color: ZaraiColors.harvest,
            title: context.tr('i_buyer'),
            subtitle: context.tr('buyer_desc'),
            selected: role == 'buyer',
            onTap: () => auth.selectRole('buyer'),
          ),
          Gap(20.h),
          ZBanner(message: context.tr('role_change_note'), tone: ZTone.neutral),
        ],
      ),
      bottomBar: ZBottomBar(
        above: Text(
          '${context.tr('terms_prefix')}${context.tr('terms_service')}',
          textAlign: TextAlign.center,
          style: ZType.caption,
        ),
        children: [
          ZButton(label: context.tr('continue'), onPressed: () => _continue(context, ref)),
        ],
      ),
    );
  }
}
