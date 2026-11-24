
import 'package:zarailink_app/features/marketplace/models/json_num.dart';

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

  /// Pydantic writes the Decimal columns (area, GPS) as strings ("2.50"), so
  /// a plain `as num` cast threw after the plot was already saved and the
  /// registration screen showed an error. The body may also be wrapped in
  /// {"data": {...}} like other endpoints of this backend.
  factory FarmPlot.fromJson(Map<String, dynamic> json) {
    final j = json['data'] is Map ? Map<String, dynamic>.from(json['data'] as Map) : json;
    return FarmPlot(
      id:        '${j['id'] ?? ''}',
      farmerId:  '${j['farmer_id'] ?? j['user_id'] ?? ''}',
      plotName:  '${j['plot_name'] ?? ''}',
      areaAcres: numOrNull(j['area_acres']),
      soilType:  j['soil_type']?.toString(),
      gpsLat:    numOrNull(j['gps_lat']),
      gpsLng:    numOrNull(j['gps_lng']),
      createdAt: '${j['created_at'] ?? ''}',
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
