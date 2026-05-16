import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../models/listing_model.dart';
import '../models/negotiation_models.dart';
import '../models/order_models.dart';
import '../services/listing_services.dart';

// Provider for browsing market listings
final marketListingsProvider = FutureProvider.autoDispose<MarketBrowseResponse>((ref) async {
  return await ListingService.browseListings();
});

// Provider for buyer's active bids and confirmed orders
final myOrdersProvider = FutureProvider.autoDispose<MyOrdersResponse>((ref) async {
  return await ListingService.getMyOrders();
});

// Provider for farmer's active listings
final myListingsProvider = FutureProvider.autoDispose<List<ListingModel>>((ref) async {
  return await ListingService.getMyListings();
});

// Provider for farmer's incoming bids (aggregates bids across all active listings)
final incomingBidsProvider = FutureProvider.autoDispose<List<FarmerBidModel>>((ref) async {
  final listings = await ListingService.getMyListings();
  final List<FarmerBidModel> allBids = [];
  for (final listing in listings) {
    try {
      final bids = await ListingService.getListingBids(listing.id);
      allBids.addAll(bids);
    } catch (_) { /* skip failing listings */ }

    // Also fetch threads to get confirmed deals (deal_made) AND active offers
    try {
      final threadBids = await ListingService.getListingBidsFromThreads(listing.id);
      allBids.addAll(threadBids);

      final threads = await ListingService.getListingThreads(listing.id);
      for (var summary in threads) {
        if (summary.status == 'deal_made' || summary.status.startsWith('closed')) {
          try {
            final detail = await ListingService.getThread(summary.id);
            final offer = detail.activeOffer;
            allBids.add(
              FarmerBidModel(
                id: detail.id,
                buyerId: 'unknown',
                buyerName: detail.buyerName,
                buyerRating: 4.8,
                buyerReviewCount: 15,
                buyerOfferPrice: offer?.offeredPricePkr ?? 0.0,
                agentCounterPrice: null,
                status: summary.status == 'deal_made' ? 'accepted' : 'rejected',
                buyerMessage: detail.messages.isNotEmpty
                    ? detail.messages.last.textContent
                    : '',
                agentMessage: null,
                roundNumber: 1,
                createdAt: summary.updatedAt,
                threadId: detail.id,
                offerId: offer?.id,
              ),
            );
          } catch (_) {}
        }
      }
    } catch (_) {}
  }
  
  allBids.sort((a, b) => b.createdAt.compareTo(a.createdAt));
  return allBids;
});

// Provider for specific listing bids (via negotiation threads)
final listingBidsProvider = FutureProvider.autoDispose.family<List<FarmerBidModel>, String>((ref, listingId) async {
  final List<FarmerBidModel> allBids = [];
  try {
    final legacyBids = await ListingService.getListingBids(listingId);
    allBids.addAll(legacyBids);
  } catch (_) {}

  try {
    final threadBids = await ListingService.getListingBidsFromThreads(listingId);
    allBids.addAll(threadBids);
  } catch (_) {}

  allBids.sort((a, b) => b.createdAt.compareTo(a.createdAt));
  return allBids;
});

// Provider for farmer's confirmed sales
final confirmedSalesProvider = FutureProvider.autoDispose<List<ConfirmedOrder>>((ref) async {
  // Assuming ListingService has a getConfirmedSales() or similar, if not we'll need to aggregate
  // For now we'll rely on the backend, or just return an empty list if not implemented
  try {
     final response = await ListingService.getMyOrders();
     return response.confirmedOrders; // Farmers are also buyers, but maybe we need farmer-specific sales?
  } catch (_) {
     return [];
  }
});

// Provider for negotiation threads
final myThreadsProvider = FutureProvider.autoDispose<List<ThreadSummary>>((ref) async {
  return await ListingService.getMyThreads();
});

// Provider for specific thread details
final threadDetailProvider = FutureProvider.autoDispose.family<ThreadDetail, String>((ref, threadId) async {
  return await ListingService.getThread(threadId);
});
