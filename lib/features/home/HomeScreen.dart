import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:intl/intl.dart' show DateFormat;

import '../../core/l10n/app_strings.dart';
import '../../shared/widgets/widgets.dart';
import '../disease_detection/context/weather_cache.dart';
import '../profile/providers/account_provider.dart';
import '../marketplace/mandi_rates.dart';
import '../marketplace/providers/marketplace_providers.dart';
import '../marketplace/screens/InsightsScreen.dart';
import '../marketplace/screens/MarketPlacePage.dart';
import '../marketplace/screens/ProductDetails.dart';
import '../marketplace/widgets/mandi_board.dart';
import '../marketplace/widgets/market_widgets.dart' show ListingRow, ZPanelList;
import '../marketplace/widgets/negotiation_card.dart' show OpenBidsBadge;
import '../zarai_bot/screens/askAiScreen.dart' show ZaraiHelpScreen;
import 'home_weather.dart';

class HomeScreen extends ConsumerWidget {
  final ValueChanged<int>? onOpenTab;
  const HomeScreen({super.key, this.onOpenTab});

  Future<void> _refresh(WidgetRef ref) async {
    ref.invalidate(homeWeatherProvider);
    ref.invalidate(myListingsProvider);
    ref.invalidate(myThreadsProvider);
    ref.invalidate(accountProvider);
    await ref.refresh(mandiRatesProvider.future).then((_) {}, onError: (_) {});
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    void push(Widget screen) => Navigator.push(context, MaterialPageRoute(builder: (_) => screen));
    final name = ref.watch(accountProvider).valueOrNull?.name?.trim() ?? '';
    final header = _Header(name: name, onProfile: () => onOpenTab?.call(4));
    final weatherAndTools = [
      const _WeatherPanel(),
      Gap(16.h),
      _ScanTile(onTap: () => onOpenTab?.call(2)),
      Gap(12.h),
      Row(
        children: [
          _ToolTile(icon: ZIcons.soil, color: ZaraiColors.soil, label: context.tr('tool_soil'), onTap: () => onOpenTab?.call(1)),
          Gap(10.w),
          _ToolTile(
            icon: ZIcons.help,
            color: ZaraiColors.sky,
            label: context.tr('nav_ai_assistant'),
            onTap: () => push(const ZaraiHelpScreen()),
          ),
          Gap(10.w),
          _ToolTile(icon: ZIcons.market, color: ZaraiColors.harvest, label: context.tr('tool_sell'), onTap: () => push(Marketplacepage())),
        ],
      ),
    ];
    final marketAndListings = [
      _MandiBoard(onAll: () => push(const Insightscreen())),
      Gap(28.h),
      ZSectionHeader(
        title: context.tr('my_crops'),
        action: context.tr('view_all'),
        onAction: () => push(Marketplacepage()),
      ),
      _MyListings(onPost: () => push(Marketplacepage())),
    ];

    return ColoredBox(
      color: ZaraiColors.chuna,
      child: SafeArea(
        bottom: false,
        // One column on phones; two side by side when the screen is wide
        // (tablets, landscape), so nothing stretches into long thin panels.
        child: LayoutBuilder(
          builder: (context, box) {
            final wide = ZBreakpoints.of(box.maxWidth) == ZWidth.wide;
            if (!wide) {
              return ZScrollBody(
                onRefresh: () => _refresh(ref),
                padding: EdgeInsets.only(top: 12.h, bottom: 28.h),
                children: [header, Gap(20.h), ...weatherAndTools, Gap(28.h), ...marketAndListings],
              );
            }
            return ZScrollBody(
              onRefresh: () => _refresh(ref),
              maxWidth: 1100,
              padding: EdgeInsets.only(top: 16.h, bottom: 28.h),
              children: [
                header,
                Gap(20.h),
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(child: Column(children: weatherAndTools)),
                    Gap(20.w),
                    Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: marketAndListings)),
                  ],
                ),
              ],
            );
          },
        ),
      ),
    );
  }
}

class _Header extends StatelessWidget {
  final String name;
  final VoidCallback onProfile;
  const _Header({required this.name, required this.onProfile});

