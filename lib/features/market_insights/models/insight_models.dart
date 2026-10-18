import '../../marketplace/models/json_num.dart';

/// Market Insights & Forecasting (SDS Modules 6 + 7), `/api/v1/market-insights`.
/// Prices are daily AMIS.pk mandi prices in PKR per maund; a region's price
/// for a day is the median of its reporting markets.

DateTime? _date(dynamic v) => v is String && v.isNotEmpty ? DateTime.tryParse(v) : null;
int _int(dynamic v) => numOr(v).round();
List<Map<String, dynamic>> _maps(dynamic v) => [
      if (v is List)
        for (final e in v)
          if (e is Map<String, dynamic>) e,
    ];

/// One crop AMIS reports (`GET /commodities`), e.g. 'Wheat', 'Rice Basmati'.
class Commodity {
  final String cropType;
  final String amisName;
  final DateTime? latestDataDate;
  const Commodity(this.cropType, {this.amisName = '', this.latestDataDate});

  factory Commodity.fromJson(Map<String, dynamic> j) => Commodity(
        (j['crop_type'] ?? '').toString(),
        amisName: (j['amis_name'] ?? '').toString(),
        latestDataDate: _date(j['latest_data_date']),
      );
}

/// Periods the trend and compare endpoints accept.
enum PricePeriod {
  day('24h'),
  week('7d'),
  month('30d');

  final String api;
  const PricePeriod(this.api);
}

class PricePoint {
  final DateTime date;
  final double median, min, max;
  final int markets;
  const PricePoint(this.date, this.median, {double? min, double? max, this.markets = 0})
      : min = min ?? median,
        max = max ?? median;

  static PricePoint? fromJson(Map<String, dynamic> j) {
    final d = _date(j['date']);
    final m = numOrNull(j['median_price']);
    if (d == null || m == null) return null;
    return PricePoint(d, m, min: numOrNull(j['min_price']), max: numOrNull(j['max_price']), markets: _int(j['markets']));
  }
}

/// `GET /prices/trend`: the chart window ends at [dataAsOf], not today.
class PriceTrend {
  final String cropType, region, period, unit;
  final DateTime? dataAsOf;
  final bool isStale;
  final double? changePct;
  final List<PricePoint> points;
  const PriceTrend({
    required this.cropType,
    this.region = 'Punjab',
    this.period = '7d',
    this.unit = 'PKR/maund',
    this.dataAsOf,
    this.isStale = false,
    this.changePct,
    this.points = const [],
  });

  factory PriceTrend.fromJson(Map<String, dynamic> j) => PriceTrend(
        cropType: (j['crop_type'] ?? '').toString(),
        region: (j['region'] ?? 'Punjab').toString(),
        period: (j['period'] ?? '7d').toString(),
        unit: (j['unit'] ?? 'PKR/maund').toString(),
        dataAsOf: _date(j['data_as_of']),
        isStale: j['is_stale'] == true,
        changePct: numOrNull(j['change_pct']),
        points: [for (final p in _maps(j['points'])) ?PricePoint.fromJson(p)]..sort((a, b) => a.date.compareTo(b.date)),
      );

  PricePoint? get latest => points.isEmpty ? null : points.last;
}

/// One region in `GET /prices/compare`. [median] is null when there were
/// fewer than 5 prices (show "Insufficient Data", SDS FR6.3).
class RegionPrice {
  final String region;
  final int dataPoints;
  final bool insufficient;
  final double? median;
  const RegionPrice(this.region, {this.dataPoints = 0, this.insufficient = false, this.median});

  factory RegionPrice.fromJson(Map<String, dynamic> j) {
    final median = numOrNull(j['median_price']);
    return RegionPrice(
      (j['region'] ?? '').toString(),
      dataPoints: _int(j['data_points']),
      insufficient: j['insufficient_data'] == true || median == null,
      median: median,
    );
  }
}

class PriceCompare {
  final String cropType, period;
  final DateTime? dataAsOf;
  final List<RegionPrice> regions;
  const PriceCompare({required this.cropType, this.period = '30d', this.dataAsOf, this.regions = const []});

  factory PriceCompare.fromJson(Map<String, dynamic> j) => PriceCompare(
        cropType: (j['crop_type'] ?? '').toString(),
        period: (j['period'] ?? '30d').toString(),
        dataAsOf: _date(j['data_as_of']),
        regions: [for (final r in _maps(j['regions'])) RegionPrice.fromJson(r)],
      );
}

/// Supply / demand level of a district → green / amber / red (SDS FR6.2).
enum DemandLevel { low, moderate, high }

