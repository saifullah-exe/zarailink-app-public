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
import '../market_insights/screens/market_insights_screen.dart';
import '../marketplace/screens/MarketPlacePage.dart';
import '../marketplace/screens/ProductDetails.dart';
import '../marketplace/widgets/mandi_board.dart';
import '../../core/constants/crops.dart' show cropInfo;
import '../marketplace/models/listing_model.dart';
import '../marketplace/widgets/market_widgets.dart' show ListingStatusDot, qty, rs;
import '../marketplace/widgets/negotiation_card.dart' show OpenBidsBadge;
import '../crop/models/crop_models.dart' show AlertSeverity;
import '../crop/providers/crop_providers.dart';
import '../crop/screens/crop_hub_screen.dart';
import '../crop/widgets/progress_check_in.dart';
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
    ref.invalidate(serverAlertsProvider);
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
      Gap(22.h),
      ZSectionHeader(title: context.tr('quick_actions')),
      ZTileGrid(
        tileHeight: 172,
        minTileWidth: 150,
        children: [
          _CropAdvisoryTile(onTap: () => push(const CropHubScreen())),
          ZFeatureTile(
            icon: ZIcons.bot,
            color: ZaraiColors.sky,
            title: context.tr('nav_ai_assistant'),
            subtitle: context.tr('tool_ask_sub'),
            onTap: () => push(const ZaraiHelpScreen()),
          ),
          ZFeatureTile(
            icon: ZIcons.soil,
            color: ZaraiColors.soil,
            title: context.tr('tool_soil'),
            subtitle: context.tr('tool_soil_sub'),
            onTap: () => onOpenTab?.call(1),
          ),
          ZFeatureTile(
            icon: ZIcons.market,
            color: ZaraiColors.harvest,
            title: context.tr('tool_sell'),
            subtitle: context.tr('tool_sell_sub'),
            onTap: () => push(Marketplacepage()),
          ),
        ],
      ),
    ];
    final marketAndListings = [
      _MandiBoard(onAll: () => push(const MarketInsightsScreen())),
      Gap(28.h),
      ZSectionHeader(
        title: context.tr('my_crops'),
        action: context.tr('view_all'),
        onAction: () => push(Marketplacepage()),
      ),
      _MyListings(onPost: () => push(Marketplacepage())),
    ];

    // Asks about overdue irrigation / fertiliser steps the farmer has not logged.
    return ProgressCheckIn(
      child: ColoredBox(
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
                      Expanded(
                        child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: marketAndListings),
                      ),
                    ],
                  ),
                ],
              );
            },
          ),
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
  static String seasonKey(DateTime d) => d.month >= 10 || d.month <= 3 ? 'season_rabi' : 'season_kharif';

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
              Expanded(
                child: Text(context.tr('salaam'), style: ZType.bodySm.copyWith(color: ZHeroCard.onHeroMuted)),
              ),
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
          child: const Center(child: ZLoader(size: 56)),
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
                Text(
                  context.tr('wx_none'),
                  style: TextStyle(fontSize: 14.sp, height: 1.7, color: ZaraiColors.ink),
                ),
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
                      Text(
                        context.tr(_dayKeys[d.offset]),
                        style: TextStyle(fontSize: 13.sp, height: 1.7, color: ZaraiColors.matti),
                      ),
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
    style: TextStyle(fontSize: faint ? 12.sp : 14.sp, height: 1.6, color: faint ? ZaraiColors.matti : ZaraiColors.ink),
  );
}

/// Disease scanning gets the wide tile: it is the job most farmers open the
/// app for.
class _ScanTile extends StatelessWidget {
  final VoidCallback onTap;
  const _ScanTile({required this.onTap});

