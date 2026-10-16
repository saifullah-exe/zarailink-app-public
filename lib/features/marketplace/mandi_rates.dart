import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'models/negotiation_models.dart';
import 'services/listing_services.dart';

/// Asking-price summary for one crop across active ZaraiLink listings
/// (SDS Module 6 FE-1, first step: from our own listings, not official mandi data).
class CropRate {
  final String crop; // as listed, e.g. 'Wheat'
  final double avg, min, max, availableMaund;
  final int listings;
  const CropRate(this.crop, this.avg, this.min, this.max, this.availableMaund, this.listings);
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

// ponytail: first 100 active listings (API max per page); page through when listings outgrow it
final mandiRatesProvider = FutureProvider.autoDispose<List<CropRate>>(
  (ref) async => computeRates((await ListingService.browseListings(limit: 100)).items),
);
