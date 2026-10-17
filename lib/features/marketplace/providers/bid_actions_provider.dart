import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../models/listing_model.dart';
import '../services/listing_services.dart';
import 'marketplace_providers.dart';

/// Farmer actions on a single bid. Loading while one runs; on success the
/// bid lists are reloaded.
class BidActions extends AutoDisposeAsyncNotifier<void> {
  @override
  Future<void> build() async {}

  Future<bool> reject(FarmerBidModel bid, {required String listingId}) async {
    state = const AsyncLoading();
    state = await AsyncValue.guard(() async {
      // Negotiation offers have their own endpoint; older bids use the legacy one.
      if (bid.offerId != null) {
        await ListingService.rejectOffer(bid.offerId!);
      } else {
        await ListingService.respondToBid(bidId: bid.id, action: 'reject');
      }
    });
    refresh(listingId);
    return !state.hasError;
  }

  void refresh(String listingId) {
    ref.invalidate(listingBidsProvider(listingId));
    ref.invalidate(incomingBidsProvider);
  }
}

final bidActionsProvider = AutoDisposeAsyncNotifierProvider<BidActions, void>(BidActions.new);
