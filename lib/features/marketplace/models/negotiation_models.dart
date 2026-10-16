// ============================================================
// Negotiation / Thread Models
// Mirrors the /negotiations API responses
// ============================================================

/// Summary row shown in the "My Threads" list.
class ThreadSummary {
  final String id;
  final String listingId;
  final String cropType;
  final String? imageUrl;
  final String otherPartyName;
  final String status; // open | closed_by_buyer | closed_by_seller | deal_made
  final String? lastMessagePreview;
  final String updatedAt;

  ThreadSummary({
    required this.id,
    required this.listingId,
    required this.cropType,
    this.imageUrl,
    required this.otherPartyName,
    required this.status,
    this.lastMessagePreview,
    required this.updatedAt,
  });

  factory ThreadSummary.fromJson(Map<String, dynamic> j) => ThreadSummary(
        id:                 j['id'] as String,
        listingId:          j['listing_id'] as String,
        cropType:           (j['crop_type'] as String?) ?? 'Crop',
        imageUrl:           j['image_url'] as String?,
        otherPartyName:     (j['other_party_name'] as String?) ??
                            (j['buyer_name'] as String?) ??
                            (j['farmer_name'] as String?) ??
                            'Unknown',
        status:             j['status'] as String,
        lastMessagePreview: j['last_message_preview'] as String?,
        updatedAt:          (j['updated_at'] as String?) ?? '',
      );
}

/// A single offer inside a thread message.
class OfferDetail {
  final String id;
  final double offeredPricePkr;
  final double offeredQuantityMaund;
  final String status; // pending | accepted | rejected
  final String proposedBy; // buyer | farmer

  OfferDetail({
    required this.id,
    required this.offeredPricePkr,
    required this.offeredQuantityMaund,
    required this.status,
    required this.proposedBy,
  });

  factory OfferDetail.fromJson(Map<String, dynamic> j) => OfferDetail(
        id:                    j['id'] as String,
        offeredPricePkr:       (j['offered_price_pkr'] as num).toDouble(),
        offeredQuantityMaund:  (j['offered_quantity_maund'] as num).toDouble(),
        status:                j['status'] as String,
        proposedBy:            (j['proposed_by'] as String?) ?? 'buyer',
      );
}

/// A single message inside a thread.
class ThreadMessage {
  final String id;
  final String senderRole; // buyer | farmer | system | agent
  final String messageType; // text | voice | offer | system
  final String? textContent;
  final String? audioUrl;
  final OfferDetail? offer;
  final String createdAt;

  ThreadMessage({
    required this.id,
    required this.senderRole,
    required this.messageType,
    this.textContent,
    this.audioUrl,
    this.offer,
    required this.createdAt,
  });

  factory ThreadMessage.fromJson(Map<String, dynamic> j) => ThreadMessage(
        id:          j['id'] as String,
        senderRole:  (j['sender_role'] as String?) ?? 'system',
        messageType: (j['message_type'] as String?) ?? 'text',
        textContent: j['text_content'] as String?,
        audioUrl:    j['audio_url'] as String?,
        offer:       j['offer'] != null
                         ? OfferDetail.fromJson(j['offer'] as Map<String, dynamic>)
                         : null,
        createdAt:   (j['created_at'] as String?) ?? '',
      );
}

/// Full thread detail (messages + active offer).
class ThreadDetail {
  final String id;
  final String listingId;
  final String cropType;
  final String? imageUrl;
  final String buyerName;
  final String farmerName;
  final String status;
  /// Listing's own status (e.g. 'sold'); null if the API doesn't send it.
  final String? listingStatus;
  final List<ThreadMessage> messages;
  final OfferDetail? activeOffer;

  ThreadDetail({
    required this.id,
    required this.listingId,
    required this.cropType,
    this.imageUrl,
    required this.buyerName,
    required this.farmerName,
    required this.status,
    this.listingStatus,
    required this.messages,
    this.activeOffer,
  });

