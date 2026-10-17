/// A buyer's deal as GET /market/my-orders returns it. [id] is the deal id.
class ConfirmedOrder {
  final String id;
  final String listingId;
  final String cropType;
  final double agreedPrice;
  final double agreedQuantity;
  final String status; // a Deal status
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
  /// Every in-progress deal (confirmed … completed_by_*).
  final List<ConfirmedOrder> confirmedOrders;
  final List<ConfirmedOrder> completedOrders;
  final List<ConfirmedOrder> cancelledOrders;

  MyOrdersResponse({
    required this.confirmedOrders,
    required this.completedOrders,
    required this.cancelledOrders,
  });

  static List<ConfirmedOrder> _list(dynamic raw) =>
      (raw as List?)?.map((o) => ConfirmedOrder.fromJson(o as Map<String, dynamic>)).toList() ?? [];

  factory MyOrdersResponse.fromJson(Map<String, dynamic> json) => MyOrdersResponse(
        confirmedOrders: _list(json['confirmed_orders']),
        completedOrders: _list(json['completed_orders']),
        cancelledOrders: _list(json['cancelled_orders']),
      );
}
