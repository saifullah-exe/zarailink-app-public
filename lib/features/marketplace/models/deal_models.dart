// ============================================================
// Deal Models
// Mirrors POST /negotiations/{thread_id}/confirm-deal response
// ============================================================

class DealConfirmation {
  final String id;
  final String threadId;
  final String listingId;
  final String cropType;
  final double agreedPricePkr;
  final double agreedQuantityMaund;
  final String pickupAddress;
  final String paymentMethod;
  final String buyerPhoneForCoordination;
  final String? preferredPickupDate;
  final String? specialInstructions;
  final String status;
  final String confirmedAt;

  DealConfirmation({
    required this.id,
    required this.threadId,
    required this.listingId,
    required this.cropType,
    required this.agreedPricePkr,
    required this.agreedQuantityMaund,
    required this.pickupAddress,
    required this.paymentMethod,
    required this.buyerPhoneForCoordination,
    this.preferredPickupDate,
    this.specialInstructions,
    required this.status,
    required this.confirmedAt,
  });

  factory DealConfirmation.fromJson(Map<String, dynamic> j) => DealConfirmation(
        id:                         j['id'] as String? ?? '',
        threadId:                   j['thread_id'] as String? ?? '',
        listingId:                  j['listing_id'] as String? ?? '',
        cropType:                   j['crop_type'] as String? ?? 'Crop',
        agreedPricePkr:             (j['agreed_price_pkr'] as num? ??
                                     j['offered_price_pkr'] as num? ?? 0).toDouble(),
        agreedQuantityMaund:        (j['agreed_quantity_maund'] as num? ??
                                     j['offered_quantity_maund'] as num? ?? 0).toDouble(),
        pickupAddress:              j['pickup_address'] as String? ?? '',
        paymentMethod:              j['payment_method'] as String? ?? '',
        buyerPhoneForCoordination:  j['buyer_phone_for_coordination'] as String? ?? '',
        preferredPickupDate:        j['preferred_pickup_date'] as String?,
        specialInstructions:        j['special_instructions'] as String?,
        status:                     j['status'] as String? ?? 'confirmed',
        confirmedAt:                j['confirmed_at'] as String? ?? '',
      );

  double get totalPkr => agreedPricePkr * agreedQuantityMaund;
}
