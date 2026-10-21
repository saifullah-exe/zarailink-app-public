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

    test('cotton is not grown in Islamabad; wheat and vegetables are', () {
      expect(isGrownIn('Cotton', 'Islamabad'), isFalse);
      expect(isGrownIn('Cotton', 'Multan'), isTrue);
      expect(isGrownIn('Wheat', 'Islamabad'), isTrue);
      expect(isGrownIn('Wheat', 'Karachi'), isFalse);
      expect(isGrownIn('Tomato', 'Quetta'), isTrue);
      expect(isGrownIn('Apple', 'Multan'), isFalse);
      // Unknown places (older free-text listings) are never blocked.
      expect(isGrownIn('Cotton', 'Somewhere'), isTrue);
    });

    test('suggestions start in the chosen province', () {
      expect(suggestedDistricts('Cotton', province: 'Sindh').first, 'Sanghar');
      expect(suggestedDistricts('Cotton', province: 'Federal').first, 'Rahim Yar Khan');
      expect(suggestedDistricts('Tomato'), isEmpty);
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
  });
}