DemandLevel demandLevelOf(dynamic v) => switch (v?.toString().toLowerCase()) {
      'high' => DemandLevel.high,
      'moderate' || 'medium' => DemandLevel.moderate,
      _ => DemandLevel.low,
    };

/// One district on the demand map: [listings] = active listings by farmers
/// there (supply), [demand] = open negotiations on them. Districts with
/// fewer than 5 listings arrive merged as "Other" (privacy rule).
class DemandRegion {
  final String district;
  final int listings, demand;
  final DemandLevel level;
  const DemandRegion(this.district, {this.listings = 0, this.demand = 0, this.level = DemandLevel.low});

  factory DemandRegion.fromJson(Map<String, dynamic> j) => DemandRegion(
        (j['district'] ?? '').toString(),
        listings: _int(j['listings']),
        demand: _int(j['demand']),
        level: demandLevelOf(j['level']),
      );

  bool get isOther => district.trim().toLowerCase() == 'other';
}

class DemandMap {
  final String? cropType;
  final DateTime? generatedAt;
  final List<DemandRegion> regions;
  const DemandMap({this.cropType, this.generatedAt, this.regions = const []});

  factory DemandMap.fromJson(Map<String, dynamic> j) => DemandMap(
        cropType: j['crop_type']?.toString(),
        generatedAt: _date(j['generated_at']),
        regions: [for (final r in _maps(j['regions'])) DemandRegion.fromJson(r)]
          ..sort((a, b) => b.demand != a.demand ? b.demand.compareTo(a.demand) : b.listings.compareTo(a.listings)),
      );
}

/// One forecast day: [mean] with its [low]–[high] confidence interval.
class ForecastPoint {
  final DateTime date;
  final double mean, low, high;
  const ForecastPoint(this.date, this.mean, {double? low, double? high})
      : low = low ?? mean,
        high = high ?? mean;

  static ForecastPoint? fromJson(dynamic v) {
    if (v is! Map<String, dynamic>) return null;
    final d = _date(v['date']);
    final m = numOrNull(v['mean']);
    if (d == null || m == null) return null;
    return ForecastPoint(d, m, low: numOrNull(v['low']), high: numOrNull(v['high']));
  }
}

/// `GET /forecast`: 30 daily points after [basedOnDataUntil], Punjab level.
class PriceForecast {
  final String cropType, region, modelVersion;
  final double confidence; // 0.8 = 80% interval
  final DateTime? generatedAt, basedOnDataUntil;
  final double? currentPrice;
  final List<ForecastPoint> points;
  final ForecastPoint? nextWeek, nextMonth;
  final bool isStale;
  final String? warning;
  const PriceForecast({
    required this.cropType,
    this.region = 'Punjab',
    this.modelVersion = '',
    this.confidence = 0.8,
    this.generatedAt,
    this.basedOnDataUntil,
    this.currentPrice,
    this.points = const [],
    this.nextWeek,
    this.nextMonth,
    this.isStale = false,
    this.warning,
  });

  factory PriceForecast.fromJson(Map<String, dynamic> j) {
    final points = [for (final p in _maps(j['points'])) ?ForecastPoint.fromJson(p)]
      ..sort((a, b) => a.date.compareTo(b.date));
    // next_week / next_month are points 7 and 30; fall back to the list.
    ForecastPoint? at(int day) => points.length >= day ? points[day - 1] : (points.isEmpty ? null : points.last);
    final warning = (j['warning'] ?? '').toString().trim();
    return PriceForecast(
      cropType: (j['crop_type'] ?? '').toString(),
      region: (j['region'] ?? 'Punjab').toString(),
      modelVersion: (j['model_version'] ?? '').toString(),
      confidence: numOr(j['confidence'], 0.8),
      generatedAt: _date(j['generated_at']),
      basedOnDataUntil: _date(j['based_on_data_until']),
      currentPrice: numOrNull(j['current_price']),
      points: points,
      nextWeek: ForecastPoint.fromJson(j['next_week']) ?? at(7),
      nextMonth: ForecastPoint.fromJson(j['next_month']) ?? at(30),
      isStale: j['is_stale'] == true,
      warning: warning.isEmpty ? null : warning,
    );
  }
}

/// Farmer side: hold (prices should rise) / sell now (should fall) / neutral.
enum SellerSignal { hold, sellNow, neutral }

/// Buyer side: buy now (prices should rise) / wait (should fall) / neutral.
enum BuyerSignal { buyNow, wait, neutral }

