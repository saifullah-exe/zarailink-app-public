// ============================================================
// Farm Plot Model — matches POST/GET /api/v1/users/me/farm-plots
// ============================================================

class FarmPlot {
  final String id;
  final String farmerId;
  final String plotName;
  final double? areaAcres;
  final String? soilType;
  final double? gpsLat;
  final double? gpsLng;
  final String createdAt;

  const FarmPlot({
    required this.id,
    required this.farmerId,
    required this.plotName,
    this.areaAcres,
    this.soilType,
    this.gpsLat,
    this.gpsLng,
    required this.createdAt,
  });

  factory FarmPlot.fromJson(Map<String, dynamic> json) {
    return FarmPlot(
      id:        json['id']         as String,
      farmerId:  json['farmer_id']  as String,
      plotName:  json['plot_name']  as String,
      areaAcres: (json['area_acres'] as num?)?.toDouble(),
      soilType:  json['soil_type']  as String?,
      gpsLat:    (json['gps_lat']   as num?)?.toDouble(),
      gpsLng:    (json['gps_lng']   as num?)?.toDouble(),
      createdAt: json['created_at'] as String,
    );
  }

  Map<String, dynamic> toJson() => {
    'plot_name':  plotName,
    if (areaAcres != null) 'area_acres': areaAcres,
    if (soilType  != null) 'soil_type':  soilType,
    if (gpsLat    != null) 'gps_lat':    gpsLat,
    if (gpsLng    != null) 'gps_lng':    gpsLng,
  };
}
