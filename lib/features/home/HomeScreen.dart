import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:intl/intl.dart' show DateFormat, NumberFormat;
import 'package:shared_preferences/shared_preferences.dart';

import '../../core/l10n/app_strings.dart';
import '../../core/theme/app_theme.dart';
import '../disease_detection/context/weather_cache.dart';
import '../marketplace/mandi_rates.dart';
import '../marketplace/models/listing_model.dart';
import '../marketplace/providers/marketplace_providers.dart';
import '../marketplace/screens/InsightsScreen.dart';
import '../marketplace/screens/MarketPlacePage.dart';
import 'home_weather.dart';

/// Farmer home: today's weather over their land, the mandi board, the tools,
/// and what they have for sale. [onOpenTab] switches the shell's tabs
/// (1 soil, 2 disease, 3 help, 4 profile).
class HomeScreen extends ConsumerStatefulWidget {
  final ValueChanged<int>? onOpenTab;
  const HomeScreen({super.key, this.onOpenTab});

  @override
  ConsumerState<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends ConsumerState<HomeScreen> {
  String _userName = '';

  @override
  void initState() {
    super.initState();
    _loadName();
  }

  Future<void> _loadName() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString('user_name')?.trim() ?? prefs.getString('full_name')?.trim() ?? '';
    if (mounted) setState(() => _userName = raw);
  }

  Future<void> _refresh() async {
    ref.invalidate(homeWeatherProvider);
    ref.invalidate(mandiRatesProvider);
    ref.invalidate(myListingsProvider);
    await ref.read(mandiRatesProvider.future).catchError((_) => <CropRate>[]);
  }

  void _push(Widget screen) => Navigator.push(context, MaterialPageRoute(builder: (_) => screen));

  @override
  Widget build(BuildContext context) {
    final gutter = 20.w;
    return ColoredBox(
      color: ZaraiColors.chuna,
      child: SafeArea(
        bottom: false,
        child: RefreshIndicator(
          onRefresh: _refresh,
          child: ListView(
            padding: EdgeInsets.fromLTRB(gutter, 12.h, gutter, 28.h),
            children: [
              _Header(name: _userName, onProfile: () => widget.onOpenTab?.call(4)),
              SizedBox(height: 20.h),
              const _WeatherPanel(),
              SizedBox(height: 16.h),
              _ScanTile(onTap: () => widget.onOpenTab?.call(2)),
              SizedBox(height: 12.h),
              Row(
                children: [
                  _ToolTile(
                    icon: Icons.landscape_rounded,
                    label: context.tr('tool_soil'),
                    onTap: () => widget.onOpenTab?.call(1),
                  ),
                  SizedBox(width: 10.w),
                  _ToolTile(
                    icon: Icons.forum_rounded,
                    label: context.tr('nav_ai_assistant'),
                    onTap: () => widget.onOpenTab?.call(3),
                  ),
                  SizedBox(width: 10.w),
                  _ToolTile(
                    icon: Icons.storefront_rounded,
                    label: context.tr('tool_sell'),
                    onTap: () => _push(Marketplacepage()),
                  ),
                ],
              ),
              SizedBox(height: 28.h),
              _MandiBoard(onAll: () => _push(const Insightscreen())),
              SizedBox(height: 28.h),
              _SectionTitle(
                title: context.tr('my_crops'),
                action: context.tr('view_all'),
                onAction: () => _push(Marketplacepage()),
              ),
              SizedBox(height: 8.h),
              _MyListings(onPost: () => _push(Marketplacepage())),
            ],
          ),
        ),
      ),
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// Header: greeting, season, language and profile
// ─────────────────────────────────────────────────────────────────────────────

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
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                context.tr('salaam'),
                style: TextStyle(fontSize: 15.sp, height: 1.7, color: ZaraiColors.matti),
              ),
              Text(
                name.isEmpty ? context.tr('farmer') : name,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontSize: 28.sp,
                  height: 1.45,
                  fontWeight: FontWeight.w700,
                  letterSpacing: -0.4,
                  color: ZaraiColors.ink,
                ),
              ),
              Text(
                '${context.tr(seasonKey(now))}${_listSep(context)}${_date(context, now)}',
                style: TextStyle(fontSize: 14.sp, height: 1.7, color: ZaraiColors.nehar, fontWeight: FontWeight.w600),
              ),
            ],
          ),
        ),
        _LanguageSwitch(),
        SizedBox(width: 8.w),
        IconButton(
          onPressed: onProfile,
          tooltip: context.tr('nav_profile'),
          style: IconButton.styleFrom(
            backgroundColor: ZaraiColors.surface,
            side: const BorderSide(color: ZaraiColors.rule),
            fixedSize: Size.square(44.w),
          ),
          icon: Icon(Icons.person_rounded, color: ZaraiColors.nehar, size: 22.sp),
        ),
      ],
    );
  }
}

