import 'package:flutter_test/flutter_test.dart';
import 'package:zarailink_app/features/marketplace/models/deal_models.dart';
import 'package:zarailink_app/features/marketplace/models/negotiation_models.dart';
import 'package:zarailink_app/features/marketplace/models/order_models.dart';
import 'package:zarailink_app/features/marketplace/providers/thread_provider.dart';

// Shapes follow docs/backend/01-api-reference-full.md §8–9 (ThreadDetail, Offer, Deal).
const buyer = 'buyer-1', farmer = 'farmer-1';

Map<String, dynamic> offer(String id, String proposer, String status, {double price = 4000}) => {
      'id': id,
      'thread_id': 't1',
      'proposer_id': proposer,
      'proposer_name': proposer == buyer ? 'Bilal' : 'Fazal',
      'offered_price_pkr': price,
      'offered_quantity_maund': 20,
      'status': status,
      'created_at': '2026-10-17T07:47:08.345',
    };

Map<String, dynamic> msg(String id, String type, {Map<String, dynamic>? withOffer, String role = 'buyer'}) => {
      'id': id,
      'thread_id': 't1',
      'sender_id': role == 'buyer' ? buyer : farmer,
      'sender_name': role == 'buyer' ? 'Bilal' : 'Fazal',
      'sender_role': role,
      'message_type': type,
      'text_content': null,
      'offer': withOffer,
      'created_at': '2026-10-17T07:47:08.345',
    };

ThreadDetail thread({String status = 'active', List<Map<String, dynamic>> messages = const [], Map<String, dynamic>? active, String? dealId}) =>
    ThreadDetail.fromJson({
      'id': 't1',
      'listing_id': 'l1',
      'listing_crop_type': 'Wheat',
      'listing_unit_price_pkr': 4200,
      'listing_quantity_available_maund': 100,
      'listing_min_partition_size_maund': 10,
      'listing_image_url': null,
      'buyer_id': buyer,
      'buyer_name': 'Bilal',
      'seller_id': farmer,
      'seller_name': 'Fazal',
      'status': status,
      'deal_id': dealId,
      'messages': messages,
      'active_offer': active,
      'created_at': '2026-10-17T07:00:00',
    });

