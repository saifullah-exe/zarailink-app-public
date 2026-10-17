import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/services/current_user.dart';
import '../models/deal_models.dart';
import '../models/listing_model.dart';
import '../models/negotiation_models.dart';
import '../models/order_models.dart';
import '../services/listing_services.dart';

final marketListingsProvider = FutureProvider.autoDispose<MarketBrowseResponse>((ref) async {
  return await ListingService.browseListings();
});

/// Buyer's deals, grouped by the API (GET /market/my-orders).
final myOrdersProvider = FutureProvider.autoDispose<MyOrdersResponse>((ref) async {
  return await ListingService.getMyOrders();
});

// Provider for farmer's active listings
final myListingsProvider = FutureProvider.autoDispose<List<ListingModel>>((ref) async {
  return await ListingService.getMyListings();
});

// Provider for negotiation threads
final myThreadsProvider = FutureProvider.autoDispose<List<ThreadSummary>>((ref) async {
  return await ListingService.getMyThreads();
});

/// Every deal I am part of, as buyer or farmer (GET /deals/mine/).
final myDealsProvider = FutureProvider.autoDispose<List<Deal>>((ref) async {
  return await ListingService.getMyDeals();
});

/// A thread summary with its full detail, so lists can show the offer on the
/// table and whose turn it is.
class NegotiationView {
  final ThreadSummary summary;
  final ThreadDetail detail;
  final String myRole; // buyer | farmer
  const NegotiationView(this.summary, this.detail, this.myRole);

  NegotiationStage get stage => detail.stageFor(myRole);
  String get otherName => myRole == 'farmer' ? detail.buyerName : detail.farmerName;
}

Future<List<NegotiationView>> _withDetails(List<ThreadSummary> threads, String? myId) async {
  final views = await Future.wait(threads.map((t) async {
    try {
      final d = await ListingService.getThread(t.id);
      return NegotiationView(t, d, d.roleOf(myId, fallback: t.iAmSeller ? 'farmer' : 'buyer'));
    } catch (_) {
      return null; // one failing thread should not hide the others
    }
  }));
  final list = views.whereType<NegotiationView>().toList()
    ..sort((a, b) => b.summary.updatedAt.compareTo(a.summary.updatedAt));
  return list;
}

/// Open negotiations where I am on [side] ('buyer' or 'farmer'), with
/// details. Includes threads whose offer was accepted but not yet confirmed.
final activeNegotiationsProvider =
    FutureProvider.autoDispose.family<List<NegotiationView>, String>((ref, side) async {
  final myId = await currentUserId();
  final threads = await ref.watch(myThreadsProvider.future);
  final mine = threads.where((t) => t.isActive && (side == 'farmer') == t.iAmSeller).toList();
  return _withDetails(mine, myId);
});

/// Where each of my open threads stands (by thread id), for the inbox: an
/// accepted offer waiting for the farmer counts as a deal, not "negotiating".
final openThreadStagesProvider = FutureProvider.autoDispose<Map<String, NegotiationView>>((ref) async {
  final myId = await currentUserId();
  final threads = await ref.watch(myThreadsProvider.future);
  final views = await _withDetails(threads.where((t) => t.isActive).toList(), myId);
  return {for (final v in views) v.summary.id: v};
});

/// Every negotiation on one of my listings (farmer), newest first.
final listingNegotiationsProvider =
    FutureProvider.autoDispose.family<List<NegotiationView>, String>((ref, listingId) async {
  final myId = await currentUserId();
  final threads = await ListingService.getListingThreads(listingId);
  return _withDetails(threads, myId);
});

/// Number of open negotiations per listing id, for badges on my listings.
final openNegotiationCountsProvider = FutureProvider.autoDispose<Map<String, int>>((ref) async {
  final threads = await ref.watch(myThreadsProvider.future);
  final counts = <String, int>{};
  for (final t in threads.where((t) => t.isActive && t.iAmSeller)) {
    counts[t.listingId] = (counts[t.listingId] ?? 0) + 1;
  }
  return counts;
});

/// A deal plus the names and crop from its thread.
class DealView {
  final Deal deal;
  final String cropType;
  final String? imageUrl;
  final String otherName;
  final String myRole; // buyer | farmer
  const DealView({
    required this.deal,
    required this.cropType,
    this.imageUrl,
    required this.otherName,
    required this.myRole,
  });
}

/// My deals as farmer (side 'farmer') or buyer, with crop and the other
/// party's name taken from the matching thread.
final myDealViewsProvider = FutureProvider.autoDispose.family<List<DealView>, String>((ref, side) async {
  final myId = await currentUserId();
  final deals = await ref.watch(myDealsProvider.future);
  final threads = await ref.watch(myThreadsProvider.future).catchError((_) => <ThreadSummary>[]);
  final byThread = {for (final t in threads) t.id: t};
  final views = <DealView>[];
  for (final d in deals) {
    final role = myId == d.farmerId ? 'farmer' : myId == d.buyerId ? 'buyer' : null;
    final t = byThread[d.threadId];
    final resolved = role ?? (t == null ? null : (t.iAmSeller ? 'farmer' : 'buyer'));
    if (resolved != side) continue;
    views.add(DealView(
      deal: d,
      cropType: t?.cropType ?? 'Crop',
      imageUrl: t?.imageUrl,
      otherName: t?.otherPartyName ?? '',
      myRole: side,
    ));
  }
  views.sort((a, b) => b.deal.confirmedAt.compareTo(a.deal.confirmedAt));
  return views;
});

/// Reloads every list that shows negotiations or deals. Pass `ref.invalidate`
/// (works for both Ref and WidgetRef).
void refreshMarketActivity(void Function(ProviderOrFamily) invalidate) {
  invalidate(myThreadsProvider);
  invalidate(myDealsProvider);
  invalidate(myOrdersProvider);
  invalidate(activeNegotiationsProvider);
  invalidate(openThreadStagesProvider);
  invalidate(listingNegotiationsProvider);
}