/// Shows the language you can switch to, written in that language.
class _LanguageSwitch extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final urdu = Localizations.localeOf(context).languageCode == 'ur';
    return Material(
      color: ZaraiColors.surface,
      shape: const StadiumBorder(side: BorderSide(color: ZaraiColors.rule)),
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
              color: ZaraiColors.nehar,
            ),
          ),
        ),
      ),
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// Weather: real conditions from the saved Open-Meteo data
// ─────────────────────────────────────────────────────────────────────────────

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
    return _Panel(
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
          Icon(Icons.location_off_outlined, color: ZaraiColors.matti, size: 28.sp),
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
                Icon(Icons.water_drop_rounded, color: ZaraiColors.rain, size: 18.sp),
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

// ─────────────────────────────────────────────────────────────────────────────
// Tools
// ─────────────────────────────────────────────────────────────────────────────

/// Disease scanning gets the wide tile: it is the job most farmers open the
/// app for.
class _ScanTile extends StatelessWidget {
  final VoidCallback onTap;
  const _ScanTile({required this.onTap});

  @override
  Widget build(BuildContext context) {
    return _Panel(
      onTap: onTap,
      child: Padding(
        padding: EdgeInsets.all(14.w),
        child: Row(
          children: [
            Container(
              width: 52.w,
              height: 52.w,
              decoration: const BoxDecoration(color: ZaraiColors.nehar, shape: BoxShape.circle),
              child: Icon(Icons.photo_camera_rounded, color: Colors.white, size: 24.sp),
            ),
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
            Icon(Icons.chevron_right_rounded, color: ZaraiColors.nehar, size: 26.sp),
          ],
        ),
      ),
    );
  }
}

class _ToolTile extends StatelessWidget {
  final IconData icon;
  final String label;
  final VoidCallback onTap;
  const _ToolTile({required this.icon, required this.label, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: _Panel(
        onTap: onTap,
        child: Padding(
          padding: EdgeInsets.fromLTRB(10.w, 14.h, 10.w, 8.h),
          child: Column(
            children: [
              Icon(icon, color: ZaraiColors.nehar, size: 26.sp),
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

// ─────────────────────────────────────────────────────────────────────────────
// Mandi board: rates painted like the board at the grain market
// ─────────────────────────────────────────────────────────────────────────────

final _rupees = NumberFormat.decimalPattern('en');

class _MandiBoard extends ConsumerWidget {
  final VoidCallback onAll;
  const _MandiBoard({required this.onAll});

  static const _onBoard = ZaraiColors.chuna;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final rates = ref.watch(mandiRatesProvider);
    return Material(
      color: ZaraiColors.neharDeep,
      borderRadius: BorderRadius.circular(ZaraiRadius.card),
      clipBehavior: Clip.antiAlias,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: EdgeInsetsDirectional.fromSTEB(18.w, 16.h, 18.w, 6.h),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(context.tr('screen_insights'),
                    style: TextStyle(fontSize: 21.sp, height: 1.55, fontWeight: FontWeight.w700, color: _onBoard)),
                Text(context.tr('board_sub'),
                    style: TextStyle(fontSize: 12.sp, height: 1.7, color: _onBoard.withValues(alpha: 0.65))),
              ],
            ),
          ),
          rates.when(
            loading: () => Padding(
              padding: EdgeInsets.symmetric(vertical: 28.h),
              child: const Center(child: CircularProgressIndicator(strokeWidth: 2, color: ZaraiColors.sarson)),
            ),
            error: (_, __) => _message(
              context,
              context.tr('board_failed'),
              action: TextButton(
                onPressed: () => ref.invalidate(mandiRatesProvider),
                style: TextButton.styleFrom(foregroundColor: ZaraiColors.sarson),
                child: Text(context.tr('retry')),
              ),
            ),
            data: (list) => list.isEmpty
                ? _message(context, context.tr('board_empty'))
                : Column(children: [for (final r in list.take(4)) _row(context, r)]),
          ),
          InkWell(
            onTap: onAll,
            child: Padding(
              padding: EdgeInsetsDirectional.fromSTEB(18.w, 12.h, 12.w, 12.h),
              child: Row(
                children: [
                  Expanded(
                    child: Text(context.tr('board_all'),
                        style: TextStyle(
                            fontSize: 14.sp, height: 1.6, fontWeight: FontWeight.w600, color: ZaraiColors.sarson)),
                  ),
                  Icon(Icons.chevron_right_rounded, color: ZaraiColors.sarson, size: 24.sp),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _message(BuildContext context, String text, {Widget? action}) => Padding(
        padding: EdgeInsets.fromLTRB(18.w, 10.h, 18.w, 4.h),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(text, style: TextStyle(fontSize: 14.sp, height: 1.7, color: _onBoard.withValues(alpha: 0.85))),
            if (action != null) action,
          ],
        ),
      );

  Widget _row(BuildContext context, CropRate r) {
    return Container(
      padding: EdgeInsets.symmetric(horizontal: 18.w, vertical: 10.h),
      decoration: BoxDecoration(
        border: Border(bottom: BorderSide(color: _onBoard.withValues(alpha: 0.14))),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(context.trValue(r.crop),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(fontSize: 19.sp, height: 1.6, fontWeight: FontWeight.w600, color: _onBoard)),
                Text(context.tr('board_count', {'n': '${r.listings}'}),
                    style: TextStyle(fontSize: 12.sp, height: 1.6, color: _onBoard.withValues(alpha: 0.6))),
              ],
            ),
          ),
          Column(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Text(
                _rupees.format(r.avg.round()),
                textDirection: TextDirection.ltr,
                style: ZaraiTextStyles.figure.copyWith(fontSize: 36.sp, color: ZaraiColors.sarson),
              ),
              Text(context.tr('rs'),
                  style: TextStyle(fontSize: 11.sp, height: 1.6, color: _onBoard.withValues(alpha: 0.6))),
            ],
          ),
        ],
      ),
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// My listings
// ─────────────────────────────────────────────────────────────────────────────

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
          : _Panel(
              child: Column(
                children: [
                  for (var i = 0; i < list.length && i < 5; i++) ...[
                    if (i > 0) const Divider(height: 1, indent: 16, endIndent: 16),
                    _ListingRow(listing: list[i]),
                  ],
                ],
              ),
            ),
    );
  }

  Widget _empty(BuildContext context) => _Panel(
        child: Padding(
          padding: EdgeInsets.all(18.w),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(context.tr('home_listings_empty'),
                  style: TextStyle(fontSize: 14.sp, height: 1.7, color: ZaraiColors.ink)),
              SizedBox(height: 12.h),
              FilledButton.icon(
                onPressed: onPost,
                icon: Icon(Icons.add_rounded, size: 20.sp),
                label: Text(context.tr('post_crop')),
                style: FilledButton.styleFrom(minimumSize: Size(0, 48.h)),
              ),
            ],
          ),
        ),
      );
}

class _ListingRow extends StatelessWidget {
  final ListingModel listing;
  const _ListingRow({required this.listing});

  @override
  Widget build(BuildContext context) {
    final l = listing;
    final name = context.trValue(l.cropType);
    final status = l.status.isEmpty ? '' : l.status[0].toUpperCase() + l.status.substring(1);
    return Padding(
      padding: EdgeInsets.all(12.w),
      child: Row(
        children: [
          ClipRRect(
            borderRadius: BorderRadius.circular(ZaraiRadius.small),
            child: SizedBox.square(
              dimension: 56.w,
              child: l.imageUrl != null
                  ? Image.network(l.imageUrl!, fit: BoxFit.cover, errorBuilder: (_, __, ___) => _fallback())
                  : _fallback(),
            ),
          ),
          SizedBox(width: 12.w),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(l.variety == null ? name : '$name (${l.variety})',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(fontSize: 16.sp, height: 1.6, fontWeight: FontWeight.w700)),
                Text(
                  [
                    context.tr('qty_maunds', {'qty': l.quantityMaund.toStringAsFixed(0)}),
                    context.trValue(l.qualityGrade),
                    if (l.status != 'active') context.trValue(status),
                  ].join(_listSep(context)),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(fontSize: 12.sp, height: 1.6, color: ZaraiColors.matti),
                ),
              ],
            ),
          ),
          SizedBox(width: 8.w),
          Column(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Text(
                _rupees.format(l.unitPricePkr.round()),
                textDirection: TextDirection.ltr,
                style: ZaraiTextStyles.figure.copyWith(fontSize: 24.sp, color: ZaraiColors.nehar),
              ),
              Text(context.tr('rs'), style: TextStyle(fontSize: 11.sp, height: 1.6, color: ZaraiColors.matti)),
            ],
          ),
        ],
      ),
    );
  }

  Widget _fallback() => ColoredBox(
        color: ZaraiColors.neharSoft,
        child: Icon(Icons.grass_rounded, color: ZaraiColors.nehar, size: 26.sp),
      );
}

// ─────────────────────────────────────────────────────────────────────────────
// Shared pieces
// ─────────────────────────────────────────────────────────────────────────────

class _SectionTitle extends StatelessWidget {
  final String title, action;
  final VoidCallback onAction;
  const _SectionTitle({required this.title, required this.action, required this.onAction});

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Expanded(
          child: Text(title, style: TextStyle(fontSize: 21.sp, height: 1.55, fontWeight: FontWeight.w700)),
        ),
        TextButton(onPressed: onAction, child: Text(action)),
      ],
    );
  }
}

/// Urdu lists use the Arabic comma.
String _listSep(BuildContext context) =>
    Directionality.of(context) == TextDirection.rtl ? '، ' : ', ';

/// A flat panel on the limewash page: hairline border, nearly square corners.
class _Panel extends StatelessWidget {
  final Widget child;
  final VoidCallback? onTap;
  const _Panel({required this.child, this.onTap});

  @override
  Widget build(BuildContext context) {
    return Material(
      color: ZaraiColors.surface,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(ZaraiRadius.card),
        side: const BorderSide(color: ZaraiColors.rule),
      ),
      clipBehavior: Clip.antiAlias,
      child: onTap == null ? child : InkWell(onTap: onTap, child: child),
    );
  }
}
