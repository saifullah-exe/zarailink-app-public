import 'dart:io';

import 'package:intl/intl.dart' show DateFormat;
import 'package:path_provider/path_provider.dart';

import '../../../core/services/api_service.dart';
import '../models/insight_models.dart';

/// Market Insights & Forecasting endpoints (`/api/v1/market-insights`).
/// Any logged-in user; the backend caches reads for up to 6 h.
class InsightsService {
  InsightsService._();

  static final _api = ApiClient.instance;
  static const _base = '/api/v1/market-insights';
  static final _day = DateFormat('yyyy-MM-dd');

  static String _q(String path, Map<String, Object?> params) {
    final q = <String, String>{
      for (final e in params.entries)
        if (e.value != null && e.value.toString().isNotEmpty) e.key: e.value.toString(),
    };
    return q.isEmpty ? '$_base$path' : '$_base$path?${Uri(queryParameters: q).query}';
  }

  static Map<String, dynamic> _map(dynamic json) => json as Map<String, dynamic>;

  /// `null` when the API answers 404: an unknown crop, or no forecast yet
  /// (fewer than 30 days of prices).
  static Future<T?> _or404<T>(Future<T> Function() call) async {
    try {
      return await call();
    } on ApiException catch (e) {
      if (e.statusCode == 404) return null;
      rethrow;
    }
  }

  static Future<List<Commodity>> commodities() async => [
        for (final c in (await _api.get(_q('/commodities', {})) as List? ?? const []))
          if (c is Map<String, dynamic>) Commodity.fromJson(c),
      ];

  /// [district] null = all of Punjab.
  static Future<PriceTrend> trend(String crop, {String? district, PricePeriod period = PricePeriod.week}) async =>
      PriceTrend.fromJson(_map(await _api.get(_q('/prices/trend', {
        'crop_type': crop,
        'district': district,
        'period': period.api,
      }))));

  /// 1–3 districts side by side (SDS FR6.3).
  static Future<PriceCompare> compare(String crop, List<String> regions, {PricePeriod period = PricePeriod.month}) async =>
      PriceCompare.fromJson(_map(await _api.get(_q('/prices/compare', {
        'crop_type': crop,
        'regions': regions.take(3).join(','),
        'period': period.api,
      }))));

  /// Active ZaraiLink listings per crop: `{crop_type, active_listings, avg_price, min_price, max_price}`.
  static Future<List<Map<String, dynamic>>> listingSummary() async => [
        for (final r in (await _api.get(_q('/listings/summary', {})) as List? ?? const []))
          if (r is Map<String, dynamic>) r,
      ];

  /// [crop] matches listing crops by substring; null = every crop.
  static Future<DemandMap> demandMap({String? crop}) async =>
      DemandMap.fromJson(_map(await _api.get(_q('/demand-map', {'crop_type': crop}))));

  static Future<PriceForecast?> forecast(String crop) =>
      _or404(() async => PriceForecast.fromJson(_map(await _api.get(_q('/forecast', {'crop_type': crop})))));

  static Future<MarketAdvice?> advice(String crop) =>
      _or404(() async => MarketAdvice.fromJson(_map(await _api.get(_q('/recommendation', {'crop_type': crop})))));

  static Future<RiskReport> risk(String crop) async =>
      RiskReport.fromJson(_map(await _api.get(_q('/risk', {'crop_type': crop}))));

  /// The CSV report text (SDS FR6.4): price rows per day × district, then
  /// listing and demand rows. [crops] empty = all crops; at most 366 days.
  static Future<String> reportCsv({List<String> crops = const [], DateTime? from, DateTime? to}) => _api.getText(
        _q('/report.csv', {
          'crop_types': crops.join(','),
          'from': from == null ? null : _day.format(from),
          'to': to == null ? null : _day.format(to),
        }),
      );

  /// Downloads the report into the app's temp folder, ready to share or save.
  static Future<File> downloadReport({List<String> crops = const [], required DateTime from, required DateTime to}) async {
    final csv = await reportCsv(crops: crops, from: from, to: to);
    final dir = await getTemporaryDirectory();
    final file = File('${dir.path}/zarailink_market_report_${_day.format(from)}_${_day.format(to)}.csv');
    // A BOM so Excel opens the Urdu/English text as UTF-8.
    return file.writeAsString('\uFEFF$csv', flush: true);
  }

  /// Districts with prices for [crop] in the last [days] days, for the
  /// region pickers (the API has no district list).
  static Future<List<String>> districts(String crop, {int days = 14}) async {
    final to = DateTime.now();
    return districtsFromCsv(await reportCsv(crops: [crop], from: to.subtract(Duration(days: days)), to: to));
  }
}
