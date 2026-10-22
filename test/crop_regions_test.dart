import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:zarailink_app/core/constants/crop_regions.dart';
import 'package:zarailink_app/core/constants/crops.dart';
import 'package:zarailink_app/core/l10n/app_strings.dart';
import 'package:zarailink_app/features/marketplace/providers/listing_form_provider.dart';

void main() {
  group('crop regions data', () {
    test('every suggested district is on the listing form', () {
      for (final c in crops) {
        for (final d in suggestedDistricts(c.name, limit: 1000)) {
          expect(provinceOf(d), isNotNull, reason: '${c.name}: $d is not in listingCities');
        }
      }
    });

    test('every province and district has English and Urdu names', () {
      final names = {...listingCities.keys, for (final l in listingCities.values) ...l};
      for (final lang in ['en', 'ur']) {
        currentLang = lang;
        final missing = names.where((n) => tr('v:$n') == 'v:$n').toList();
        expect(missing, isEmpty, reason: 'missing $lang names');
      }
      currentLang = 'ur';
    });

    test('follows the official district figures', () {
      // MNFSR 2022-23: no cotton, rice or mango recorded in Islamabad.
      expect(isGrownIn('Cotton', 'Islamabad'), isFalse);
      expect(isGrownIn('Rice', 'Islamabad'), isFalse);
      expect(isGrownIn('Mango', 'Quetta'), isFalse);
      expect(isGrownIn('Apple', 'Multan'), isFalse);
      expect(isGrownIn('Cotton', 'Multan'), isTrue);
      expect(isGrownIn('Wheat', 'Islamabad'), isTrue);
      expect(isGrownIn('Wheat', 'Karachi'), isTrue); // 1,580 ha
      expect(isGrownIn('Apple', 'Quetta'), isTrue);
      expect(isGrownIn('Kinnow', 'Sargodha'), isTrue); // counted as citrus
      expect(isGrownIn('Spinach', 'Islamabad'), isTrue); // counted in all vegetables
      // A newer district without its own row follows the district it came from.
      expect(isGrownIn('Cotton', 'Murree'), isGrownIn('Cotton', 'Rawalpindi'));
      // No figures: never blocked.
      expect(isGrownIn('Watermelon', 'Islamabad'), isTrue);
      expect(isGrownIn('Cotton', 'Somewhere'), isTrue);
    });

    test('suggestions are the largest areas, the chosen province first', () {
      expect(suggestedDistricts('Cotton', province: 'Sindh').take(2), ['Sanghar', 'Ghotki']);
      expect(suggestedDistricts('Cotton', province: 'Federal').first, 'Bahawalnagar');
      expect(suggestedDistricts('Cotton'), isNot(contains('Islamabad')));
      expect(suggestedDistricts('Watermelon'), isEmpty);
      expect(hasOwnFigures('Mango'), isTrue);
      expect(hasOwnFigures('Spinach'), isFalse);
    });
  });

  group('listing form place', () {
    test('changing province clears the district; Federal picks Islamabad', () {
      final c = ProviderContainer();
      addTearDown(c.dispose);
      final form = c.read(listingDraftProvider.notifier);
      c.listen(listingDraftProvider, (_, _) {});
      form.setCity('Multan');
      form.setProvince('Sindh');
      expect(c.read(listingDraftProvider).city, isNull);
      form.setProvince('Federal');
      expect(c.read(listingDraftProvider).city, 'Islamabad');
      form.setPlace('Sanghar');
      expect(c.read(listingDraftProvider).province, 'Sindh');
      expect(c.read(listingDraftProvider).city, 'Sanghar');
    });

    test('a crop from the wrong district cannot be sent', () {
      ListingForm form(ListingDraft d) => ListingForm(draft: d, quantity: '10', price: '9000', reservation: '');
      final base = ListingDraft(category: 'grains', crop: 'Cotton', harvestBy: DateTime(2030));
      expect(validateListing(form(base), publish: true), 'err_city');
      expect(
        validateListing(form(base.copyWith(province: 'Federal', city: 'Islamabad')), publish: true),
        'err_crop_region',
      );
      expect(validateListing(form(base.copyWith(city: 'Multan')), publish: true), isNull);
    });

    test('a listing below the minimum quantity cannot be sent', () {
      final d = ListingDraft(category: 'grains', crop: 'Cotton', city: 'Multan', harvestBy: DateTime(2030));
      ListingForm form(String qty, String unit) =>
          ListingForm(draft: d.copyWith(unit: unit), quantity: qty, price: '9000', reservation: '');
      expect(validateListing(form('2.5', 'Maund'), publish: true), 'err_qty_min');
      expect(validateListing(form('3', 'Maund'), publish: true), isNull);
      expect(validateListing(form('119', 'Kgs'), publish: true), 'err_qty_min');
      expect(validateListing(form('120', 'Kgs'), publish: true), isNull);
    });
  });
}
