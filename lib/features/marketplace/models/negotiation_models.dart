import 'json_num.dart';

/// Where a negotiation stands, seen from one side of it.
enum NegotiationStage {
  /// Thread open, nobody has offered yet.
  noOffer,

  /// The other side's offer is waiting for my answer.
  awaitingMe,

  /// My offer is waiting for the other side.
  awaitingThem,

  /// An offer was accepted; the farmer now confirms pickup and payment
  /// (POST /negotiations/{id}/confirm-deal, farmer only).
  accepted,

  /// The farmer confirmed: a Deal exists (thread.dealId).
  dealMade,

  closed,
}

/// Summary row shown in the "My Threads" list (GET /negotiations/mine/).
class ThreadSummary {
  final String id;
  final String listingId;
  final String cropType;
  final String? imageUrl;
  final String? otherPartyId;
  final String otherPartyName;
  final String? otherPartyRole; // farmer | buyer
  final String status; // active | deal_made | closed_by_buyer | closed_by_seller
  final String? lastMessagePreview;
  final int unreadCount;
  final String? dealId;

  /// Time of the last message (or creation), for sorting.
  final String updatedAt;

  ThreadSummary({
    required this.id,
    required this.listingId,
    required this.cropType,
    this.imageUrl,
    this.otherPartyId,
    required this.otherPartyName,
    this.otherPartyRole,
    required this.status,
    this.lastMessagePreview,
    this.unreadCount = 0,
    this.dealId,
    required this.updatedAt,
  });

  factory ThreadSummary.fromJson(Map<String, dynamic> j) => ThreadSummary(
        id:                 j['id'] as String,
        listingId:          j['listing_id'] as String,
        cropType:           (j['listing_crop_type'] as String?) ?? (j['crop_type'] as String?) ?? 'Crop',
        imageUrl:           (j['listing_image_url'] as String?) ?? j['image_url'] as String?,
        otherPartyId:       j['other_party_id'] as String?,
        otherPartyName:     (j['other_party_name'] as String?) ??
                            (j['buyer_name'] as String?) ??
                            (j['farmer_name'] as String?) ??
                            'Unknown',
        otherPartyRole:     j['other_party_role'] as String?,
        status:             j['status'] as String,
        lastMessagePreview: j['last_message_preview'] as String?,
        unreadCount:        numOr(j['unread_count']).toInt(),
        dealId:             j['deal_id'] as String?,
        updatedAt:          (j['last_message_at'] as String?) ??
                            (j['updated_at'] as String?) ??
                            (j['created_at'] as String?) ??
                            '',
      );

  bool get isActive => status == 'active' || status == 'open';

  /// I sell in this thread when the other side is the buyer.
  bool get iAmSeller => otherPartyRole == 'buyer';
}

/// A single offer inside a thread message.
class OfferDetail {
  final String id;
  final String? proposerId;
  final String? proposerName;
  final double offeredPricePkr;
  final double offeredQuantityMaund;
  final String status; // pending | accepted | rejected | superseded

  /// Side that made the offer: buyer | farmer. Resolved from proposer_id
  /// against the thread's seller_id.
  final String proposedBy;
  final String createdAt;

  OfferDetail({
    required this.id,
    this.proposerId,
    this.proposerName,
    required this.offeredPricePkr,
    required this.offeredQuantityMaund,
    required this.status,
    required this.proposedBy,
    this.createdAt = '',
  });

  factory OfferDetail.fromJson(Map<String, dynamic> j, {String? sellerId}) {
    final proposer = j['proposer_id'] as String?;
    return OfferDetail(
      id:                    j['id'] as String,
      proposerId:            proposer,
      proposerName:          j['proposer_name'] as String?,
      offeredPricePkr:       numOr(j['offered_price_pkr']),
      offeredQuantityMaund:  numOr(j['offered_quantity_maund']),
      status:                j['status'] as String,
      proposedBy:            (j['proposed_by'] as String?) ??
                             (proposer != null && proposer == sellerId ? 'farmer' : 'buyer'),
      createdAt:             (j['created_at'] as String?) ?? '',
    );
  }

  OfferDetail withStatus(String s) => OfferDetail(
        id: id,
        proposerId: proposerId,
        proposerName: proposerName,
        offeredPricePkr: offeredPricePkr,
        offeredQuantityMaund: offeredQuantityMaund,
        status: s,
        proposedBy: proposedBy,
        createdAt: createdAt,
      );

  double get total => offeredPricePkr * offeredQuantityMaund;
}

/// A single message inside a thread.
class ThreadMessage {
  final String id;
  final String? senderId;
  final String? senderName;
  final String senderRole; // buyer | farmer
  final String messageType; // text | voice | offer | offer_accepted | offer_rejected | deal_confirmed | thread_closed
  final String? textContent;
  final String? audioUrl;
  final OfferDetail? offer;
  final String createdAt;

  /// Written by ZaraiAgent for the farmer (sender_role is then `farmer`).
  final bool byAgent;

  ThreadMessage({
    required this.id,
    this.senderId,
    this.senderName,
    required this.senderRole,
    required this.messageType,
    this.textContent,
    this.audioUrl,
    this.offer,
    required this.createdAt,
    this.byAgent = false,
  });

  factory ThreadMessage.fromJson(Map<String, dynamic> j, {String? sellerId}) => ThreadMessage(
        id:          j['id'] as String,
        senderId:    j['sender_id'] as String?,
        senderName:  j['sender_name'] as String?,
        senderRole:  (j['sender_role'] as String?) ?? 'system',
        messageType: (j['message_type'] as String?) ?? 'text',
        textContent: j['text_content'] as String?,
        audioUrl:    j['audio_url'] as String?,
        offer:       j['offer'] != null
                         ? OfferDetail.fromJson(j['offer'] as Map<String, dynamic>, sellerId: sellerId)
                         : null,
        createdAt:   (j['created_at'] as String?) ?? '',
        byAgent:     j['by_agent'] == true,
      );
}