  factory ThreadDetail.fromJson(Map<String, dynamic> j) => ThreadDetail(
        id:            j['id'] as String,
        listingId:     j['listing_id'] as String,
        cropType:      (j['crop_type'] as String?) ?? 'Crop',
        imageUrl:      j['image_url'] as String?,
        buyerName:     (j['buyer_name'] as String?) ?? 'Buyer',
        farmerName:    (j['farmer_name'] as String?) ?? 'Farmer',
        status:        j['status'] as String,
        listingStatus: (j['listing_status'] as String?) ?? (j['listing'] != null ? j['listing']['status'] as String? : null),
        messages:      ((j['messages'] as List?) ?? [])
                           .map((m) => ThreadMessage.fromJson(m as Map<String, dynamic>))
                           .toList(),
        activeOffer:   j['active_offer'] != null
                           ? OfferDetail.fromJson(j['active_offer'] as Map<String, dynamic>)
                           : null,
      );
}

// ============================================================
// Market Browse Models
// Mirrors GET /market/listings → ListingBrowseResponse
// ============================================================

class MarketListing {
  final String id;
  final String cropType;
  final String? variety;
  final String category;
  final double quantityMaund;
  final double quantityAvailableMaund;
  final double minPartitionSizeMaund;
  final double unitPricePkr;
  final String qualityGrade;
  final String? description;
  final String? imageUrl;
  final String? pickupLocation;
  final String? farmerName;
  final double? farmerReliabilityScore;
  final bool agentAutoNegotiate;
  final String status;
  final String createdAt;

  MarketListing({
    required this.id,
    required this.cropType,
    this.variety,
    required this.category,
    required this.quantityMaund,
    required this.quantityAvailableMaund,
    required this.minPartitionSizeMaund,
    required this.unitPricePkr,
    required this.qualityGrade,
    this.description,
    this.imageUrl,
    this.pickupLocation,
    this.farmerName,
    this.farmerReliabilityScore,
    required this.agentAutoNegotiate,
    required this.status,
    required this.createdAt,
  });

  factory MarketListing.fromJson(Map<String, dynamic> j) => MarketListing(
        id:                       j['id'] as String,
        cropType:                 j['crop_type'] as String,
        variety:                  j['variety'] as String?,
        category:                 j['category'] as String,
        quantityMaund:            (j['quantity_maund'] as num).toDouble(),
        quantityAvailableMaund:   (j['quantity_available_maund'] as num? ?? j['quantity_maund'] as num).toDouble(),
        minPartitionSizeMaund:    (j['min_partition_size_maund'] as num? ?? 1).toDouble(),
        unitPricePkr:             (j['unit_price_pkr'] as num).toDouble(),
        qualityGrade:             j['quality_grade'] as String,
        description:              j['description'] as String?,
        imageUrl:                 j['image_url'] as String?,
        pickupLocation:           j['pickup_location'] as String?,
        farmerName:               j['farmer_name'] as String?,
        farmerReliabilityScore:   (j['farmer_reliability_score'] as num?)?.toDouble(),
        agentAutoNegotiate:       j['agent_auto_negotiate'] as bool? ?? false,
        status:                   j['status'] as String? ?? 'active',
        createdAt:                j['created_at'] as String? ?? '',
      );

  /// Display name: "Crop (Variety)" or just "Crop"
  String get displayName =>
      variety != null ? '$cropType ($variety)' : cropType;

  String get formattedPrice =>
      'Rs. ${unitPricePkr.toStringAsFixed(0)} / maund';
}

class MarketBrowseResponse {
  final List<MarketListing> items;
  final int total;
  final int page;
  final int limit;

  MarketBrowseResponse({
    required this.items,
    required this.total,
    required this.page,
    required this.limit,
  });

  factory MarketBrowseResponse.fromJson(Map<String, dynamic> j) =>
      MarketBrowseResponse(
        items: ((j['items'] as List?) ?? [])
            .map((i) => MarketListing.fromJson(i as Map<String, dynamic>))
            .toList(),
        total: j['total'] as int? ?? 0,
        page:  j['page']  as int? ?? 1,
        limit: j['limit'] as int? ?? 20,
      );
}
