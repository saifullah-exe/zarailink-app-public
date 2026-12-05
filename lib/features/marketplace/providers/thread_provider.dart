import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/services/current_user.dart';
import '../models/deal_models.dart';
import '../models/negotiation_models.dart';
import '../services/listing_services.dart';
import 'marketplace_providers.dart';

/// A negotiation thread on screen, plus whether an action is running.
class ChatState {
  final ThreadDetail thread;
  final String? myId;
  final bool busy;
  const ChatState(this.thread, {this.myId, this.busy = false});

  ChatState copyWith({ThreadDetail? thread, bool? busy}) =>
      ChatState(thread ?? this.thread, myId: myId, busy: busy ?? this.busy);

  bool get open => thread.isActive;
  bool get sold => thread.listingStatus == 'sold';

  /// My side of this thread; [fallback] if my id is unknown.
  String roleOf(String fallback) => thread.roleOf(myId, fallback: fallback);

  /// The latest accepted offer, if any (the farmer then confirms the deal).
  OfferDetail? get acceptedOffer => thread.acceptedOffer;

  /// The other side's offer waiting for [myRole]'s answer.
  OfferDetail? pendingFor(String myRole) {
    final o = thread.activeOffer;
    return o != null && o.status == 'pending' && o.proposedBy != myRole ? o : null;
  }
}

class ThreadController extends AutoDisposeFamilyAsyncNotifier<ChatState, String> {
  Timer? _poll;
  String? _myId;

  @override
  Future<ChatState> build(String threadId) async {
    ref.onDispose(() => _poll?.cancel());
    // Polling keeps both sides in step: the buyer sees the farmer accept and
    // confirm without leaving the chat.
    _poll ??= Timer.periodic(const Duration(seconds: 10), (_) => _reload());
    _myId = await currentUserId();
    return ChatState(await ListingService.getThread(threadId), myId: _myId);
  }

  Future<void> _reload() async {
    try {
      final t = await ListingService.getThread(arg);
      final before = state.valueOrNull?.thread;
      state = AsyncData(ChatState(t, myId: _myId));
      // A status change made by the other side (accept, deal) shows in the lists too.
      if (before != null && (before.status != t.status || before.activeOffer?.id != t.activeOffer?.id)) {
        refreshMarketActivity(ref.invalidate);
      }
    } catch (_) {
      // keep showing what we have; the next poll tries again
    }
  }

  /// Runs [action]; returns null on success, else the error (screens word it).
  /// [lists]: the action changes what negotiation/deal lists show.
  Future<Object?> _act(Future<void> Function() action, {bool lists = true}) async {
    final current = state.valueOrNull;
    if (current != null) state = AsyncData(current.copyWith(busy: true));
    try {
      await action();
      await _reload();
      if (lists) refreshMarketActivity(ref.invalidate);
      return null;
    } catch (e) {
      final now = state.valueOrNull ?? current;
      if (now != null) state = AsyncData(now.copyWith(busy: false));
      return e;
    }
  }

  Future<void> reload() => _reload();

  Future<Object?> sendText(String text) =>
      _act(() => ListingService.sendTextMessage(threadId: arg, text: text), lists: false);

  Future<Object?> sendOffer({required double price, required double quantityMaund, String? note}) => _act(
        () => ListingService.sendOffer(
          threadId: arg,
          offeredPricePkr: price,
          offeredQuantityMaund: quantityMaund,
          messageToOtherParty: note == null || note.isEmpty ? null : note,
        ),
      );

  Future<Object?> accept(String offerId) => _act(() => ListingService.acceptOffer(offerId));
  Future<Object?> reject(String offerId) => _act(() => ListingService.rejectOffer(offerId));
  Future<Object?> close() => _act(() => ListingService.closeThread(arg));
}

final threadProvider =
    AsyncNotifierProvider.autoDispose.family<ThreadController, ChatState, String>(ThreadController.new);

/// Farmer seals an accepted offer with pickup, payment and contact details
/// (only the farmer may call confirm-deal).
class ConfirmDealNotifier extends AutoDisposeFamilyAsyncNotifier<Deal?, String> {
  @override
  Future<Deal?> build(String threadId) async => null;

  Future<void> confirm({
    required String pickupAddress,
    required String paymentMethod,
    required String phone,
    String? pickupDate,
    String? paymentAccount,
    String? instructions,
  }) async {
    state = const AsyncLoading();
    state = await AsyncValue.guard(() => ListingService.confirmDeal(
          threadId: arg,
          pickupAddress: pickupAddress,
          paymentMethod: paymentMethod,
          farmerPhoneForCoordination: phone,
          preferredPickupDate: pickupDate,
          specialInstructions: Deal.composeInstructions(account: paymentAccount, notes: instructions),
        ));
    if (state.hasValue) {
      refreshMarketActivity(ref.invalidate);
      ref.invalidate(threadProvider(arg));
    }
  }
}

final confirmDealProvider =
    AsyncNotifierProvider.autoDispose.family<ConfirmDealNotifier, Deal?, String>(ConfirmDealNotifier.new);

/// Choices on the confirm-deal form (typed fields stay in the screen).
class DealForm {
  final String payment; // cash | bank_transfer | jazzcash | easypaisa
  final DateTime? pickup;
  const DealForm({this.payment = 'cash', this.pickup});
}