  /// Rabi is sown from October and cut by April; the rest of the year is Kharif.
  static String seasonKey(DateTime d) =>
      d.month >= 10 || d.month <= 3 ? 'season_rabi' : 'season_kharif';

  String _date(BuildContext context, DateTime d) {
    try {
      return DateFormat.MMMMd(Localizations.localeOf(context).languageCode).format(d);
    } catch (_) {
      return '${d.day}/${d.month}';
    }
  }

  @override
  Widget build(BuildContext context) {
    final now = DateTime.now();
    return ZHeroCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(child: Text(context.tr('salaam'), style: ZType.bodySm.copyWith(color: ZHeroCard.onHeroMuted))),
              _LanguageSwitch(),
              Gap(8.w),
              IconButton(
                onPressed: onProfile,
                tooltip: context.tr('nav_profile'),
                style: IconButton.styleFrom(
                  backgroundColor: Colors.white.withValues(alpha: 0.14),
                  fixedSize: Size.square(44.w),
                ),
                icon: Icon(ZIcons.profile, color: Colors.white, size: 22.sp),
              ),
            ],
          ),
          Text(
            name.isEmpty ? context.tr('farmer') : name,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: ZType.h1.copyWith(color: ZHeroCard.onHero),
          ),
          Gap(2.h),
          Text(
            '${context.tr(seasonKey(now))}${_listSep(context)}${_date(context, now)}',
            style: ZType.label.copyWith(color: ZaraiColors.sarson),
          ),
        ],
      ),
    );
  }
}

/// Shows the language you can switch to, written in that language.
class _LanguageSwitch extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final urdu = Localizations.localeOf(context).languageCode == 'ur';
    return Material(
      color: Colors.white.withValues(alpha: 0.14),
      shape: const StadiumBorder(),
      child: InkWell(
        customBorder: const StadiumBorder(),
        onTap: () => toggleAppLanguage(context),
        child: Container(
          height: 44.w,
          padding: EdgeInsets.symmetric(horizontal: 14.w),
          alignment: Alignment.center,
          child: Text(
            urdu ? 'English' : 'اردو',
            style: TextStyle(
              fontSize: urdu ? 14.sp : 16.sp,
              height: 1.4,
              fontWeight: FontWeight.w600,
              color: Colors.white,
            ),
          ),
        ),
      ),
    );
  }
}

class _WeatherPanel extends ConsumerWidget {
  const _WeatherPanel();

  static const _dayKeys = ['wx_today', 'wx_tomorrow', 'wx_day_after'];

  Future<void> _allowLocation(BuildContext context, WidgetRef ref) async {
    final messenger = ScaffoldMessenger.of(context);
    final failed = context.tr('wx_failed');
    final result = await WeatherCache.instance.refresh(askPermission: true);
    if (result.status != WeatherFetchStatus.ok) {
      messenger.showSnackBar(SnackBar(content: Text(failed)));
    }
    ref.invalidate(homeWeatherProvider);
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final weather = ref.watch(homeWeatherProvider);
    return ZPanel(
      child: weather.when(
        loading: () => SizedBox(
          height: 120.h,
          child: const Center(child: CircularProgressIndicator(strokeWidth: 2)),
        ),
        error: (_, __) => _noWeather(context, ref),
        data: (w) => w == null ? _noWeather(context, ref) : _body(context, w),
      ),
    );
  }

