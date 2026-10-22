import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../models/insight_models.dart';
import 'insights_providers.dart';

/// Average Punjab mandi price of a crop for the current month, always in
/// PKR per maund (40 kg), the unit listing prices use. Shown to farmers
/// while pricing a listing and to buyers next to the asking price.
class MonthlyMarketPrice {
  /// The AMIS crop the price is for, e.g. 'Rice Basmati' for a 'Rice' listing.
  final String amisCrop;
  final String region; // 'Punjab'
  final double perMaund;

  /// First and last day averaged.
  final DateTime from, to;

  /// Days with prices that went into the average.
  final int days;

  /// false = no prices yet this month, so [perMaund] is the average of the
  /// latest 30 days of data ([from]–[to]) instead.
  final bool thisMonth;

  const MonthlyMarketPrice({
    required this.amisCrop,
    required this.perMaund,
    required this.from,
    required this.to,
    required this.days,
    required this.thisMonth,
    this.region = 'Punjab',
  });

  /// How far [pricePerMaund] is from the market: 12.0 = 12% above, -5.0 = 5% below.
  double diffPct(double pricePerMaund) => (pricePerMaund - perMaund) / perMaund * 100;

  /// Average of the daily Punjab medians in [now]'s month, or of the whole
  /// 30-day window when this month has no prices. null when there are no
  /// prices or the unit can't be converted to per maund.
  static MonthlyMarketPrice? fromTrend(PriceTrend t, {required String amisCrop, required DateTime now}) {
    final factor = perMaundFactor(t.unit);
    if (factor == null) return null;
    final points = t.points.where((p) => p.median > 0).toList(); // sorted by date
    if (points.isEmpty) return null;
    final month = points.where((p) => p.date.year == now.year && p.date.month == now.month).toList();
    final used = month.isNotEmpty ? month : points;
    final avg = used.map((p) => p.median).reduce((a, b) => a + b) / used.length;
    return MonthlyMarketPrice(
      amisCrop: amisCrop,
      region: t.region,
      perMaund: avg * factor,
      from: used.first.date,
      to: used.last.date,
      days: used.length,
      thisMonth: month.isNotEmpty,
    );
  }
}

/// Multiplier from a price unit such as 'PKR/maund' or 'PKR/kg' to PKR per
/// maund (40 kg), or null for a unit we can't convert (better no hint than
/// a wrong one). The API documents 'PKR/maund'; the rest is defensive.
double? perMaundFactor(String unit) {
  final u = unit.toLowerCase().replaceAll(' ', '');
  if (u.isEmpty || u.contains('maund') || u.contains('/40kg') || u.contains('/mann')) return 1;
  if (u.contains('tonne') || u.contains('/ton') || u.contains('1000kg')) return 40 / 1000;
  if (u.contains('100kg') || u.contains('quintal')) return 40 / 100;
  if (u.endsWith('/kg') || u == 'kg') return 40;
  return null;
}

/// [crop] is a listing crop ('Wheat', 'Rice'). null = AMIS has no such crop
/// or no prices for it. Shares the Market Insights 30-day trend cache.
final monthlyMarketPriceProvider = FutureProvider.autoDispose.family<MonthlyMarketPrice?, String>((ref, crop) async {
  final amis = amisCropFor(crop);
  if (amis == null) return null;
  final trend = await ref.watch(priceTrendProvider((crop: amis, district: null, period: PricePeriod.month)).future);
  return MonthlyMarketPrice.fromTrend(trend, amisCrop: amis, now: DateTime.now());
});
