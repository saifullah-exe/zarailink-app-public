import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:intl/intl.dart' show DateFormat;

import '../../../core/l10n/app_strings.dart';
import '../../../shared/widgets/widgets.dart';
import '../../market_insights/providers/monthly_price_provider.dart';
import '../../market_insights/widgets/insight_common.dart' show dayText;
import 'market_widgets.dart' show rs;

/// "October" in the app language.
String _monthText(BuildContext context, DateTime d) {
  final lang = Localizations.localeOf(context).languageCode;
  try {
    return DateFormat.MMMM(lang).format(d);
  } catch (_) {
    return DateFormat.MMMM().format(d);
  }
}

/// Whole percent, always positive: 12.4 -> "12".
String _pct(double p) => p.abs().round().toString();

/// Within ±2% counts as "about the market price".
const _sameBand = 2.0;

/// "Market price (this month)" or, with no prices yet this month,
/// "Market price (12 Sep – 11 Oct)".
String _marketLabel(BuildContext context, MonthlyMarketPrice m) => m.thisMonth
    ? context.tr('mp_market_this_month')
    : context.tr('mp_market_recent', {'from': dayText(context, m.from), 'to': dayText(context, m.to)});

/// Farmer side, above the asking-price field: this month's average mandi
/// price for [crop] in the listing's unit (per maund), then how the typed
/// [price] compares. Renders nothing until a crop is picked; never blocks
/// the form.
class MarketPriceHint extends ConsumerWidget {
  final String crop;
  final TextEditingController price;
  const MarketPriceHint({super.key, required this.crop, required this.price});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    if (crop.trim().isEmpty) return const SizedBox.shrink();
    final async = ref.watch(monthlyMarketPriceProvider(crop));
    return async.when(
      loading: () => _Quiet(text: context.tr('mp_loading'), loading: true),
      error: (_, _) => _Quiet(text: context.tr('mp_unavailable')),
      data: (m) => m == null ? _Quiet(text: context.tr('mp_no_data')) : _hint(context, m),
    );
  }

  Widget _hint(BuildContext context, MonthlyMarketPrice m) {
    final period = m.thisMonth
        ? context.tr('mp_avg_this_month', {'month': _monthText(context, m.to)})
        : context.tr('mp_avg_recent', {'from': dayText(context, m.from), 'to': dayText(context, m.to)});
    return Container(
      padding: EdgeInsets.all(12.w),
      decoration: BoxDecoration(
        color: ZaraiColors.selectedTint,
        borderRadius: BorderRadius.circular(ZaraiRadius.card),
        border: Border.all(color: ZaraiColors.neharSoft),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const ZIconDisc(icon: ZIcons.chart, color: ZaraiColors.nehar, size: 34),
          Gap(10.w),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(period, style: ZType.caption.copyWith(color: ZaraiColors.ink)),
                Gap(2.h),
                Text(
                  context.tr('price_per_maund', {'price': rs(m.perMaund)}),
                  style: ZType.h3.copyWith(color: ZaraiColors.neharDeep),
                ),
                Gap(2.h),
                Text(context.tr('mp_enter_price'), style: ZType.bodySm.copyWith(fontWeight: FontWeight.w600)),
                ListenableBuilder(
                  listenable: price,
                  builder: (context, _) {
                    final p = double.tryParse(price.text.trim()) ?? 0;
                    if (p <= 0) return const SizedBox.shrink();
                    final d = m.diffPct(p);
                    final (key, tone, icon) = d.abs() < _sameBand
                        ? ('mp_you_same', ZTone.good, ZIcons.ok)
                        : d > 0
                            ? ('mp_you_above', ZTone.warn, ZIcons.trendUp)
                            : ('mp_you_below', ZTone.info, ZIcons.trendDown);
                    return Padding(
                      padding: EdgeInsets.only(top: 8.h),
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Icon(icon, size: 16.sp, color: tone.ink),
                          Gap(6.w),
                          Expanded(
                            child: Text(
                              context.tr(key, {'pct': _pct(d)}),
                              style: ZType.bodySm.copyWith(color: tone.ink, fontWeight: FontWeight.w600),
                            ),
                          ),
                        ],
                      ),
                    );
                  },
                ),
                Gap(6.h),
                Text(context.tr('mp_based_on', {'crop': context.trValue(m.amisCrop)}), style: ZType.caption),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// Buyer side: this month's mandi price next to the farmer's asking price
/// (both per maund) and how far apart they are, so the buyer can negotiate.
/// Renders nothing when there is no market price for [crop].
///
/// [compact] = one banner (for the bid screen and the offer sheet).
/// [margin] is applied only when something is shown.
class MarketPriceCompare extends ConsumerWidget {
  final String crop;
  final double askingPerMaund;
  final bool compact;
  final EdgeInsetsGeometry margin;
  const MarketPriceCompare({
    super.key,
    required this.crop,
    required this.askingPerMaund,
    this.compact = false,
    this.margin = EdgeInsets.zero,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    if (crop.trim().isEmpty || askingPerMaund <= 0) return const SizedBox.shrink();
    final m = ref.watch(monthlyMarketPriceProvider(crop)).valueOrNull;
    if (m == null) return const SizedBox.shrink();

    final d = m.diffPct(askingPerMaund);
    final (key, tone, icon) = d.abs() < _sameBand
        ? ('mp_ask_same', ZTone.good, ZIcons.ok)
        : d > 0
            ? ('mp_ask_above', ZTone.warn, ZIcons.trendUp)
            : ('mp_ask_below', ZTone.info, ZIcons.trendDown);
    final verdict = context.tr(key, {'pct': _pct(d)});

    if (compact) {
      final line = context.tr('mp_compact_line', {
        'market': _marketLabel(context, m),
        'price': rs(m.perMaund),
        'ask': rs(askingPerMaund),
      });
      return Padding(
        padding: margin,
        child: ZBanner(tone: tone, icon: ZIcons.chart, message: '$line\n$verdict'),
      );
    }

    Widget figure(String label, double value, Color color) => Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(label, style: ZType.caption),
            Gap(4.h),
            ZFigure(value: rs(value), unit: context.tr('per_maund_short'), size: 24, color: color),
          ],
        );

    return Padding(
      padding: margin,
      child: ZPanel(
        padding: EdgeInsets.all(14.w),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                const ZIconDisc(icon: ZIcons.chart, color: ZaraiColors.nehar, size: 32),
                Gap(10.w),
                Expanded(child: Text(context.tr('mp_check_title'), style: ZType.h3)),
              ],
            ),
            Gap(12.h),
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(child: figure(_marketLabel(context, m), m.perMaund, ZaraiColors.ink)),
                Gap(12.w),
                Expanded(child: figure(context.tr('mp_farmer_asks'), askingPerMaund, ZaraiColors.nehar)),
              ],
            ),
            Gap(12.h),
            ZBanner(tone: tone, icon: icon, message: verdict),
            Gap(8.h),
            Text(context.tr('mp_based_on', {'crop': context.trValue(m.amisCrop)}), style: ZType.caption),
          ],
        ),
      ),
    );
  }
}

/// A subtle one-line note: loading, or no market price for this crop.
class _Quiet extends StatelessWidget {
  final String text;
  final bool loading;
  const _Quiet({required this.text, this.loading = false});

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        if (loading)
          const ZDots(color: ZaraiColors.nehar, size: 6)
        else
          Icon(ZIcons.info, size: 14.sp, color: ZaraiColors.matti),
        Gap(8.w),
        Expanded(child: Text(text, style: ZType.caption)),
      ],
    );
  }
}