/// Full thread detail (messages + active offer), GET /negotiations/{id}.
class ThreadDetail {
  final String id;
  final String listingId;
  final String cropType;
  final String? imageUrl;
  final double? listingPrice;
  final double? listingAvailableMaund;
  final double? listingMinOrderMaund;
  final String? buyerId;
  final String buyerName;
  final String? sellerId;
  final String farmerName;
  final String status;
  final String? dealId;
  /// Listing's own status (e.g. 'sold'); null if the API doesn't send it.
  final String? listingStatus;
  final List<ThreadMessage> messages;

  /// The pending offer, or null.
  final OfferDetail? activeOffer;
  final String createdAt;

  ThreadDetail({
    required this.id,
    required this.listingId,
    required this.cropType,
    this.imageUrl,
    this.listingPrice,
    this.listingAvailableMaund,
    this.listingMinOrderMaund,
    this.buyerId,
    required this.buyerName,
    this.sellerId,
    required this.farmerName,
    required this.status,
    this.dealId,
    this.listingStatus,
    required this.messages,
    this.activeOffer,
    this.createdAt = '',
  });

  factory ThreadDetail.fromJson(Map<String, dynamic> j) {
    final sellerId = j['seller_id'] as String?;
    return ThreadDetail(
      id:                    j['id'] as String,
      listingId:             j['listing_id'] as String,
      cropType:              (j['listing_crop_type'] as String?) ?? (j['crop_type'] as String?) ?? 'Crop',
      imageUrl:              (j['listing_image_url'] as String?) ?? j['image_url'] as String?,
      listingPrice:          numOrNull(j['listing_unit_price_pkr']),
      listingAvailableMaund: numOrNull(j['listing_quantity_available_maund']),
      listingMinOrderMaund:  numOrNull(j['listing_min_partition_size_maund']),
      buyerId:               j['buyer_id'] as String?,
      buyerName:             (j['buyer_name'] as String?) ?? 'Buyer',
      sellerId:              sellerId,
      farmerName:            (j['seller_name'] as String?) ?? (j['farmer_name'] as String?) ?? 'Farmer',
      status:                j['status'] as String,
      dealId:                j['deal_id'] as String?,
      listingStatus:         (j['listing_status'] as String?) ??
                             (j['listing'] is Map ? j['listing']['status'] as String? : null),
      messages:              ((j['messages'] as List?) ?? [])
                                 .map((m) => ThreadMessage.fromJson(m as Map<String, dynamic>, sellerId: sellerId))
                                 .toList(),
      activeOffer:           j['active_offer'] != null
                                 ? OfferDetail.fromJson(j['active_offer'] as Map<String, dynamic>, sellerId: sellerId)
                                 : null,
      createdAt:             (j['created_at'] as String?) ?? '',
    );
  }

  bool get isActive => status == 'active' || status == 'open';
  bool get isClosed => status.startsWith('closed');

  /// My side in this thread, from my user id; [fallback] when unknown.
  String roleOf(String? myId, {String fallback = 'buyer'}) {
    if (myId != null && myId.isNotEmpty) {
      if (myId == sellerId) return 'farmer';
      if (myId == buyerId) return 'buyer';
    }
    return fallback;
  }

  /// The offer that was accepted and not yet replaced by a newer one.
  /// Reads both the offer's own status and the "offer_accepted" system
  /// message, so it works whichever the backend updates.
  OfferDetail? get acceptedOffer {
    if (activeOffer?.status == 'pending') return null;
    var sawAcceptNotice = false;
    for (final m in messages.reversed) {
      if (m.messageType == 'offer_accepted') {
        if (m.offer != null) return m.offer!.withStatus('accepted');
        sawAcceptNotice = true;
        continue;
      }
      final o = m.offer;
      if (m.messageType != 'offer' || o == null) continue;
      if (o.status == 'accepted' || sawAcceptNotice) return o.withStatus('accepted');
      if (o.status == 'pending') return null;
      // rejected / superseded: an older offer may still be the accepted one
    }
    return null;
  }

  /// Most recent offer of any status (for summaries).
  OfferDetail? get latestOffer {
    if (activeOffer != null) return activeOffer;
    final accepted = acceptedOffer;
    if (accepted != null) return accepted;
    for (final m in messages.reversed) {
      if (m.offer != null) return m.offer;
    }
    return null;
  }

  NegotiationStage stageFor(String myRole) {
    if (status == 'deal_made') return NegotiationStage.dealMade;
    if (isClosed) return NegotiationStage.closed;
    final pending = activeOffer;
    if (pending != null && pending.status == 'pending') {
      return pending.proposedBy == myRole ? NegotiationStage.awaitingThem : NegotiationStage.awaitingMe;
    }
    if (acceptedOffer != null) return NegotiationStage.accepted;
    return NegotiationStage.noOffer;
  }
}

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
        quantityMaund:            numOr(j['quantity_maund']),
        quantityAvailableMaund:   numOr(j['quantity_available_maund'] ?? j['quantity_maund']),
        minPartitionSizeMaund:    numOr(j['min_partition_size_maund'], 1),
        unitPricePkr:             numOr(j['unit_price_pkr']),
        qualityGrade:             j['quality_grade'] as String,
        description:              j['description'] as String?,
        imageUrl:                 j['image_url'] as String?,
        pickupLocation:           j['pickup_location'] as String?,
        farmerName:               j['farmer_name'] as String?,
        farmerReliabilityScore:   numOrNull(j['farmer_reliability_score']),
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
