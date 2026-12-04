import 'json_num.dart';

/// A confirmed deal (POST /negotiations/{id}/confirm-deal, GET /deals/{id}).
///
/// Status: confirmed → ready_for_pickup (farmer) → picked_up (buyer) →
/// completed_by_farmer | completed_by_buyer → completed. cancelled is allowed
/// from confirmed or ready_for_pickup. disputed: a party flagged a problem
/// (POST /deals/{id}/dispute); the deal is frozen until an admin decides.
class Deal {
  final String id;
  final String listingId;
  final String threadId;
  final String? offerId;
  final String farmerId;
  final String buyerId;
  final double agreedPrice;
  final double agreedQuantity;
  final String status;
  final String pickupAddress;
  final String? preferredPickupDate;
  final String paymentMethod; // cash | bank_transfer | jazzcash | easypaisa
  final String farmerPhone;
  final String? specialInstructions;
  final String confirmedAt;
  final String? updatedAt;

  Deal({
    required this.id,
    required this.listingId,
    required this.threadId,
    this.offerId,
    required this.farmerId,
    required this.buyerId,
    required this.agreedPrice,
    required this.agreedQuantity,
    required this.status,
    required this.pickupAddress,
    this.preferredPickupDate,
    required this.paymentMethod,
    required this.farmerPhone,
    this.specialInstructions,
    required this.confirmedAt,
    this.updatedAt,
  });

  factory Deal.fromJson(Map<String, dynamic> j) => Deal(
        id:                  j['id'] as String? ?? '',
        listingId:           j['listing_id'] as String? ?? '',
        threadId:            j['thread_id'] as String? ?? '',
        offerId:             j['offer_id'] as String?,
        farmerId:            j['farmer_id'] as String? ?? '',
        buyerId:             j['buyer_id'] as String? ?? '',
        agreedPrice:         numOr(j['agreed_price'], 0),
        agreedQuantity:      numOr(j['agreed_quantity'], 0),
        status:              j['status'] as String? ?? 'confirmed',
        pickupAddress:       j['pickup_address'] as String? ?? '',
        preferredPickupDate: j['preferred_pickup_date'] as String?,
        paymentMethod:       j['payment_method'] as String? ?? 'cash',
        farmerPhone:         j['farmer_phone_for_coordination'] as String? ?? '',
        specialInstructions: j['special_instructions'] as String?,
        confirmedAt:         j['confirmed_at'] as String? ?? '',
        updatedAt:           j['updated_at'] as String?,
      );

  double get total => agreedPrice * agreedQuantity;

  bool get isFinished => status == 'completed' || status == 'cancelled';
  bool get isCancelled => status == 'cancelled';
  bool get isDisputed => status == 'disputed';

  /// A problem can be reported up to 30 days after confirmation, while the
  /// deal is not completed, cancelled or already disputed.
  bool canDispute(DateTime now) {
    if (isFinished || isDisputed) return false;
    final at = DateTime.tryParse(confirmedAt.endsWith('Z') ? confirmedAt : '${confirmedAt}Z');
    return at == null || now.toUtc().difference(at).inDays <= 30;
  }

  int get stepsDone => stepsFor(status);

  /// Stages reached on the confirmed → ready → picked up → completed track.
  static int stepsFor(String status) => switch (status) {
        'confirmed' || 'cancelled' || 'disputed' => 1,
        'ready_for_pickup' => 2,
        'picked_up' || 'completed_by_farmer' || 'completed_by_buyer' => 3,
        'completed' => 4,
        _ => 1,
      };

  /// The account the buyer pays into. The API has no field for it, so the
  /// confirm form writes it as the first line of special_instructions.
  String? get paymentAccount {
    final first = (specialInstructions ?? '').split('\n').first;
    return first.startsWith(paymentAccountPrefix) ? first.substring(paymentAccountPrefix.length).trim() : null;
  }

  /// special_instructions without the payment-account line.
  String? get notes {
    final lines = (specialInstructions ?? '').split('\n');
    if (lines.isNotEmpty && lines.first.startsWith(paymentAccountPrefix)) lines.removeAt(0);
    final rest = lines.join('\n').trim();
    return rest.isEmpty ? null : rest;
  }

  static const paymentAccountPrefix = 'Payment account:';

  /// special_instructions for the confirm-deal call.
  static String? composeInstructions({String? account, String? notes}) {
    final parts = [
      if (account != null && account.trim().isNotEmpty) '$paymentAccountPrefix ${account.trim()}',
      if (notes != null && notes.trim().isNotEmpty) notes.trim(),
    ];
    return parts.isEmpty ? null : parts.join('\n');
  }
}

/// Reasons a deal party can give (POST /deals/{id}/dispute).
const disputeReasons = ['not_delivered', 'not_picked_up', 'not_paid', 'quality', 'other'];

/// A reported problem with a deal (GET /deals/{id}/dispute).
class Dispute {
  final String id;
  final String dealId;
  final String raisedById;
  final String reason;
  final String? description;
  final String status; // open | upheld | dismissed
  final String? resolutionNote;
  final String createdAt;
  final String? resolvedAt;

  const Dispute({
    required this.id,
    required this.dealId,
    required this.raisedById,
    required this.reason,
    this.description,
    required this.status,
    this.resolutionNote,
    this.createdAt = '',
    this.resolvedAt,
  });

  factory Dispute.fromJson(Map<String, dynamic> j) => Dispute(
        id: '${j['id'] ?? ''}',
        dealId: '${j['deal_id'] ?? ''}',
        raisedById: '${j['raised_by_id'] ?? ''}',
        reason: '${j['reason'] ?? 'other'}',
        description: j['description'] as String?,
        status: '${j['status'] ?? 'open'}',
        resolutionNote: j['resolution_note'] as String?,
        createdAt: '${j['created_at'] ?? ''}',
        resolvedAt: j['resolved_at'] as String?,
      );

  bool get isOpen => status == 'open' || status == 'in_review';
}
