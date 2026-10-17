import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../models/deal_models.dart';
import '../models/negotiation_models.dart';
import '../services/listing_services.dart';
import 'marketplace_providers.dart';

/// A negotiation thread on screen, plus whether an action is running.
class ChatState {
  final ThreadDetail thread;
  final bool busy;
  const ChatState(this.thread, {this.busy = false});

  bool get open => thread.status == 'open' || thread.status == 'active';
  bool get sold => thread.listingStatus == 'sold';

  /// The latest accepted offer, if any (the buyer then confirms the deal).
  OfferDetail? get acceptedOffer {
    for (final m in thread.messages.reversed) {
      if (m.messageType == 'offer' && m.offer?.status == 'accepted') return m.offer;
    }
    return thread.activeOffer?.status == 'accepted' ? thread.activeOffer : null;
  }

  /// The other side's offer waiting for [myRole]'s answer.
  OfferDetail? pendingFor(String myRole) {
    final o = thread.activeOffer;
    return o != null && o.status == 'pending' && o.proposedBy != myRole ? o : null;
  }
}

class ThreadController extends AutoDisposeFamilyAsyncNotifier<ChatState, String> {
  Timer? _poll;

  @override
  Future<ChatState> build(String threadId) async {
    ref.onDispose(() => _poll?.cancel());
    _poll ??= Timer.periodic(const Duration(seconds: 10), (_) => _reload());
    return ChatState(await ListingService.getThread(threadId));
  }

  Future<void> _reload() async {
    try {
      final t = await ListingService.getThread(arg);
      state = AsyncData(ChatState(t));
    } catch (_) {
      // keep showing what we have; the next poll tries again
    }
  }

  /// Runs [action]; returns null on success or the error message.
  Future<String?> _act(Future<void> Function() action) async {
    final current = state.valueOrNull;
    if (current != null) state = AsyncData(ChatState(current.thread, busy: true));
    try {
      await action();
      await _reload();
      ref.invalidate(myThreadsProvider);
      ref.invalidate(incomingBidsProvider);
      return null;
    } catch (e) {
      if (current != null) state = AsyncData(ChatState(state.valueOrNull?.thread ?? current.thread));
      return e.toString().replaceFirst('Exception: ', '');
    }
  }

  Future<String?> sendText(String text) => _act(() => ListingService.sendTextMessage(threadId: arg, text: text));

  Future<String?> sendOffer({required double price, required double quantityMaund, String? note}) => _act(
        () => ListingService.sendOffer(
          threadId: arg,
          offeredPricePkr: price,
          offeredQuantityMaund: quantityMaund,
          messageToOtherParty: note == null || note.isEmpty ? null : note,
        ),
      );

  Future<String?> accept(String offerId) => _act(() => ListingService.acceptOffer(offerId));
  Future<String?> reject(String offerId) => _act(() => ListingService.rejectOffer(offerId));
  Future<String?> close() => _act(() => ListingService.closeThread(arg));
}

final threadProvider =
    AsyncNotifierProvider.autoDispose.family<ThreadController, ChatState, String>(ThreadController.new);

/// Buyer seals an accepted offer with pickup and payment details.
class ConfirmDealNotifier extends AutoDisposeFamilyAsyncNotifier<DealConfirmation?, String> {
  @override
  Future<DealConfirmation?> build(String threadId) async => null;

  Future<void> confirm({
    required String pickupAddress,
    required String paymentMethod,
    required String phone,
    String? pickupDate,
    String? instructions,
  }) async {
    state = const AsyncLoading();
    state = await AsyncValue.guard(() => ListingService.confirmDeal(
          threadId: arg,
          pickupAddress: pickupAddress,
          paymentMethod: paymentMethod,
          buyerPhoneForCoordination: phone,
          preferredPickupDate: pickupDate,
          specialInstructions: instructions,
        ));
    if (state.hasValue) {
      ref.invalidate(myThreadsProvider);
      ref.invalidate(myOrdersProvider);
    }
  }
}

final confirmDealProvider =
    AsyncNotifierProvider.autoDispose.family<ConfirmDealNotifier, DealConfirmation?, String>(ConfirmDealNotifier.new);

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
