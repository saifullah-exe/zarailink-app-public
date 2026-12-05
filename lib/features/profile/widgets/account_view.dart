import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';

import '../../../core/l10n/app_strings.dart';
import '../../../shared/widgets/widgets.dart';
import '../../auth/repositories/user_repository.dart';
import '../../auth/screens/welcome_screen.dart';
import '../../crop/screens/crop_hub_screen.dart';
import '../../home/MainPage.dart';
import '../../marketplace/buyerside/MainPage.dart';
import '../../marketplace/providers/marketplace_providers.dart';
import '../../marketplace/screens/MarketPlacePage.dart';
import '../../marketplace/widgets/market_widgets.dart' show qty;
import '../../support/screens/support_screen.dart';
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
            if (side == 'farmer') ...[
              Gap(24.h),
              ZSectionHeader(title: context.tr('quick_actions')),
              const _Shortcuts(),
            ],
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
                  ZMenuTile(
                    icon: ZIcons.language,
                    iconColor: ZaraiColors.sky,
                    title: context.tr('language'),
                    subtitle: context.tr('lang_${serverLanguages.contains(serverLang) ? serverLang : 'ur'}'),
                    trailing: Container(
                      padding: EdgeInsets.symmetric(horizontal: 12.w, vertical: 4.h),
                      decoration: BoxDecoration(
                        color: ZaraiColors.neharSoft,
                        borderRadius: BorderRadius.circular(ZaraiRadius.chip),
                      ),
                      child: Text(
                        context.tr('change'),
                        style: ZType.label.copyWith(fontSize: 13.sp, color: ZaraiColors.neharDeep),
                      ),
                    ),
                    onTap: () => showZSheet<void>(context, builder: (_) => const _LanguageSheet()),
                  ),
                  const Divider(height: 1, indent: 66),
                  ..._roleRows(context, ref, a),
                ],
              ),
            ),
            Gap(24.h),
            ZSectionHeader(title: context.tr('sup_section')),
            ZPanel(
              child: ZMenuTile(
                icon: ZIcons.help,
                iconColor: ZaraiColors.leaf,
                title: context.tr('sup_title'),
                subtitle: context.tr('sup_entry_sub'),
                onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const SupportScreen())),
              ),
            ),
            Gap(28.h),
            SizedBox(
              height: 52.h,
              child: OutlinedButton.icon(
                onPressed: () => confirmLogout(context, ref),
                style: OutlinedButton.styleFrom(
                  foregroundColor: ZaraiColors.blight,
                  backgroundColor: ZaraiColors.surface,
                  side: BorderSide(color: ZaraiColors.blight.withValues(alpha: 0.4), width: 1.5),
                  shape: const StadiumBorder(),
                ),
                icon: Icon(ZIcons.logout, size: 20.sp),
                label: Text(
                  context.tr('logout'),
                  style: ZType.label.copyWith(fontSize: 16.sp, height: 1.5, color: ZaraiColors.blight),
                ),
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


  void _upgradeToBuyer(BuildContext context) {
    showZSheet<void>(context, builder: (_) => const _UpgradeToBuyerSheet());
  }
}

/// Who is signed in: avatar, name, phone and roles on the emerald card, with
/// their marketplace activity underneath.
class _Header extends ConsumerWidget {
  final AccountInfo account;
  final String side;
  const _Header({required this.account, required this.side});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final threads = ref.watch(myThreadsProvider).valueOrNull;
    final listings = side == 'farmer' ? ref.watch(myListingsProvider).valueOrNull : null;
    String n(int? v) => v == null ? '–' : qty(v);
    // Open talks on this side of the account: selling for farmers, buying for buyers.
    final talks = threads?.where((t) => t.isActive && t.iAmSeller == (side == 'farmer')).length;
    final deals = threads?.where((t) => t.status == 'deal_made' || t.dealId != null).length;
    final stats = [
      if (side == 'farmer') (n(listings?.where((l) => l.status == 'active').length), context.tr('mk_live_listings')),
      (n(talks), context.tr(side == 'farmer' ? 'active_bids' : 'pf_negotiations')),
      (n(deals), context.tr('tab_deals')),
    ];

    return ZGradientCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              // Marigold avatar with a white ring, so it stands out on the green.
              Container(
                padding: const EdgeInsets.all(3),
                decoration: const BoxDecoration(
                  color: Colors.white,
                  shape: BoxShape.circle,
                  boxShadow: [BoxShadow(color: Color(0x33000000), blurRadius: 12, offset: Offset(0, 4))],
                ),
                child: ZAvatar(
                  name: account.name,
                  size: 72,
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
                      style: ZType.h1.copyWith(color: ZGradientCard.onCard, height: 1.3),
                    ),
                    if (account.phone != null)
                      Row(
                        children: [
                          Icon(ZIcons.phone, size: 13.sp, color: ZGradientCard.onCardMuted),
                          Gap(5.w),
                          Text(
                            account.phone!,
                            textDirection: TextDirection.ltr,
                            style: ZType.bodySm.copyWith(color: ZGradientCard.onCardMuted),
                          ),
                        ],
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
          Gap(18.h),
          ZHeroStats(stats: stats),
        ],
      ),
    );
  }
}

