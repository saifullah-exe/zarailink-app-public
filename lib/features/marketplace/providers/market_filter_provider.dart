import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/l10n/app_strings.dart';
import '../models/negotiation_models.dart';
import 'marketplace_providers.dart';

/// Buyer's market search: free text on the crop name, plus a category
/// (null = all). Categories are the API values: grains | vegetables | fruits.
class MarketFilter {
  final String query;
  final String? category;
  const MarketFilter({this.query = '', this.category});
}

class MarketFilterNotifier extends AutoDisposeNotifier<MarketFilter> {
  @override
  MarketFilter build() => const MarketFilter();

  void setQuery(String q) => state = MarketFilter(query: q, category: state.category);
  void setCategory(String? c) => state = MarketFilter(query: state.query, category: c);
}

final marketFilterProvider = AutoDisposeNotifierProvider<MarketFilterNotifier, MarketFilter>(MarketFilterNotifier.new);

/// The browse results with the filter applied.
final filteredListingsProvider = Provider.autoDispose<AsyncValue<List<MarketListing>>>((ref) {
  final f = ref.watch(marketFilterProvider);
  final q = f.query.trim().toLowerCase();
  return ref.watch(marketListingsProvider).whenData((r) => r.items.where((l) {
        if (f.category != null && l.category.toLowerCase() != f.category) return false;
        if (q.isEmpty) return true;
        // Matches the English name, the name in the app language (Urdu
        // searches like "گندم"), or the variety.
        return l.cropType.toLowerCase().contains(q) ||
            tr('v:${l.cropType}').toLowerCase().contains(q) ||
            (l.variety?.toLowerCase().contains(q) ?? false);
      }).toList());
});
