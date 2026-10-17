class ListingModel {
  final String id;
  final String? farmerId;
  final String cropType;
  final String? variety;
  final String category;
  final double quantityMaund;
  final double quantityAvailableMaund;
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
    double? quantityAvailableMaund,
    required this.unitPricePkr,
    required this.qualityGrade,
    this.description,
    this.imageUrl,
    this.expectedHarvestDt,
    this.pickupLocation,
    required this.status,
    required this.zaraiAgentActive,
    required this.createdAt,
  }) : quantityAvailableMaund = quantityAvailableMaund ?? quantityMaund;

  factory ListingModel.fromJson(Map<String, dynamic> json) {
    return ListingModel(
      id: json['id'] as String,
      farmerId: json['farmer_id'] as String?,
      cropType: json['crop_type'] as String,
      variety: json['variety'] as String?,
      category: json['category'] as String,
      quantityMaund: (json['quantity_maund'] as num).toDouble(),
      quantityAvailableMaund: (json['quantity_available_maund'] as num?)?.toDouble(),
      unitPricePkr: (json['unit_price_pkr'] as num).toDouble(),
      qualityGrade: json['quality_grade'] as String,
      description: json['description'] as String?,
      imageUrl: json['image_url'] as String?,
      expectedHarvestDt: json['expected_harvest_dt'] as String?,
      pickupLocation: json['pickup_location'] as String?,
      status: json['status'] as String,
      zaraiAgentActive: json['agent_auto_negotiate'] as bool? ?? json['zarai_agent_active'] as bool? ?? false,
      createdAt: json['created_at'] as String,
    );
  }
}