  @override
  Widget build(BuildContext context) {
    final radius = BorderRadius.circular(ZaraiRadius.card);
    return DecoratedBox(
      decoration: BoxDecoration(
        borderRadius: radius,
        boxShadow: const [BoxShadow(color: Color(0x330E8A5F), blurRadius: 18, offset: Offset(0, 8))],
        gradient: const LinearGradient(
          begin: AlignmentDirectional.topStart,
          end: AlignmentDirectional.bottomEnd,
          colors: [ZaraiColors.nehar, ZaraiColors.neharDeep],
        ),
      ),
      child: Material(
        color: Colors.transparent,
        shape: RoundedRectangleBorder(borderRadius: radius),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTap,
          child: Padding(
            padding: EdgeInsets.symmetric(horizontal: 16.w, vertical: 16.h),
            child: Row(
              children: [
                Container(
                  width: 56.w,
                  height: 56.w,
                  decoration: BoxDecoration(color: Colors.white.withValues(alpha: 0.16), shape: BoxShape.circle),
                  child: Icon(ZIcons.camera, color: Colors.white, size: 28.sp),
                ),
                SizedBox(width: 14.w),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        context.tr('tool_scan'),
                        style: TextStyle(
                          fontSize: 17.sp,
                          height: 1.6,
                          fontWeight: FontWeight.w700,
                          color: Colors.white,
                        ),
                      ),
                      Text(
                        context.tr('tool_scan_sub'),
                        style: TextStyle(fontSize: 13.sp, height: 1.6, color: ZHeroCard.onHeroMuted),
                      ),
                    ],
                  ),
                ),
                Container(
                  width: 36.w,
                  height: 36.w,
                  decoration: const BoxDecoration(color: ZaraiColors.sarson, shape: BoxShape.circle),
                  child: Icon(ZIcons.chevronForward, color: ZaraiColors.sarsonInk, size: 20.sp),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Module 3 entry: the farmer's crops with live alert counts (SDS FR3.4).
class _CropAdvisoryTile extends ConsumerWidget {
  final VoidCallback onTap;
  const _CropAdvisoryTile({required this.onTap});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final dashes = ref.watch(activeDashboardsProvider).valueOrNull ?? const [];
    final area = ref.watch(areaAlertsProvider).valueOrNull ?? const [];
    final alerts = [
      for (final d in dashes) ...d.alerts,
      ...area,
    ].where((a) => a.severity != AlertSeverity.green).toList();
    final red = alerts.any((a) => a.severity == AlertSeverity.red);
    final sub = alerts.isNotEmpty
        ? context.tr('m3_home_alerts', {'n': '${alerts.length}'})
        : context.tr('m3_home_card_sub');
    return ZFeatureTile(
      icon: ZIcons.crop,
      color: ZaraiColors.nehar,
      title: context.tr('m3_home_card'),
      subtitle: sub,
      subtitleColor: alerts.isEmpty ? null : (red ? ZaraiColors.blight : ZaraiColors.sarsonInk),
      badge: dashes.isEmpty ? null : ZStatusPill(label: '${dashes.length}', tone: ZTone.brand, icon: ZIcons.crop),
      onTap: onTap,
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
          child: const Center(child: ZDots(color: ZaraiColors.sarson, size: 8)),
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
      footer: MandiBoardLink(label: context.tr('board_all'), onTap: onAll),
    );
  }
}

/// The farmer's listings as a swipeable rail of photo cards, ending in a
/// card that posts a new one.
class _MyListings extends ConsumerWidget {
  final VoidCallback onPost;
  const _MyListings({required this.onPost});

  static double get _cardWidth => 180.w;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final listings = ref.watch(myListingsProvider);
    return listings.when(
      loading: () => _rail(context, const [_CropCardSkeleton(), _CropCardSkeleton(), _CropCardSkeleton()]),
      error: (_, _) => _empty(context),
      data: (list) => list.isEmpty
          ? _empty(context)
          : _rail(context, [
              for (final l in list.take(8))
                _MyCropCard(
                  listing: l,
                  onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => Productdetails(listing: l))),
                ),
              _PostCropCard(onTap: onPost),
            ]),
    );
  }

  Widget _rail(BuildContext context, List<Widget> cards) {
    // On phones the rail runs out to the screen edge; in the two-column
    // layout it stays inside its column. Cards share the tallest one's height,
    // so the rail fits any text size without a fixed height.
    final bleed = ZBreakpoints.of(MediaQuery.sizeOf(context).width) != ZWidth.wide;
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      clipBehavior: bleed ? Clip.none : Clip.hardEdge,
      padding: EdgeInsets.only(bottom: 18.h),
      child: IntrinsicHeight(
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            for (var i = 0; i < cards.length; i++) ...[
              if (i > 0) SizedBox(width: 12.w),
              SizedBox(width: _cardWidth, child: cards[i]),
            ],
          ],
        ),
      ),
    );
  }

  Widget _empty(BuildContext context) => ZPanel(
    padding: EdgeInsets.all(18.w),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            const ZIconDisc(icon: ZIcons.sell, color: ZaraiColors.harvest, size: 52),
            Gap(14.w),
            Expanded(child: Text(context.tr('home_listings_empty'), style: ZType.bodySm.copyWith(height: 1.6))),
          ],
        ),
        Gap(14.h),
        ZButton(label: context.tr('post_crop'), icon: ZIcons.add, expand: false, onPressed: onPost),
      ],
    ),
  );
}