  Widget _noWeather(BuildContext context, WidgetRef ref) {
    return Padding(
      padding: EdgeInsets.all(18.w),
      child: Row(
        children: [
          Icon(ZIcons.location, color: ZaraiColors.matti, size: 28.sp),
          SizedBox(width: 14.w),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(context.tr('wx_none'),
                    style: TextStyle(fontSize: 14.sp, height: 1.7, color: ZaraiColors.ink)),
                SizedBox(height: 6.h),
                TextButton(
                  onPressed: () => _allowLocation(context, ref),
                  style: TextButton.styleFrom(padding: EdgeInsets.zero, minimumSize: const Size(0, 40)),
                  child: Text(context.tr('wx_allow')),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _body(BuildContext context, WeatherNow w) {
    final rain = w.rainAhead;
    String n(double? v) => v == null ? '–' : v.round().toString();
    final age = w.ageHours < 1
        ? context.tr('wx_updated_now')
        : context.tr('wx_updated', {'h': '${w.ageHours.floor()}'});
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: EdgeInsetsDirectional.fromSTEB(18.w, 16.h, 18.w, 12.h),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Text(
                '${n(w.temp)}°',
                textDirection: TextDirection.ltr,
                style: ZaraiTextStyles.figure.copyWith(fontSize: 64.sp, color: ZaraiColors.ink),
              ),
              SizedBox(width: 16.w),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _meta(context.tr('wx_humidity', {'n': n(w.humidity)})),
                    _meta(context.tr('wx_wind', {'n': n(w.wind)})),
                    _meta(age, faint: true),
                  ],
                ),
              ),
            ],
          ),
        ),
        const Divider(height: 1),
        Padding(
          padding: EdgeInsets.symmetric(horizontal: 18.w, vertical: 12.h),
          child: Row(
            children: [
              for (final d in w.days)
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(context.tr(_dayKeys[d.offset]),
                          style: TextStyle(fontSize: 13.sp, height: 1.7, color: ZaraiColors.matti)),
                      Text(
                        '${n(d.maxTemp)}°',
                        textDirection: TextDirection.ltr,
                        style: ZaraiTextStyles.figure.copyWith(fontSize: 24.sp, color: ZaraiColors.ink),
                      ),
                      SizedBox(height: 2.h),
                      Text(
                        d.rainMm >= 0.5
                            ? context.tr('wx_rain_mm', {'mm': d.rainMm.toStringAsFixed(d.rainMm < 10 ? 1 : 0)})
                            : context.tr('wx_dry'),
                        style: TextStyle(
                          fontSize: 12.sp,
                          height: 1.7,
                          fontWeight: d.rainMm >= 0.5 ? FontWeight.w600 : FontWeight.w400,
                          color: d.rainMm >= 0.5 ? ZaraiColors.rain : ZaraiColors.matti,
                        ),
                      ),
                    ],
                  ),
                ),
            ],
          ),
        ),
        if (rain != null)
          Container(
            width: double.infinity,
            padding: EdgeInsets.symmetric(horizontal: 18.w, vertical: 10.h),
            decoration: const BoxDecoration(
              color: Color(0xFFDDEAF1),
              borderRadius: BorderRadius.vertical(bottom: Radius.circular(ZaraiRadius.card - 1)),
            ),
            child: Row(
              children: [
                Icon(ZIcons.rain, color: ZaraiColors.rain, size: 18.sp),
                SizedBox(width: 10.w),
                Expanded(
                  child: Text(
                    context.tr(rain.offset == 0 ? 'wx_rain_warn_0' : 'wx_rain_warn_1'),
                    style: TextStyle(
                      fontSize: 13.sp,
                      height: 1.7,
                      fontWeight: FontWeight.w600,
                      color: const Color(0xFF1F4F69),
                    ),
                  ),
                ),
              ],
            ),
          ),
      ],
    );
  }

  Widget _meta(String text, {bool faint = false}) => Text(
        text,
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
        style: TextStyle(
          fontSize: faint ? 12.sp : 14.sp,
          height: 1.6,
          color: faint ? ZaraiColors.matti : ZaraiColors.ink,
        ),
      );
}

/// Disease scanning gets the wide tile: it is the job most farmers open the
/// app for.
class _ScanTile extends StatelessWidget {
  final VoidCallback onTap;
  const _ScanTile({required this.onTap});

  @override
  Widget build(BuildContext context) {
    return ZPanel(
      onTap: onTap,
      child: Padding(
        padding: EdgeInsets.all(14.w),
        child: Row(
          children: [
            ZIconDisc(icon: ZIcons.camera, color: ZaraiColors.healthy, size: 54, solid: true),
            SizedBox(width: 14.w),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(context.tr('tool_scan'),
                      style: TextStyle(fontSize: 17.sp, height: 1.6, fontWeight: FontWeight.w700)),
                  Text(context.tr('tool_scan_sub'),
                      style: TextStyle(fontSize: 13.sp, height: 1.6, color: ZaraiColors.matti)),
                ],
              ),
            ),
            Icon(ZIcons.chevronForward, color: ZaraiColors.nehar, size: 26.sp),
          ],
        ),
      ),
    );
  }
}

