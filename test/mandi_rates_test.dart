import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:zarailink_app/features/marketplace/mandi_rates.dart';
import 'package:zarailink_app/features/marketplace/models/negotiation_models.dart';
import 'package:zarailink_app/features/marketplace/screens/InsightsScreen.dart';

MarketListing listing(String crop, double price, double qty) => MarketListing(
      id: '$crop$price', cropType: crop, category: 'grains', quantityMaund: qty,
      quantityAvailableMaund: qty, minPartitionSizeMaund: 1, unitPricePkr: price,
      qualityGrade: 'Standard', agentAutoNegotiate: false, status: 'active', createdAt: '',
    );

void main() {
  final listings = [
    listing('Wheat', 4000, 50), listing('wheat ', 4400, 30), listing('Wheat', 4200, 20),
    listing('Rice', 8500, 10), listing('Rice', 0, 5), // price 0 = bad data, skipped
  ];

  test('groups by crop case-insensitively, most-listed first', () {
    final rates = computeRates(listings);
    expect(rates.map((r) => r.crop), ['Wheat', 'Rice']);
    final wheat = rates.first;
    expect(wheat.avg, 4200);
    expect(wheat.min, 4000);
    expect(wheat.max, 4400);
    expect(wheat.listings, 3);
    expect(wheat.availableMaund, 100);
    expect(rates.last.listings, 1);
  });

  test('rateFor finds the crop the voice parser names', () {
    final rates = computeRates(listings);
    expect(rateFor(rates, 'wheat')?.avg, 4200);
    expect(rateFor(rates, 'cotton'), isNull);
  });

  testWidgets('rates screen shows crops in Urdu', (tester) async {
    tester.view.physicalSize = const Size(1179, 2556);
    tester.view.devicePixelRatio = 3;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(ProviderScope(
      overrides: [mandiRatesProvider.overrideWith((ref) async => computeRates(listings))],
      child: ScreenUtilInit(
        designSize: const Size(393, 873),
        builder: (_, child) => MaterialApp(
          locale: const Locale('ur'),
          supportedLocales: const [Locale('ur'), Locale('en')],
          localizationsDelegates: GlobalMaterialLocalizations.delegates,
          home: child,
        ),
        child: const Insightscreen(),
      ),
    ));
    await tester.pumpAndSettle();
    expect(find.text('گندم'), findsWidgets); // in the range chart and on the rate board
    // The rate board shows the average as a figure with its unit beneath.
    expect(find.text('4,200'), findsOneWidget);
    expect(find.text('روپے فی من'), findsWidgets);
    expect(tester.takeException(), isNull);
  });
}
