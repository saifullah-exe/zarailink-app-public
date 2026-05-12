class ListingModel {
  final String id;
  final String? farmerId;
  final String cropType;
  final String? variety;
  final String category;
  final double quantityMaund;
  final double unitPricePkr;
  final String qualityGrade;
  final String? description;
  final String? imageUrl;
  final String? expectedHarvestDt;
  final String? pickupLocation;
  final String status; // draft | active | sold | expired
  final bool zaraiAgentActive;
  final String createdAt;

  ListingModel({
    required this.id,
    this.farmerId,
    required this.cropType,
    this.variety,
    required this.category,
    required this.quantityMaund,
    required this.unitPricePkr,
    required this.qualityGrade,
    this.description,
    this.imageUrl,
    this.expectedHarvestDt,
    this.pickupLocation,
    required this.status,
    required this.zaraiAgentActive,
    required this.createdAt,
  });

  factory ListingModel.fromJson(Map<String, dynamic> json) {
    return ListingModel(
      id: json['id'] as String,
      farmerId: json['farmer_id'] as String?,
      cropType: json['crop_type'] as String,
      variety: json['variety'] as String?,
      category: json['category'] as String,
      quantityMaund: (json['quantity_maund'] as num).toDouble(),
      unitPricePkr: (json['unit_price_pkr'] as num).toDouble(),
      qualityGrade: json['quality_grade'] as String,
      description: json['description'] as String?,
      imageUrl: json['image_url'] as String?,
      expectedHarvestDt: json['expected_harvest_dt'] as String?,
      pickupLocation: json['pickup_location'] as String?,
      status: json['status'] as String,
      zaraiAgentActive: json['zarai_agent_active'] as bool? ?? false,
      createdAt: json['created_at'] as String,
    );
  }
}

class FarmerBidModel {
  final String id;
  final String buyerId;
  final String buyerName;
  final double buyerRating;
  final int buyerReviewCount;
  final double buyerOfferPrice;
  final double? agentCounterPrice;
  final String? threadId;
  final String? offerId;
  final String status; // pending | countered | accepted | rejected
  final String? buyerMessage;
  final String? agentMessage;
  final int roundNumber;
  final String createdAt;

  FarmerBidModel({
    required this.id,
    required this.buyerId,
    required this.buyerName,
    required this.buyerRating,
    required this.buyerReviewCount,
    required this.buyerOfferPrice,
    this.agentCounterPrice,
    required this.status,
    this.buyerMessage,
    this.agentMessage,
    required this.roundNumber,
    required this.createdAt,
    this.threadId,
    this.offerId,
  });

  factory FarmerBidModel.fromJson(Map<String, dynamic> json) => FarmerBidModel(
    id:               json['id'] as String,
    buyerId:          json['buyer_id'] as String,
    buyerName:        json['buyer_name'] as String? ?? 'Unknown',
    buyerRating:      (json['buyer_rating'] as num?)?.toDouble() ?? 0.0,
    buyerReviewCount: json['buyer_review_count'] as int? ?? 0,
    buyerOfferPrice:  (json['buyer_offer_price'] as num).toDouble(),
    agentCounterPrice: json['agent_counter_price'] != null
        ? (json['agent_counter_price'] as num).toDouble()
        : null,
    status:           json['status'] as String,
    buyerMessage:     json['buyer_message'] as String?,
    agentMessage:     json['agent_message'] as String?,
    roundNumber:      json['round_number'] as int,
    createdAt:        json['created_at'] as String,
    threadId:         json['thread_id'] as String?,
    offerId:          json['offer_id'] as String?,
  );
}
