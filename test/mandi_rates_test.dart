import 'package:flutter_test/flutter_test.dart';
import 'package:zarailink_app/features/marketplace/mandi_rates.dart';
import 'package:zarailink_app/features/marketplace/models/negotiation_models.dart';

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

  test('a listings/summary row becomes a rate', () {
    final r = CropRate.fromSummary({'crop_type': 'Wheat', 'active_listings': 3, 'avg_price': 4200.5, 'min_price': 4000, 'max_price': '4400'})!;
    expect([r.crop, r.avg, r.min, r.max, r.listings, r.availableMaund], ['Wheat', 4200.5, 4000, 4400, 3, null]);
    expect(CropRate.fromSummary({'crop_type': 'Rice', 'active_listings': 1, 'avg_price': 0}), isNull);
    expect(CropRate.fromSummary({'crop_type': '', 'avg_price': 10}), isNull);
  });
}