class _ToolTile extends StatelessWidget {
  final IconData icon;
  final Color color;
  final String label;
  final VoidCallback onTap;
  const _ToolTile({required this.icon, required this.color, required this.label, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: ZPanel(
        onTap: onTap,
        child: Padding(
          padding: EdgeInsets.fromLTRB(10.w, 14.h, 10.w, 8.h),
          child: Column(
            children: [
              ZIconDisc(icon: icon, color: color, size: 46),
              SizedBox(height: 4.h),
              Text(
                label,
                textAlign: TextAlign.center,
                maxLines: 2,
                style: TextStyle(fontSize: 13.sp, height: 1.6, fontWeight: FontWeight.w600),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _MandiBoard extends ConsumerWidget {
  final VoidCallback onAll;
  const _MandiBoard({required this.onAll});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final rates = ref.watch(mandiRatesProvider);
    const onBoard = MandiBoard.onBoard;
    Widget message(String text, {Widget? action}) => Padding(
          padding: EdgeInsets.fromLTRB(18.w, 10.h, 18.w, 4.h),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(text, style: ZType.bodySm.copyWith(color: onBoard.withValues(alpha: 0.85))),
              ?action,
            ],
          ),
        );
    return MandiBoard(
      title: context.tr('screen_insights'),
      subtitle: context.tr('board_sub'),
      rates: rates.valueOrNull ?? const [],
      limit: 4,
      body: rates.when(
        skipLoadingOnRefresh: true,
        loading: () => Padding(
          padding: EdgeInsets.symmetric(vertical: 28.h),
          child: const Center(child: CircularProgressIndicator(strokeWidth: 2, color: ZaraiColors.sarson)),
        ),
        error: (_, _) => message(
          context.tr('board_failed'),
          action: TextButton(
            onPressed: () => ref.invalidate(mandiRatesProvider),
            style: TextButton.styleFrom(foregroundColor: ZaraiColors.sarson),
            child: Text(context.tr('retry')),
          ),
        ),
        data: (list) => list.isEmpty ? message(context.tr('board_empty')) : null,
      ),
      footer: InkWell(
        onTap: onAll,
        child: Padding(
          padding: EdgeInsetsDirectional.fromSTEB(18.w, 12.h, 12.w, 12.h),
          child: Row(
            children: [
              Expanded(child: Text(context.tr('board_all'), style: ZType.label.copyWith(color: ZaraiColors.sarson))),
              Icon(ZIcons.chevronForward, color: ZaraiColors.sarson, size: 22.sp),
            ],
          ),
        ),
      ),
    );
  }
}

class _MyListings extends ConsumerWidget {
  final VoidCallback onPost;
  const _MyListings({required this.onPost});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final listings = ref.watch(myListingsProvider);
    return listings.when(
      loading: () => Padding(
        padding: EdgeInsets.symmetric(vertical: 24.h),
        child: const Center(child: CircularProgressIndicator(strokeWidth: 2)),
      ),
      error: (_, __) => _empty(context),
      data: (list) => list.isEmpty
          ? _empty(context)
          : ZPanelList(
              children: [
                for (final l in list.take(5))
                  ListingRow(
                    crop: l.cropType,
                    variety: l.variety,
                    imageUrl: l.imageUrl,
                    quantityMaund: l.quantityMaund,
                    pricePerMaund: l.unitPricePkr,
                    grade: l.qualityGrade,
                    status: l.status == 'active' ? null : l.status,
                    trailingBadge: OpenBidsBadge(listingId: l.id),
                    onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => Productdetails(listing: l))),
                  ),
              ],
            ),
    );
  }

  Widget _empty(BuildContext context) => ZPanel(
        child: Padding(
          padding: EdgeInsets.all(18.w),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(context.tr('home_listings_empty'),
                  style: TextStyle(fontSize: 14.sp, height: 1.7, color: ZaraiColors.ink)),
              SizedBox(height: 12.h),
              ZButton(label: context.tr('post_crop'), icon: ZIcons.add, expand: false, onPressed: onPost),
            ],
          ),
        ),
      );
}

/// Urdu lists use the Arabic comma.
String _listSep(BuildContext context) =>
    Directionality.of(context) == TextDirection.rtl ? '، ' : ', ';