/// `GET /recommendation` (SDS FR7.2). Signals flip when the 7-day forecast
/// moves more than ±3%.
class MarketAdvice {
  final String cropType;
  final SellerSignal sellerSignal;
  final BuyerSignal buyerSignal;
  final double? changePct7d, currentPrice, predictedPrice7d;
  final String rationale;
  final DateTime? dataFrom, dataTo, generatedAt;
  final bool isStale;
  final String? warning;
  const MarketAdvice({
    required this.cropType,
    this.sellerSignal = SellerSignal.neutral,
    this.buyerSignal = BuyerSignal.neutral,
    this.changePct7d,
    this.currentPrice,
    this.predictedPrice7d,
    this.rationale = '',
    this.dataFrom,
    this.dataTo,
    this.generatedAt,
    this.isStale = false,
    this.warning,
  });

  factory MarketAdvice.fromJson(Map<String, dynamic> j) {
    final period = j['data_period'] is Map<String, dynamic> ? j['data_period'] as Map<String, dynamic> : const {};
    final warning = (j['warning'] ?? '').toString().trim();
    return MarketAdvice(
      cropType: (j['crop_type'] ?? '').toString(),
      sellerSignal: switch (j['seller_signal']) {
        'hold' => SellerSignal.hold,
        'sell_now' => SellerSignal.sellNow,
        _ => SellerSignal.neutral,
      },
      buyerSignal: switch (j['buyer_signal']) {
        'buy_now' => BuyerSignal.buyNow,
        'wait' => BuyerSignal.wait,
        _ => BuyerSignal.neutral,
      },
      changePct7d: numOrNull(j['predicted_change_pct_7d']),
      currentPrice: numOrNull(j['current_price']),
      predictedPrice7d: numOrNull(j['predicted_price_7d']),
      rationale: (j['rationale'] ?? '').toString(),
      dataFrom: _date(period['from']),
      dataTo: _date(period['to']),
      generatedAt: _date(j['generated_at']),
      isStale: j['is_stale'] == true,
      warning: warning.isEmpty ? null : warning,
    );
  }
}

/// Low (<10% 30-day volatility), medium (10–25%), high (>25%) (SDS FR7.4).
enum RiskLevel { low, medium, high }

/// `GET /risk`. With fewer than 30 days of prices [insufficient] is true and
/// [message] says so instead of a level.
class RiskReport {
  final String cropType, region;
  final int dataPoints;
  final bool insufficient;
  final RiskLevel? level;
  final double? volatilityPct;
  final List<String> factors;
  final String? message;
  const RiskReport({
    required this.cropType,
    this.region = 'Punjab',
    this.dataPoints = 0,
    this.insufficient = false,
    this.level,
    this.volatilityPct,
    this.factors = const [],
    this.message,
  });

  factory RiskReport.fromJson(Map<String, dynamic> j) {
    final level = switch (j['risk_level']?.toString().toLowerCase()) {
      'low' => RiskLevel.low,
      'medium' || 'moderate' => RiskLevel.medium,
      'high' => RiskLevel.high,
      _ => null,
    };
    return RiskReport(
      cropType: (j['crop_type'] ?? '').toString(),
      region: (j['region'] ?? 'Punjab').toString(),
      dataPoints: _int(j['data_points']),
      insufficient: j['insufficient_data'] == true || level == null,
      level: level,
      volatilityPct: numOrNull(j['volatility_pct']),
      factors: [
        if (j['factors'] is List)
          for (final f in j['factors'] as List)
            if (_factorText(f) case final String t when t.isNotEmpty) t,
      ],
      message: j['message']?.toString().trim(),
    );
  }

  /// A factor is a sentence, or an object such as {name, detail}.
  static String? _factorText(dynamic f) => switch (f) {
        String s => s.trim(),
        Map m => (m['description'] ?? m['detail'] ?? m['label'] ?? m['name'] ?? m.values.join(': ')).toString().trim(),
        _ => null,
      };
}

/// Districts that reported prices for a crop, read from the CSV report's
/// `price` rows (the API has no district list). Most-reported first.
List<String> districtsFromCsv(String csv) {
  final counts = <String, int>{};
  final lines = csv.split(RegExp(r'\r?\n'));
  if (lines.isEmpty) return const [];
  final header = lines.first.split(',').map((h) => h.trim()).toList();
  final section = header.indexOf('section'), region = header.indexOf('region');
  if (section < 0 || region < 0) return const [];
  for (final line in lines.skip(1)) {
    final cells = line.split(',');
    if (cells.length <= region || cells[section].trim() != 'price') continue;
    final r = cells[region].trim().replaceAll('"', '');
    if (r.isEmpty || r.toLowerCase() == 'punjab') continue;
    counts[r] = (counts[r] ?? 0) + 1;
  }
  return counts.keys.toList()..sort((a, b) => counts[b]!.compareTo(counts[a]!));
}
