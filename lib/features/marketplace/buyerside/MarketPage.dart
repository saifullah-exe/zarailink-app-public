import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';

import 'package:zarailink_app/core/l10n/app_strings.dart';
import 'package:zarailink_app/shared/widgets/widgets.dart';

import '../models/negotiation_models.dart';
import '../providers/listing_form_provider.dart' show listingCategories;
import '../widgets/market_widgets.dart' show categoryLabel;
import '../providers/market_filter_provider.dart';
import '../providers/marketplace_providers.dart';
import 'HomePage.dart' show MarketListingList;

/// Buyer dashboard → Market: search and filter everything for sale.
class MarketPage extends ConsumerStatefulWidget {
  const MarketPage({super.key});

  @override
  ConsumerState<MarketPage> createState() => MarketState();
}

class MarketState extends ConsumerState<MarketPage> {
  final _search = TextEditingController();

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final filter = ref.watch(marketFilterProvider);
    final results = ref.watch(filteredListingsProvider);
    final ctl = ref.read(marketFilterProvider.notifier);

    return Material(
      color: ZaraiColors.chuna,
      child: ZScrollBody(
        onRefresh: () => ref.refresh(marketListingsProvider.future).then((_) {}, onError: (_) {}),
        children: [
          TextField(
            controller: _search,
            onChanged: ctl.setQuery,
            textInputAction: TextInputAction.search,
            style: ZType.body,
            decoration: InputDecoration(
              hintText: context.tr('search_crops'),
              hintStyle: ZType.body.copyWith(color: AppColors.textHint),
              prefixIcon: Icon(ZIcons.search, size: 20.sp, color: ZaraiColors.matti),
              suffixIcon: filter.query.isEmpty
                  ? null
                  : IconButton(
                      onPressed: () {
                        _search.clear();
                        ctl.setQuery('');
                      },
                      icon: Icon(ZIcons.close, size: 18.sp, color: ZaraiColors.matti),
                    ),
            ),
          ),
          Gap(12.h),
          ZChoiceChips<String?>(
            options: [null, ...listingCategories],
            selected: filter.category,
            labelOf: (c) => c == null ? context.trValue('All') : categoryLabel(context, c),
            onSelected: ctl.setCategory,
          ),
          Gap(16.h),
          ZAsyncView<List<MarketListing>>(
            value: results,
            errorMessage: context.tr('listings_failed'),
            onRetry: () => ref.invalidate(marketListingsProvider),
            isEmpty: (l) => l.isEmpty,
            empty: ZEmptyState(icon: ZIcons.search, title: context.tr('no_listings_found')),
            data: (l) => MarketListingList(listings: l),
          ),
        ],
      ),
    );
  }
}
