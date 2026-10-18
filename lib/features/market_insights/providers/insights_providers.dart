import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../models/insight_models.dart';
import '../services/insights_service.dart';

/// Crops AMIS reports, for the crop picker.
final commoditiesProvider = FutureProvider.autoDispose<List<Commodity>>((ref) => InsightsService.commodities());

typedef TrendKey = ({String crop, String? district, PricePeriod period});

final priceTrendProvider = FutureProvider.autoDispose.family<PriceTrend, TrendKey>(
  (ref, k) => InsightsService.trend(k.crop, district: k.district, period: k.period),
);

/// [regions] comma-joined so the key compares by value.
typedef CompareKey = ({String crop, String regions, PricePeriod period});

final priceCompareProvider = FutureProvider.autoDispose.family<PriceCompare, CompareKey>(
  (ref, k) => InsightsService.compare(k.crop, k.regions.split(','), period: k.period),
);

final districtsProvider = FutureProvider.autoDispose.family<List<String>, String>(
  (ref, crop) => InsightsService.districts(crop),
);

/// null crop = all listings.
final demandMapProvider = FutureProvider.autoDispose.family<DemandMap, String?>(
  (ref, crop) => InsightsService.demandMap(crop: crop),
);

/// null = no forecast yet for this crop (fewer than 30 days of prices).
final forecastProvider = FutureProvider.autoDispose.family<PriceForecast?, String>(
  (ref, crop) => InsightsService.forecast(crop),
);

final adviceProvider = FutureProvider.autoDispose.family<MarketAdvice?, String>(
  (ref, crop) => InsightsService.advice(crop),
);

final riskProvider = FutureProvider.autoDispose.family<RiskReport, String>(
  (ref, crop) => InsightsService.risk(crop),
);

/// Reloads everything the Market Insights screen shows (pull to refresh).
void refreshInsights(void Function(ProviderOrFamily) invalidate) {
  invalidate(commoditiesProvider);
  invalidate(priceTrendProvider);
  invalidate(priceCompareProvider);
  invalidate(districtsProvider);
  invalidate(demandMapProvider);
  invalidate(forecastProvider);
  invalidate(adviceProvider);
  invalidate(riskProvider);
}

/// The AMIS crop for a crop named the app's way (listing crop or voice
/// parser: 'wheat', 'Rice'), or null when AMIS has no such crop.
String? amisCropFor(String crop) {
  final c = crop.trim().toLowerCase();
  const aliases = {'rice': 'Rice Basmati', 'paddy': 'Paddy Basmati', 'corn': 'Maize', 'chickpea': 'Gram', 'lentil': 'Masoor', 'mustard': 'Canola'};
  if (aliases[c] case final String a) return a;
  for (final k in amisCrops) {
    if (k.toLowerCase() == c) return k;
  }
  return null;
}

/// `crop_type` values `GET /commodities` returns (docs §16); used until the
/// list loads and for voice.
const amisCrops = [
  'Wheat', 'Rice Basmati', 'Rice IRRI', 'Paddy Basmati', 'Paddy IRRI', 'Cotton', 'Maize', 'Sugar',
  'Potato', 'Onion', 'Tomato', 'Gram', 'Moong', 'Mash', 'Masoor', 'Canola',
];