/// The farmer's main tools, one tap from the profile.
class _Shortcuts extends StatelessWidget {
  const _Shortcuts();

  @override
  Widget build(BuildContext context) {
    void push(Widget w) => Navigator.push(context, MaterialPageRoute(builder: (_) => w));
    return ZTileGrid(
      columns: 3,
      tileHeight: 118,
      spacing: 10,
      children: [
        ZFeatureTile(
          compact: true,
          icon: ZIcons.market,
          color: ZaraiColors.harvest,
          title: context.tr('marketplace'),
          onTap: () => push(const Marketplacepage()),
        ),
        ZFeatureTile(
          compact: true,
          icon: ZIcons.crop,
          color: ZaraiColors.nehar,
          title: context.tr('pf_my_crops'),
          onTap: () => push(const CropHubScreen()),
        ),
        // Zarai Help left the farmer's nav bar for ZaraiReels; it lives here and on Home.
        ZFeatureTile(
          compact: true,
          icon: ZIcons.bot,
          color: ZaraiColors.sky,
          title: context.tr('nav_ai_assistant'),
          onTap: () => push(const ZaraiHelpScreen()),
        ),
      ],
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

/// Asks first, then logs out and returns to the welcome screen (Profile button and voice "لاگ آؤٹ").
Future<void> confirmLogout(BuildContext context, WidgetRef ref) async {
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

/// Urdu, English, Punjabi or Saraiki (backend `preferred_language`). The
/// screens are in Urdu for Punjabi and Saraiki; ZaraiAgent's notices and
/// voice, and soil advice, come in the chosen language.
class _LanguageSheet extends StatefulWidget {
  const _LanguageSheet();

  @override
  State<_LanguageSheet> createState() => _LanguageSheetState();
}

class _LanguageSheetState extends State<_LanguageSheet> {
  String? _saving;

  Future<void> _pick(String lang) async {
    setState(() => _saving = lang);
    try {
      await UserRepository.instance.updateProfile(preferredLanguage: lang);
    } catch (e) {
      if (!mounted) return;
      setState(() => _saving = null);
      showZErrorDialog(context, e, onRetry: () => _pick(lang));
      return;
    }
    if (!mounted) return;
    await setServerLanguage(context, lang);
    if (!mounted) return;
    Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) {
    return ZPage(
      padding: EdgeInsets.only(bottom: 20.h),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(context.tr('language'), style: ZType.h2),
          Text(context.tr('lang_pick_sub'), style: ZType.bodySm.copyWith(color: ZaraiColors.matti)),
          Gap(8.h),
          for (final l in serverLanguages)
            ListTile(
              contentPadding: EdgeInsets.zero,
              leading: Icon(
                l == serverLang ? Icons.radio_button_checked : Icons.radio_button_off,
                color: ZaraiColors.nehar,
              ),
              title: Text(context.tr('lang_$l'), style: ZType.label),
              subtitle: l == 'pa' || l == 'skr' ? Text(context.tr('lang_voice_only'), style: ZType.caption) : null,
              trailing: _saving == l ? const ZDots() : null,
              onTap: _saving == null ? () => _pick(l) : null,
            ),
        ],
      ),
    );
  }
}