/// One listing: photo with its status and open bids on top and the price set
/// over a dark fade, then the crop, amount and grade.
class _MyCropCard extends StatelessWidget {
  final ListingModel listing;
  final VoidCallback onTap;
  const _MyCropCard({required this.listing, required this.onTap});

  @override
  Widget build(BuildContext context) {
    final l = listing;
    final info = cropInfo(l.cropType);
    final name = context.trValue(l.cropType);
    final variety = l.variety?.trim() ?? '';
    Widget meta(IconData icon, String text) => Row(
      children: [
        Icon(icon, size: 13.sp, color: ZaraiColors.matti),
        Gap(5.w),
        Expanded(
          child: Text(text, maxLines: 1, overflow: TextOverflow.ellipsis, style: ZType.caption),
        ),
      ],
    );
    return ZPanel(
      onTap: onTap,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          SizedBox(
            height: 124.h,
            child: Stack(
              fit: StackFit.expand,
              children: [
                ZNetImage(
                  url: l.imageUrl,
                  radius: 0,
                  placeholderIcon: info.icon,
                  placeholderEmoji: info.emoji,
                  placeholderColor: info.color,
                ),
                const DecoratedBox(
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.topCenter,
                      end: Alignment.bottomCenter,
                      stops: [0.35, 1],
                      colors: [Color(0x00000000), Color(0x99000000)],
                    ),
                  ),
                ),
                PositionedDirectional(
                  top: 8.h,
                  start: 8.w,
                  child: ListingStatusDot(status: l.status),
                ),
                PositionedDirectional(
                  top: 8.h,
                  end: 8.w,
                  child: OpenBidsBadge(listingId: l.id),
                ),
                PositionedDirectional(
                  start: 10.w,
                  end: 10.w,
                  bottom: 8.h,
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      Flexible(
                        child: FittedBox(
                          fit: BoxFit.scaleDown,
                          alignment: AlignmentDirectional.centerStart,
                          child: Text(
                            '${tr('rs')} ${rs(l.unitPricePkr)}',
                            textDirection: TextDirection.ltr,
                            style: ZType.figure(24, color: Colors.white),
                          ),
                        ),
                      ),
                      Gap(6.w),
                      Text(
                        context.tr('per_maund_short'),
                        maxLines: 1,
                        style: ZType.caption.copyWith(color: Colors.white.withValues(alpha: 0.85), height: 1.3),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          Expanded(
            child: Padding(
              padding: EdgeInsets.fromLTRB(12.w, 8.h, 12.w, 10.h),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    variety.isEmpty ? name : '$name ($variety)',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: ZType.h3.copyWith(fontSize: 16.sp, height: 1.45),
                  ),
                  Gap(2.h),
                  meta(ZIcons.weight, context.tr('qty_maunds', {'qty': qty(l.quantityMaund)})),
                  if (l.qualityGrade.isNotEmpty) meta(ZIcons.grade, context.trValue(l.qualityGrade)),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// Last card in the rail: post another crop.
class _PostCropCard extends StatelessWidget {
  final VoidCallback onTap;
  const _PostCropCard({required this.onTap});

  @override
  Widget build(BuildContext context) {
    return ZPanel(
      onTap: onTap,
      elevated: false,
      color: ZaraiColors.selectedTint,
      borderColor: ZaraiColors.nehar.withValues(alpha: 0.28),
      borderWidth: 1.5,
      padding: EdgeInsets.all(14.w),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          const ZIconDisc(icon: ZIcons.add, color: ZaraiColors.nehar, size: 54, solid: true),
          Gap(12.h),
          Text(
            context.tr('post_crop'),
            textAlign: TextAlign.center,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: ZType.label.copyWith(color: ZaraiColors.neharDeep, height: 1.45),
          ),
        ],
      ),
    );
  }
}

/// Grey stand-in while listings load.
class _CropCardSkeleton extends StatelessWidget {
  const _CropCardSkeleton();

  @override
  Widget build(BuildContext context) {
    Widget bar(double width) => Container(
      width: width,
      height: 10.h,
      decoration: BoxDecoration(color: ZaraiColors.chunaDeep, borderRadius: BorderRadius.circular(6)),
    );
    return ZPanel(
      elevated: false,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(height: 124.h, color: ZaraiColors.chunaDeep),
          Padding(
            padding: EdgeInsets.all(12.w),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [bar(110.w), Gap(10.h), bar(70.w), Gap(8.h), bar(90.w)],
            ),
          ),
        ],
      ),
    );
  }
}

/// Urdu lists use the Arabic comma.
String _listSep(BuildContext context) => Directionality.of(context) == TextDirection.rtl ? '، ' : ', ';
