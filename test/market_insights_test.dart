import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:zarailink_app/core/l10n/app_strings.dart';
import 'package:zarailink_app/core/services/api_service.dart' show ApiException;
import 'package:zarailink_app/features/market_insights/district_coords.dart';
import 'package:zarailink_app/features/market_insights/models/insight_models.dart';
import 'package:zarailink_app/features/market_insights/providers/insights_providers.dart';
import 'package:zarailink_app/features/market_insights/screens/market_insights_screen.dart';
import 'package:zarailink_app/features/market_insights/widgets/demand_map.dart';
import 'package:zarailink_app/features/market_insights/widgets/insight_common.dart';
import 'package:zarailink_app/features/marketplace/mandi_rates.dart';

// Responses shaped like docs/backend/01-api-reference-full.md §16.
final trendJson = {
  'crop_type': 'Wheat', 'region': 'Punjab', 'period': '7d', 'unit': 'PKR/maund',
  'data_as_of': '2026-10-17', 'is_stale': true, 'change_pct': 2.5,
  'points': [
    {'date': '2026-10-17', 'median_price': 4200, 'min_price': 4000, 'max_price': 4400, 'markets': 38},
    {'date': '2026-10-15', 'median_price': 4100.0, 'min_price': 3950, 'max_price': 4300, 'markets': 35},
    {'date': 'not a date', 'median_price': 1},
  ],
};

final forecastJson = {
  'crop_type': 'Wheat', 'region': 'Punjab', 'unit': 'PKR/maund', 'model_version': 'sarimax-1',
  'confidence': 0.8, 'generated_at': '2026-10-18T10:00:00', 'based_on_data_until': '2026-10-17',
  'current_price': 4200, 'is_stale': false, 'warning': null,
  'points': [
    for (var d = 1; d <= 30; d++)
      {'date': DateTime(2026, 10, 17 + d).toIso8601String().substring(0, 10), 'mean': 4200 + d * 10, 'low': 4100 + d * 5, 'high': 4300 + d * 15},
  ],
};

final adviceJson = {
  'crop_type': 'Wheat', 'seller_signal': 'hold', 'buyer_signal': 'buy_now', 'predicted_change_pct_7d': 4.2,
  'current_price': 4200, 'predicted_price_7d': 4376, 'rationale': 'Prices are forecast to rise.',
  'data_period': {'from': '2026-07-19', 'to': '2026-10-17'}, 'generated_at': '2026-10-18T10:00:00',
  'is_stale': false, 'warning': null,
};

final riskJson = {
  'crop_type': 'Wheat', 'region': 'Punjab', 'data_points': 90, 'insufficient_data': false,
  'risk_level': 'medium', 'volatility_pct': 14.2,
  'factors': ['30-day price swing of 14%', {'name': 'season', 'detail': 'Sowing season demand'}],
  'message': null,
};

const csv = 'section,date,crop_type,region,price_pkr_per_maund,min_price,max_price,count\n'
    'price,2026-10-16,Wheat,Lahore,4200,4100,4300,3\n'
    'price,2026-10-17,Wheat,Lahore,4250,4150,4350,3\n'
    'price,2026-10-17,Wheat,Multan,4100,4000,4200,2\n'
    'price,2026-10-17,Wheat,Punjab,4180,4000,4350,40\n'
    'listings,,Wheat,,4300,4000,4600,12\n'
    'demand,,,Okara,,,,7\n';

