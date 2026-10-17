import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';

import '../../../core/l10n/app_strings.dart';
import '../../../shared/widgets/widgets.dart';
import '../../auth/screens/welcome_screen.dart';
import '../../home/MainPage.dart';
import '../../marketplace/buyerside/MainPage.dart';
import '../../zarai_bot/screens/askAiScreen.dart' show ZaraiHelpScreen;
import '../providers/account_provider.dart';

class AccountView extends ConsumerWidget {
  final String side;
  const AccountView({super.key, required this.side});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final account = ref.watch(accountProvider);
    return Material(
      color: ZaraiColors.chuna,
      child: ZAsyncView<AccountInfo>(
        value: account,
        onRetry: () => ref.invalidate(accountProvider),
        loading: const Center(child: ZLoader()),
        data: (a) => ZScrollBody(
          onRefresh: () => ref.refresh(accountProvider.future),
          padding: EdgeInsets.only(top: 8.h, bottom: 40.h),
          children: [
            _Header(account: a, side: side),
            Gap(24.h),
            ZSectionHeader(title: context.tr('account_info')),
            ZPanel(
              padding: EdgeInsets.symmetric(horizontal: 14.w, vertical: 4.h),
              child: Column(
                children: [
                  ZInfoRow(
                    icon: ZIcons.user,
                    iconColor: ZaraiColors.berry,
                    label: context.tr('full_name'),
                    value: a.name ?? '—',
                  ),
                  const Divider(height: 1, indent: 48),
                  ZInfoRow(
                    icon: ZIcons.phone,
                    iconColor: ZaraiColors.sky,
                    label: context.tr('phone_number'),
                    value: a.phone ?? '—',
                    valueDirection: TextDirection.ltr,
                  ),
                  const Divider(height: 1, indent: 48),
                  ZInfoRow(
                    icon: ZIcons.idCard,
                    iconColor: ZaraiColors.harvest,
                    label: context.tr('role'),
                    value: _roles(context, a),
                  ),
                ],
              ),
            ),
            Gap(24.h),
            ZSectionHeader(title: context.tr('account_settings')),
            ZPanel(
              child: Column(
                children: [
                  // Zarai Help left the farmer's nav bar for ZaraiReels; it lives here and on Home.
                  if (side == 'farmer') ...[
                    ZMenuTile(
                      icon: ZIcons.help,
                      iconColor: ZaraiColors.nehar,
                      title: context.tr('nav_ai_assistant'),
                      subtitle: context.tr('zarai_madad_sub'),
                      onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const ZaraiHelpScreen())),
                    ),
                    const Divider(height: 1, indent: 66),
                  ],
                  ZMenuTile(
                    icon: ZIcons.language,
                    iconColor: ZaraiColors.sky,
                    title: context.tr('language'),
                    subtitle: context.tr('lang_name'),
                    trailing: Text(context.tr('switch_language'), style: ZType.label.copyWith(color: ZaraiColors.nehar)),
                    onTap: () => toggleAppLanguage(context),
                  ),
                  const Divider(height: 1, indent: 66),
                  ..._roleRows(context, ref, a),
                ],
              ),
            ),
            Gap(24.h),
            ZPanel(
              child: ZMenuTile(
                icon: ZIcons.logout,
                title: context.tr('logout'),
                destructive: true,
                onTap: () => _logout(context, ref),
              ),
            ),
          ],
        ),
      ),
    );
  }

  String _roles(BuildContext context, AccountInfo a) {
    final names = [
      if (a.isFarmer) context.tr('farmer'),
      if (a.isBuyer) context.tr('buyer'),
    ];
    return names.isEmpty ? context.tr(side == 'buyer' ? 'buyer' : 'farmer') : names.join(' / ');
  }

  List<Widget> _roleRows(BuildContext context, WidgetRef ref, AccountInfo a) {
    if (side == 'farmer') {
      return [
        a.isBuyer
            ? ZMenuTile(
                icon: ZIcons.cart,
                iconColor: ZaraiColors.harvest,
                title: context.tr('switch_buyer'),
                onTap: () => Navigator.pushAndRemoveUntil(
                    context, MaterialPageRoute(builder: (_) => MainPageBuyer()), (_) => false),
              )
            : ZMenuTile(
                icon: ZIcons.cart,
                iconColor: ZaraiColors.harvest,
                title: context.tr('upgrade_buyer_account'),
                subtitle: context.tr('upgrade_buyer_body'),
                onTap: () => _upgradeToBuyer(context),
              ),
      ];
    }
    return [
      a.isFarmer
          ? ZMenuTile(
              icon: ZIcons.tractor,
              iconColor: ZaraiColors.leaf,
              title: context.tr('switch_farmer'),
              subtitle: context.tr('switch_farmer_sub'),
              onTap: () =>
                  Navigator.pushAndRemoveUntil(context, MaterialPageRoute(builder: (_) => MainPage()), (_) => false),
            )
          : ZMenuTile(
              icon: ZIcons.tractor,
              iconColor: ZaraiColors.leaf,
              title: context.tr('upgrade_farmer_account'),
              subtitle: context.tr('upgrade_farmer_sub'),
              trailing: ref.watch(accountControllerProvider).isLoading
                  ? const ZDots()
                  : null,
              onTap: () async {
                final ok = await ref.read(accountControllerProvider.notifier).upgradeToFarmer();
                if (!context.mounted) return;
                if (ok) {
                  showZSnack(context, context.tr('upgrade_farmer_ok'), tone: ZTone.good);
                } else {
                  showZErrorDialog(context, ref.read(accountControllerProvider).error ?? Exception());
                }
              },
            ),
    ];
  }

  Future<void> _logout(BuildContext context, WidgetRef ref) async {
    final ok = await showZConfirm(
      context,
      title: context.tr('logout'),
      message: context.tr('logout_q'),
      confirmLabel: context.tr('logout'),
      destructive: true,
    );
    if (!ok || !context.mounted) return;
    await ref.read(accountControllerProvider.notifier).logout();
    if (!context.mounted) return;
    Navigator.pushAndRemoveUntil(context, MaterialPageRoute(builder: (_) => const WelcomeScreen()), (_) => false);
  }

  void _upgradeToBuyer(BuildContext context) {
    showZSheet<void>(context, builder: (_) => const _UpgradeToBuyerSheet());
  }
}

