class ActiveBid {
  final String id;
  final String? buyerId;
  final int roundNumber;
  final double buyerOfferPrice;
  final double? agentCounterPrice;
  final String status; // pending | countered | accepted | rejected
  final String? buyerMessage;
  final String? agentMessage;
  final String createdAt;

  ActiveBid({
    required this.id,
    this.buyerId,
    required this.roundNumber,
    required this.buyerOfferPrice,
    this.agentCounterPrice,
    required this.status,
    this.buyerMessage,
    this.agentMessage,
    required this.createdAt,
  });

  factory ActiveBid.fromJson(Map<String, dynamic> json) => ActiveBid(
    id: json['id'] as String,
    buyerId: json['buyer_id'] as String?,
    roundNumber: json['round_number'] as int,
    buyerOfferPrice: (json['buyer_offer_price'] as num).toDouble(),
    agentCounterPrice: json['agent_counter_price'] != null
        ? (json['agent_counter_price'] as num).toDouble()
        : null,
    status: json['status'] as String,
    buyerMessage: json['buyer_message'] as String?,
    agentMessage: json['agent_message'] as String?,
    createdAt: json['created_at'] as String,
  );
}

class ConfirmedOrder {
  final String id;
  final String listingId;
  final String cropType;
  final double agreedPrice;
  final double agreedQuantity;
  final String status; // confirmed | completed
  final String confirmedAt;
  final String farmerContact;
  final String farmerName;
  final String? threadId; // negotiation thread this order came from

  ConfirmedOrder({
    required this.id,
    required this.listingId,
    required this.cropType,
    required this.agreedPrice,
    required this.agreedQuantity,
    required this.status,
    required this.confirmedAt,
    required this.farmerContact,
    required this.farmerName,
    this.threadId,
  });

  factory ConfirmedOrder.fromJson(Map<String, dynamic> json) => ConfirmedOrder(
    id:             json['id']              as String? ?? '',
    listingId:      json['listing_id']      as String? ?? '',
    cropType:       json['crop_type']       as String? ?? 'Order',
    agreedPrice:    (json['agreed_price']   as num? ?? 0).toDouble(),
    agreedQuantity: (json['agreed_quantity'] as num? ?? 0).toDouble(),
    status:         json['status']          as String? ?? 'confirmed',
    confirmedAt:    json['confirmed_at']    as String? ?? '',
    farmerContact:  json['farmer_contact']  as String? ?? '',
    farmerName:     json['farmer_name']     as String? ?? '',
    threadId:       json['thread_id']       as String?,
  );

  double get totalPrice => agreedPrice * agreedQuantity;
}

class MyOrdersResponse {
  final List<ActiveBid> activeBids;
  final List<ConfirmedOrder> confirmedOrders;
  final List<ConfirmedOrder> completedOrders;

  MyOrdersResponse({
    required this.activeBids,
    required this.confirmedOrders,
    required this.completedOrders,
  });

  factory MyOrdersResponse.fromJson(Map<String, dynamic> json) =>
      MyOrdersResponse(
        activeBids: (json['active_bids'] as List?)
                ?.map((b) => ActiveBid.fromJson(b))
                .toList() ??
            [],
        confirmedOrders: (json['confirmed_orders'] as List?)
                ?.map((o) => ConfirmedOrder.fromJson(o))
                .toList() ??
            [],
        completedOrders: (json['completed_orders'] as List?)
                ?.map((o) => ConfirmedOrder.fromJson(o))
                .toList() ??
            [],
      );
}