void main() {
  group('models', () {
    test('trend: points sorted by date, bad rows dropped, staleness kept', () {
      final t = PriceTrend.fromJson(trendJson);
      expect(t.points.map((p) => p.median), [4100, 4200]);
      expect(t.latest!.markets, 38);
      expect(t.latest!.min, 4000);
      expect(t.isStale, isTrue);
      expect(t.dataAsOf, DateTime(2026, 10, 17));
      expect(t.changePct, 2.5);
    });

    test('compare: a region without enough prices is insufficient', () {
      final c = PriceCompare.fromJson({
        'crop_type': 'Wheat', 'period': '30d', 'unit': 'PKR/maund', 'data_as_of': '2026-10-17',
        'regions': [
          {'region': 'Lahore', 'data_points': 28, 'insufficient_data': false, 'median_price': 4210},
          {'region': 'Okara', 'data_points': 3, 'insufficient_data': true, 'median_price': null},
        ],
      });
      expect(c.regions.first.median, 4210);
      expect(c.regions.first.insufficient, isFalse);
      expect(c.regions.last.insufficient, isTrue);
      expect(c.regions.last.median, isNull);
    });

    test('forecast: next week / month fall back to points 7 and 30', () {
      final f = PriceForecast.fromJson(forecastJson);
      expect(f.points, hasLength(30));
      expect(f.nextWeek!.mean, 4270);
      expect(f.nextMonth!.mean, 4500);
      expect(f.nextWeek!.low, lessThan(f.nextWeek!.mean));
      expect(f.nextWeek!.high, greaterThan(f.nextWeek!.mean));
      expect(f.warning, isNull);
      // explicit next_week wins
      final g = PriceForecast.fromJson({...forecastJson, 'next_week': {'date': '2026-10-24', 'mean': 1, 'low': 0, 'high': 2}});
      expect(g.nextWeek!.mean, 1);
    });

    test('advice: seller and buyer signals, data period', () {
      final a = MarketAdvice.fromJson(adviceJson);
      expect(a.sellerSignal, SellerSignal.hold);
      expect(a.buyerSignal, BuyerSignal.buyNow);
      expect(a.dataFrom, DateTime(2026, 7, 19));
      expect(a.dataTo, DateTime(2026, 10, 17));
      expect(MarketAdvice.fromJson({...adviceJson, 'seller_signal': 'sell_now', 'buyer_signal': 'wait'}).sellerSignal, SellerSignal.sellNow);
      expect(MarketAdvice.fromJson({'crop_type': 'Wheat'}).buyerSignal, BuyerSignal.neutral);
    });

    test('risk: level, factors as text, insufficient data', () {
      final r = RiskReport.fromJson(riskJson);
      expect(r.level, RiskLevel.medium);
      expect(r.factors, ['30-day price swing of 14%', 'Sowing season demand']);
      final none = RiskReport.fromJson({'crop_type': 'Canola', 'data_points': 12, 'insufficient_data': true, 'risk_level': null, 'message': 'Not enough data'});
      expect(none.insufficient, isTrue);
      expect(none.level, isNull);
      expect(none.message, 'Not enough data');
    });

    test('demand map: busiest first, Other recognised, levels parsed', () {
      final m = DemandMap.fromJson({
        'crop_type': 'Wheat', 'generated_at': '2026-10-18T09:00:00',
        'regions': [
          {'district': 'Other', 'listings': 6, 'demand': 1, 'level': 'low'},
          {'district': 'Okara', 'listings': 9, 'demand': 7, 'level': 'high'},
          {'district': 'Lahore', 'listings': 12, 'demand': 7, 'level': 'moderate'},
        ],
      });
      expect(m.regions.map((r) => r.district), ['Lahore', 'Okara', 'Other']);
      expect(m.regions.map((r) => r.level), [DemandLevel.moderate, DemandLevel.high, DemandLevel.low]);
      expect(m.regions.last.isOther, isTrue);
    });

    test('districts come from the CSV price rows, Punjab excluded', () {
      expect(districtsFromCsv(csv), ['Lahore', 'Multan']);
      expect(districtsFromCsv(''), isEmpty);
      expect(districtsFromCsv('no,header\n1,2'), isEmpty);
    });
  });

  group('crop and place names', () {
    test('app crop names map to AMIS crops', () {
      expect(amisCropFor('wheat'), 'Wheat');
      expect(amisCropFor('Rice'), 'Rice Basmati');
      expect(amisCropFor('corn'), 'Maize');
      expect(amisCropFor('rice irri'), 'Rice IRRI');
      expect(amisCropFor('mango'), isNull);
    });

    test('AMIS crops map back to listing crops for the demand map', () {
      expect(listingCropFor('Rice Basmati'), 'Rice');
      expect(listingCropFor('Paddy IRRI'), 'Rice');
      expect(listingCropFor('Sugar'), 'Sugarcane');
      expect(listingCropFor('Wheat'), 'Wheat');
    });

    test('districts are placed on the map, abbreviations too', () {
      expect(districtLatLng('Lahore'), isNotNull);
      expect(districtLatLng('D.G. Khan'), districtLatLng('Dera Ghazi Khan'));
      expect(districtLatLng('Rahim Yar Khan'), isNotNull);
      expect(districtLatLng('Other'), isNull);
    });

    test('every AMIS crop and every built key has English and Urdu text', () {
      final keys = [
        for (final p in PricePeriod.values) 'mi_period_${p.api}',
        for (final s in ['hold', 'sell_now', 'buy_now', 'wait', 'neutral']) ...['mi_sig_$s', 'mi_sig_${s}_why'],
        for (final l in RiskLevel.values) ...['mi_risk_${l.name}', 'mi_risk_${l.name}_why'],
        for (final l in DemandLevel.values) 'mi_demand_${l.name}',
        'mi_tab_prices', 'mi_tab_forecast', 'mi_tab_demand',
      ];
      for (final lang in ['en', 'ur']) {
        currentLang = lang;
        expect([for (final k in keys) if (tr(k) == k) k], isEmpty, reason: 'missing $lang text');
      }
      currentLang = 'ur';
      expect([for (final c in amisCrops) if (tr('v:$c') == 'v:$c') c], isEmpty);
    });
  });

  group('screen', () {
    /// [fail]: thrown by every price, listing and risk call. [noForecast]:
    /// the API's 404 for a crop with under 30 days of prices.
    Widget app(Widget child, {String lang = 'ur', Object? fail, bool noForecast = false}) => ProviderScope(
          overrides: [
            commoditiesProvider.overrideWith((ref) async => [for (final c in amisCrops) Commodity(c)]),
            priceTrendProvider.overrideWith((ref, k) async => fail != null ? throw fail : PriceTrend.fromJson(trendJson)),
            districtsProvider.overrideWith((ref, crop) async => fail != null ? throw fail : districtsFromCsv(csv)),
            priceCompareProvider.overrideWith((ref, k) async => PriceCompare.fromJson({
                  'crop_type': k.crop,
                  'data_as_of': '2026-10-17',
                  'regions': [
                    for (final r in k.regions.split(','))
                      {'region': r, 'data_points': r == 'Multan' ? 2 : 20, 'insufficient_data': r == 'Multan', 'median_price': r == 'Multan' ? null : 4210},
                  ],
                })),
            mandiRatesProvider.overrideWith((ref) async => fail != null ? throw fail : [const CropRate('Wheat', 4300, 4000, 4600, null, 12)]),
            forecastProvider.overrideWith((ref, crop) async => noForecast ? null : PriceForecast.fromJson(forecastJson)),
            adviceProvider.overrideWith((ref, crop) async => noForecast ? null : MarketAdvice.fromJson(adviceJson)),
            riskProvider.overrideWith((ref, crop) async => fail != null ? throw fail : RiskReport.fromJson(riskJson)),
          ],
          child: ScreenUtilInit(
            designSize: const Size(393, 873),
            builder: (_, child) => MaterialApp(
              locale: Locale(lang),
              supportedLocales: const [Locale('ur'), Locale('en')],
              localizationsDelegates: GlobalMaterialLocalizations.delegates,
              home: child,
            ),
            child: child,
          ),
        );

    // the page's list, not the crop strip or the tab pager
    final vertical = find.byWidgetPredicate((w) => w is Scrollable && w.axisDirection == AxisDirection.down).first;

    void phone(WidgetTester tester) {
      tester.view.physicalSize = const Size(1179, 2556);
      tester.view.devicePixelRatio = 3;
      addTearDown(tester.view.reset);
    }

    testWidgets('prices tab: trend, stale label, districts, insufficient data, listings (Urdu)', (tester) async {
      phone(tester);
      await tester.pumpWidget(app(const MarketInsightsScreen(crop: 'wheat')));
      await tester.pumpAndSettle();
      expect(find.text('منڈی کی معلومات'), findsOneWidget);
      expect(find.text('گندم'), findsWidgets); // crop strip
      expect(find.textContaining('قیمتیں 17'), findsOneWidget); // "price data as of" label (stale)
      expect(find.text('روپے 4,200'), findsOneWidget); // latest median
      await tester.scrollUntilVisible(find.text('ابھی کافی ڈیٹا نہیں'), 300, scrollable: vertical);
      expect(find.text('ابھی کافی ڈیٹا نہیں'), findsOneWidget); // Multan
      await tester.scrollUntilVisible(find.text('زرعی لنک لسٹنگز'), 300, scrollable: vertical);
      expect(tester.takeException(), isNull);
    });

    testWidgets('forecast tab: seller sees hold, buyer sees buy now, with the range', (tester) async {
      phone(tester);
      for (final (side, signal) in [(InsightsSide.farmer, 'Hold: prices may rise'), (InsightsSide.buyer, 'Buy now: prices may rise')]) {
        await tester.pumpWidget(app(MarketInsightsScreen(side: side, initialTab: 1), lang: 'en'));
        await tester.pumpAndSettle();
        expect(find.text(signal), findsOneWidget);
        expect(find.text('Rs. 4,135 to 4,405'), findsOneWidget); // next week's 80% range
        expect(find.textContaining('Based on mandi prices from'), findsOneWidget);
        await tester.scrollUntilVisible(find.text('Sowing season demand'), 300, scrollable: vertical);
        expect(find.text('Medium risk'), findsWidgets);
        expect(find.text('Sowing season demand'), findsOneWidget);
        await tester.pumpWidget(const SizedBox());
      }
      expect(tester.takeException(), isNull);
    });

    testWidgets('forecast tab in Urdu for a buyer: Urdu signal, server English text hidden', (tester) async {
      phone(tester);
      await tester.pumpWidget(app(const MarketInsightsScreen(side: InsightsSide.buyer, initialTab: 1)));
      await tester.pumpAndSettle();
      expect(find.text('ابھی خریدیں: قیمت بڑھ سکتی ہے'), findsOneWidget);
      expect(find.text('خریداروں کے لیے'), findsOneWidget);
      expect(find.text('اگلا ہفتہ'), findsOneWidget);
      expect(find.text('Prices are forecast to rise.'), findsNothing); // server rationale is English only
      expect(tester.takeException(), isNull);
    });

    testWidgets('offline: every card says so in Urdu with a retry button, nothing crashes', (tester) async {
      phone(tester);
      await tester.pumpWidget(app(const MarketInsightsScreen(), fail: const SocketException('no route')));
      await tester.pumpAndSettle();
      expect(find.text(tr('err_offline')), findsWidgets); // trend + compare
      expect(find.text('دوبارہ کوشش'), findsWidgets);
      await tester.scrollUntilVisible(find.text('ریٹ لوڈ نہیں ہوئے۔ انٹرنیٹ چیک کریں۔'), 300, scrollable: vertical);
      await tester.tap(find.text('دوبارہ کوشش').first);
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
    });

    testWidgets('no forecast yet (404) and risk errors in English', (tester) async {
      phone(tester);
      await tester.pumpWidget(app(
        const MarketInsightsScreen(initialTab: 1),
        lang: 'en',
        fail: const ApiException(404, 'Unknown crop'),
        noForecast: true,
      ));
      await tester.pumpAndSettle();
      expect(find.textContaining('No forecast for Wheat yet'), findsNWidgets(2)); // advice + forecast cards
      await tester.scrollUntilVisible(find.text('Retry'), 300, scrollable: vertical);
      expect(find.text(tr('err_not_found')), findsOneWidget); // risk card
      expect(tester.takeException(), isNull);
    });

    testWidgets('demand map card lists districts with level names and the privacy note', (tester) async {
      phone(tester);
      final map = DemandMap.fromJson({
        'regions': [
          {'district': 'Lahore', 'listings': 12, 'demand': 7, 'level': 'high'},
          {'district': 'Other', 'listings': 6, 'demand': 0, 'level': 'low'},
        ],
      });
      await tester.pumpWidget(ProviderScope(
        overrides: [demandMapProvider.overrideWith((ref, crop) async => map)],
        child: ScreenUtilInit(
          designSize: const Size(393, 873),
          builder: (_, child) => MaterialApp(
            locale: const Locale('en'),
            supportedLocales: const [Locale('ur'), Locale('en')],
            localizationsDelegates: GlobalMaterialLocalizations.delegates,
            home: Scaffold(body: SingleChildScrollView(child: child)),
          ),
          child: const DemandMapCard(crop: 'Wheat', showTiles: false),
        ),
      ));
      await tester.pumpAndSettle();
      expect(find.text('Lahore'), findsWidgets);
      expect(find.text('High demand'), findsWidgets);
      expect(find.text('Other districts'), findsOneWidget);
      expect(find.textContaining('fewer than 5 listings'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });
  });
}