void main() {
  group('ThreadDetail reads the API fields', () {
    test('crop, names and seller come from listing_* / seller_*', () {
      final t = thread();
      expect(t.cropType, 'Wheat');
      expect(t.farmerName, 'Fazal');
      expect(t.sellerId, farmer);
      expect(t.listingPrice, 4200);
    });

    test('who made an offer comes from proposer_id, not a default', () {
      final t = thread(active: offer('o1', farmer, 'pending'));
      expect(t.activeOffer!.proposedBy, 'farmer');
      expect(thread(active: offer('o1', buyer, 'pending')).activeOffer!.proposedBy, 'buyer');
    });

    test('my side comes from my user id', () {
      expect(thread().roleOf(farmer), 'farmer');
      expect(thread().roleOf(buyer), 'buyer');
      expect(thread().roleOf(null, fallback: 'farmer'), 'farmer');
    });
  });

  group('stages', () {
    test("buyer's pending offer: farmer must reply, buyer waits", () {
      final t = thread(active: offer('o1', buyer, 'pending'), messages: [msg('m1', 'offer', withOffer: offer('o1', buyer, 'pending'))]);
      expect(t.stageFor('farmer'), NegotiationStage.awaitingMe);
      expect(t.stageFor('buyer'), NegotiationStage.awaitingThem);
    });

    test("farmer's counter: the buyer can answer it", () {
      final t = thread(active: offer('o2', farmer, 'pending'));
      expect(t.stageFor('buyer'), NegotiationStage.awaitingMe);
      expect(ChatState(t, myId: buyer).pendingFor('buyer')?.id, 'o2');
      expect(ChatState(t, myId: farmer).pendingFor('farmer'), isNull);
    });

    test('accepted offer (status on the offer) → accepted, farmer confirms next', () {
      final t = thread(messages: [
        msg('m1', 'offer', withOffer: offer('o1', buyer, 'accepted')),
        msg('m2', 'offer_accepted', role: 'farmer'),
      ]);
      expect(t.stageFor('farmer'), NegotiationStage.accepted);
      expect(t.stageFor('buyer'), NegotiationStage.accepted);
      expect(t.acceptedOffer!.id, 'o1');
    });

    test('accepted shown even if the offer message still says pending', () {
      final t = thread(messages: [
        msg('m1', 'offer', withOffer: offer('o1', buyer, 'pending')),
        msg('m2', 'offer_accepted', role: 'farmer'),
      ]);
      expect(t.stageFor('buyer'), NegotiationStage.accepted);
      expect(t.acceptedOffer!.status, 'accepted');
    });

    test('a newer pending offer replaces an accepted one', () {
      final t = thread(
        active: offer('o2', buyer, 'pending', price: 4100),
        messages: [
          msg('m1', 'offer', withOffer: offer('o1', buyer, 'accepted')),
          msg('m2', 'offer', withOffer: offer('o2', buyer, 'pending', price: 4100)),
        ],
      );
      expect(t.acceptedOffer, isNull);
      expect(t.stageFor('farmer'), NegotiationStage.awaitingMe);
    });

    test('rejected offer → back to no offer', () {
      final t = thread(messages: [
        msg('m1', 'offer', withOffer: offer('o1', buyer, 'rejected')),
        msg('m2', 'offer_rejected', role: 'farmer'),
      ]);
      expect(t.stageFor('buyer'), NegotiationStage.noOffer);
    });

    test('deal_made and closed', () {
      expect(thread(status: 'deal_made', dealId: 'd1').stageFor('buyer'), NegotiationStage.dealMade);
      expect(thread(status: 'closed_by_buyer').stageFor('farmer'), NegotiationStage.closed);
    });
  });

  test('ThreadSummary reads listing_crop_type, deal_id and unread_count', () {
    final s = ThreadSummary.fromJson({
      'id': 't1',
      'listing_id': 'l1',
      'listing_crop_type': 'Rice',
      'listing_image_url': 'https://x/y.jpg',
      'other_party_id': buyer,
      'other_party_name': 'Bilal',
      'other_party_role': 'buyer',
      'status': 'deal_made',
      'last_message_preview': 'ok',
      'last_message_at': '2026-10-17T08:00:00',
      'unread_count': 3,
      'deal_id': 'd1',
      'created_at': '2026-10-17T07:00:00',
    });
    expect(s.cropType, 'Rice');
    expect(s.iAmSeller, isTrue);
    expect(s.unreadCount, 3);
    expect(s.dealId, 'd1');
    expect(s.updatedAt, '2026-10-17T08:00:00');
  });

  group('Deal', () {
    Deal deal(String status, {String? notes}) => Deal.fromJson({
          'id': 'd1',
          'listing_id': 'l1',
          'thread_id': 't1',
          'offer_id': 'o1',
          'farmer_id': farmer,
          'buyer_id': buyer,
          'agreed_price': 4000,
          'agreed_quantity': 20,
          'status': status,
          'pickup_address': 'Gate 3',
          'preferred_pickup_date': '2026-10-20',
          'payment_method': 'jazzcash',
          'farmer_phone_for_coordination': '+923001234567',
          'special_instructions': notes,
          'confirmed_at': '2026-10-17T09:00:00',
          'updated_at': null,
        });

    test('reads the confirm-deal / GET /deals shape', () {
      final d = deal('confirmed');
      expect(d.total, 80000);
      expect(d.farmerPhone, '+923001234567');
      expect(d.stepsDone, 1);
    });

    test('payment account round-trips through special_instructions', () {
      final text = Deal.composeInstructions(account: '03001234567 (Fazal)', notes: 'Bring bags');
      final d = deal('confirmed', notes: text);
      expect(d.paymentAccount, '03001234567 (Fazal)');
      expect(d.notes, 'Bring bags');
      expect(deal('confirmed', notes: 'Just notes').paymentAccount, isNull);
      expect(Deal.composeInstructions(), isNull);
    });

    test('each side gets the right next step', () {
      DealState s(String status, String role) => DealState(deal(status), myRole: role);
      expect(s('confirmed', 'farmer').nextStatus, 'ready_for_pickup');
      expect(s('confirmed', 'buyer').nextStatus, isNull);
      expect(s('ready_for_pickup', 'buyer').nextStatus, 'picked_up');
      expect(s('picked_up', 'farmer').nextStatus, 'completed');
      expect(s('completed_by_farmer', 'buyer').nextStatus, 'completed');
      expect(s('completed_by_farmer', 'farmer').waitingForOther, isTrue);
      expect(s('completed', 'buyer').nextStatus, isNull);
      expect(s('ready_for_pickup', 'farmer').canCancel, isTrue);
      expect(s('picked_up', 'buyer').canCancel, isFalse);
      expect(s('confirmed', 'buyer').otherId, farmer);
    });
  });

  test('my-orders: confirmed, completed and cancelled lists', () {
    final r = MyOrdersResponse.fromJson({
      'confirmed_orders': [
        {'id': 'd1', 'listing_id': 'l1', 'crop_type': 'Wheat', 'agreed_price': 4000, 'agreed_quantity': 20, 'status': 'ready_for_pickup', 'confirmed_at': '', 'farmer_contact': '+923001234567', 'farmer_name': 'Fazal'},
      ],
      'completed_orders': [],
      'cancelled_orders': [
        {'id': 'd2', 'listing_id': 'l2', 'crop_type': 'Rice', 'agreed_price': 3000, 'agreed_quantity': 10, 'status': 'cancelled', 'confirmed_at': '', 'farmer_contact': '', 'farmer_name': 'Ali'},
      ],
    });
    expect(r.confirmedOrders.single.status, 'ready_for_pickup');
    expect(r.cancelledOrders.single.id, 'd2');
    expect(Deal.stepsFor('ready_for_pickup'), 2);
  });
}