class _Header extends StatelessWidget {
  final AccountInfo account;
  final String side;
  const _Header({required this.account, required this.side});

  @override
  Widget build(BuildContext context) {
    return ZHeroCard(
      child: Row(
        children: [
          // Marigold avatar with a white ring, so it stands out on the field.
          Container(
            padding: const EdgeInsets.all(3),
            decoration: const BoxDecoration(color: Colors.white, shape: BoxShape.circle),
            child: ZAvatar(
              name: account.name,
              size: 68,
              background: ZaraiColors.sarson,
              foreground: ZaraiColors.sarsonInk,
            ),
          ),
          Gap(16.w),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  account.name ?? context.tr(side == 'buyer' ? 'buyer' : 'farmer'),
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: ZType.h1.copyWith(color: ZHeroCard.onHero),
                ),
                if (account.phone != null)
                  Text(
                    account.phone!,
                    textDirection: TextDirection.ltr,
                    style: ZType.bodySm.copyWith(color: ZHeroCard.onHeroMuted),
                  ),
                Gap(8.h),
                Wrap(
                  spacing: 6.w,
                  runSpacing: 6.h,
                  children: [
                    if (account.isFarmer) _HeroPill(label: context.tr('farmer'), icon: ZIcons.tractor),
                    if (account.isBuyer) _HeroPill(label: context.tr('buyer'), icon: ZIcons.cart),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _HeroPill extends StatelessWidget {
  final String label;
  final IconData icon;
  const _HeroPill({required this.label, required this.icon});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: EdgeInsets.symmetric(horizontal: 10.w, vertical: 3.h),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.2),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: Colors.white.withValues(alpha: 0.35)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 14.sp, color: ZaraiColors.sarson),
          Gap(5.w),
          Text(label, style: ZType.caption.copyWith(color: Colors.white, fontWeight: FontWeight.w600)),
        ],
      ),
    );
  }
}

/// Password step for adding the buyer role.
class _UpgradeToBuyerSheet extends ConsumerStatefulWidget {
  const _UpgradeToBuyerSheet();

  @override
  ConsumerState<_UpgradeToBuyerSheet> createState() => _UpgradeToBuyerSheetState();
}

class _UpgradeToBuyerSheetState extends ConsumerState<_UpgradeToBuyerSheet> {
  final _password = TextEditingController();

  @override
  void dispose() {
    _password.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (_password.text.trim().length < 6) {
      showZSnack(context, context.tr('password_short'), tone: ZTone.bad);
      return;
    }
    final ok = await ref.read(accountControllerProvider.notifier).upgradeToBuyer(_password.text.trim());
    if (!mounted) return;
    if (!ok) {
      // Keep the sheet open so the password can be tried again.
      showZErrorDialog(context, ref.read(accountControllerProvider).error ?? Exception(), onRetry: _submit);
      return;
    }
    Navigator.pop(context);
    showZSnack(context, context.tr('upgrade_ok'), tone: ZTone.good);
  }

  @override
  Widget build(BuildContext context) {
    final busy = ref.watch(accountControllerProvider).isLoading;
    return ZPage(
      padding: EdgeInsets.only(bottom: 20.h),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(context.tr('upgrade_buyer'), style: ZType.h2),
          Text(context.tr('upgrade_buyer_body'), style: ZType.bodySm.copyWith(color: ZaraiColors.matti)),
          Gap(16.h),
          ZField(
            label: context.tr('password'),
            controller: _password,
            icon: ZIcons.lock,
            obscure: true,
            autofocus: true,
            onSubmitted: (_) => _submit(),
          ),
          Gap(16.h),
          ZButton(label: context.tr('upgrade'), loading: busy, onPressed: _submit),
        ],
      ),
    );
  }
}
