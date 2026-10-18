import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../market_insights/services/insights_service.dart';
import 'models/json_num.dart';
import 'models/negotiation_models.dart';

/// Asking-price summary for one crop across active ZaraiLink listings
/// (SDS Module 6 FR6.5; official AMIS mandi prices are in market_insights/).
class CropRate {
  final String crop; // as listed, e.g. 'Wheat'
  final double avg, min, max;
  final double? availableMaund; // not in the API summary
  final int listings;
  const CropRate(this.crop, this.avg, this.min, this.max, this.availableMaund, this.listings);

  /// A row of `GET /market-insights/listings/summary`.
  static CropRate? fromSummary(Map<String, dynamic> j) {
    final crop = (j['crop_type'] ?? '').toString().trim();
    final avg = numOrNull(j['avg_price']);
    if (crop.isEmpty || avg == null || avg <= 0) return null;
    return CropRate(crop, avg, numOr(j['min_price'], avg), numOr(j['max_price'], avg), null, numOr(j['active_listings']).round());
  }
}

/// Groups listings by crop (case-insensitive), most-listed crops first.
List<CropRate> computeRates(List<MarketListing> listings) {
  final byCrop = <String, List<MarketListing>>{};
  for (final l in listings) {
    if (l.unitPricePkr <= 0) continue;
    byCrop.putIfAbsent(l.cropType.trim().toLowerCase(), () => []).add(l);
  }
  final rates = [
    for (final group in byCrop.values)
      CropRate(
        group.first.cropType.trim(),
        group.map((l) => l.unitPricePkr).reduce((a, b) => a + b) / group.length,
        group.map((l) => l.unitPricePkr).reduce((a, b) => a < b ? a : b),
        group.map((l) => l.unitPricePkr).reduce((a, b) => a > b ? a : b),
        group.map((l) => l.quantityAvailableMaund).reduce((a, b) => a + b),
        group.length,
      ),
  ];
  return rates..sort((a, b) => b.listings.compareTo(a.listings));
}

/// Rate for a crop named the way the voice parser names it ('wheat'), or null.
CropRate? rateFor(List<CropRate> rates, String crop) {
  final c = crop.toLowerCase();
  for (final r in rates) {
    if (r.crop.toLowerCase() == c) return r;
  }
  return null;
}

/// Every active listing, summed by the backend. Any role can read it
/// (`/market/listings` is buyer-only, so farmer-only accounts got a 403).
final mandiRatesProvider = FutureProvider.autoDispose<List<CropRate>>((ref) async {
  final rates = [for (final r in await InsightsService.listingSummary()) ?CropRate.fromSummary(r)];
  return rates..sort((a, b) => b.listings.compareTo(a.listings));
});