class DealFormNotifier extends AutoDisposeFamilyNotifier<DealForm, String> {
  @override
  DealForm build(String threadId) => const DealForm();

  void setPayment(String p) => state = DealForm(payment: p, pickup: state.pickup);
  void setPickup(DateTime d) => state = DealForm(payment: state.payment, pickup: d);
}

final dealFormProvider =
    NotifierProvider.autoDispose.family<DealFormNotifier, DealForm, String>(DealFormNotifier.new);

/// One deal on screen, with the thread it came from (crop and names) and
/// the actions each side can take.
class DealState {
  final Deal deal;
  final ThreadDetail? thread;
  final String myRole; // buyer | farmer
  final bool busy;

  /// The reported problem, when the deal is (or was) disputed.
  final Dispute? dispute;
  const DealState(this.deal, {this.thread, required this.myRole, this.busy = false, this.dispute});

  DealState copyWith({Deal? deal, bool? busy, Dispute? dispute}) => DealState(
        deal ?? this.deal,
        thread: thread,
        myRole: myRole,
        busy: busy ?? this.busy,
        dispute: dispute ?? this.dispute,
      );

  bool get isFarmer => myRole == 'farmer';
  String get otherId => isFarmer ? deal.buyerId : deal.farmerId;
  String get otherName => thread == null ? '' : (isFarmer ? thread!.buyerName : thread!.farmerName);

  /// The status I can move the deal to next, if any.
  String? get nextStatus => switch (deal.status) {
        'confirmed' when isFarmer => 'ready_for_pickup',
        'ready_for_pickup' when !isFarmer => 'picked_up',
        'picked_up' => 'completed',
        'completed_by_buyer' when isFarmer => 'completed',
        'completed_by_farmer' when !isFarmer => 'completed',
        _ => null,
      };

  bool get canCancel => deal.status == 'confirmed' || deal.status == 'ready_for_pickup';

  /// Either party may report a problem (Module 9), within 30 days.
  bool get canDispute => deal.canDispute(DateTime.now());

  /// I marked it completed; waiting for the other side.
  bool get waitingForOther =>
      (deal.status == 'completed_by_farmer' && isFarmer) || (deal.status == 'completed_by_buyer' && !isFarmer);
}

class DealController extends AutoDisposeFamilyAsyncNotifier<DealState, String> {
  @override
  Future<DealState> build(String dealId) async {
    final myId = await currentUserId();
    Deal deal;
    try {
      deal = await ListingService.getDeal(dealId);
    } catch (e) {
      // Look it up among my deals instead (by deal id, or the thread it came
      // from); if it is not there either, show why GET /deals/{id} failed.
      final mine = await ListingService.getMyDeals().catchError((_) => <Deal>[]);
      deal = mine.firstWhere((d) => d.id == dealId || d.threadId == dealId, orElse: () => throw e);
    }
    ThreadDetail? thread;
    try {
      thread = await ListingService.getThread(deal.threadId);
    } catch (_) {
      // names and crop are extras; the deal itself is what matters
    }
    final role = myId == deal.farmerId
        ? 'farmer'
        : myId == deal.buyerId
            ? 'buyer'
            : (thread?.roleOf(myId) ?? 'buyer');
    Dispute? dispute;
    if (deal.isDisputed) {
      dispute = await ListingService.getDispute(deal.id).catchError((_) => null);
    }
    return DealState(deal, thread: thread, myRole: role, dispute: dispute);
  }

  Future<Object?> _act(Future<Deal?> Function() action) async {
    final current = state.valueOrNull;
    if (current == null) return null;
    state = AsyncData(current.copyWith(busy: true));
    try {
      final updated = await action();
      state = AsyncData(current.copyWith(deal: updated ?? current.deal, busy: false));
      refreshMarketActivity(ref.invalidate);
      return null;
    } catch (e) {
      state = AsyncData(current.copyWith(busy: false));
      return e;
    }
  }

  Future<Object?> setStatus(String status) => _act(() => ListingService.updateDealStatus(arg, status));

  /// Reports a problem; the deal turns `disputed` and the other side is told.
  Future<Object?> dispute(String reason, String description) async {
    final current = state.valueOrNull;
    if (current == null) return null;
    state = AsyncData(current.copyWith(busy: true));
    try {
      final d = await ListingService.raiseDispute(dealId: arg, reason: reason, description: description);
      Deal deal;
      try {
        deal = await ListingService.getDeal(arg);
      } catch (_) {
        deal = current.deal;
      }
      state = AsyncData(DealState(deal, thread: current.thread, myRole: current.myRole, dispute: d));
      refreshMarketActivity(ref.invalidate);
      return null;
    } catch (e) {
      state = AsyncData(current.copyWith(busy: false));
      return e;
    }
  }

  Future<Object?> rate(int rating, String comment) {
    final s = state.valueOrNull;
    if (s == null) return Future.value(null);
    return _act(() async {
      await ListingService.sendDealFeedback(dealId: arg, targetUserId: s.otherId, rating: rating, comment: comment);
      return null;
    });
  }
}

final dealProvider =
    AsyncNotifierProvider.autoDispose.family<DealController, DealState, String>(DealController.new);
