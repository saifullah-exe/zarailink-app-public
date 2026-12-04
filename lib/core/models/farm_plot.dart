
import 'package:zarailink_app/features/marketplace/models/json_num.dart';

/// The crop sown on a plot right now (one active crop per plot, §19.3).
class PlotActiveCrop {
  final String cropId;
  final String cropType;
  final String? variety;
  final String? sowingDate;
  final String? growthStage;

  const PlotActiveCrop({required this.cropId, required this.cropType, this.variety, this.sowingDate, this.growthStage});

  static PlotActiveCrop? fromJson(dynamic v) {
    if (v is! Map) return null;
    return PlotActiveCrop(
      cropId: '${v['crop_id'] ?? v['id'] ?? ''}',
      cropType: '${v['crop_type'] ?? ''}',
      variety: v['variety']?.toString(),
      sowingDate: v['sowing_date']?.toString(),
      growthStage: v['growth_stage']?.toString(),
    );
  }
}

/// The plot's most recent soil analysis (Module 2).
class PlotLatestSoil {
  final String analysisId;
  final String createdAt;
  final String? overall; // Low | Medium | Optimal

  const PlotLatestSoil({required this.analysisId, required this.createdAt, this.overall});

  static PlotLatestSoil? fromJson(dynamic v) {
    if (v is! Map) return null;
    return PlotLatestSoil(
      analysisId: '${v['analysis_id'] ?? v['id'] ?? ''}',
      createdAt: '${v['created_at'] ?? ''}',
      overall: v['overall']?.toString(),
    );
  }
}

class FarmPlot {
  final String id;
  final String farmerId;
  final String plotName;
  final double? areaAcres;
  final String? soilType;
  final double? gpsLat;
  final double? gpsLng;
  final String createdAt;
  final PlotActiveCrop? activeCrop;
  final PlotLatestSoil? latestSoil;

  const FarmPlot({
    required this.id,
    required this.farmerId,
    required this.plotName,
    this.areaAcres,
    this.soilType,
    this.gpsLat,
    this.gpsLng,
    required this.createdAt,
    this.activeCrop,
    this.latestSoil,
  });

  bool get hasLocation => gpsLat != null && gpsLng != null;

  /// Pydantic writes the Decimal columns (area, GPS) as strings ("2.50"), so
  /// a plain `as num` cast threw after the plot was already saved and the
  /// registration screen showed an error. The body may also be wrapped in
  /// {"data": {...}} like other endpoints of this backend.
  factory FarmPlot.fromJson(Map<String, dynamic> json) {
    final j = json['data'] is Map ? Map<String, dynamic>.from(json['data'] as Map) : json;
    return FarmPlot(
      id:         '${j['id'] ?? ''}',
      farmerId:   '${j['farmer_id'] ?? j['user_id'] ?? ''}',
      plotName:   '${j['plot_name'] ?? ''}',
      areaAcres:  numOrNull(j['area_acres']),
      soilType:   j['soil_type']?.toString(),
      gpsLat:     numOrNull(j['gps_lat']),
      gpsLng:     numOrNull(j['gps_lng']),
      createdAt:  '${j['created_at'] ?? ''}',
      activeCrop: PlotActiveCrop.fromJson(j['active_crop']),
      latestSoil: PlotLatestSoil.fromJson(j['latest_soil']),
    );
  }

  Map<String, dynamic> toJson() => {
    'plot_name':  plotName,
    if (areaAcres != null) 'area_acres': areaAcres,
    if (soilType  != null) 'soil_type':  soilType,
    if (gpsLat    != null) 'gps_lat':    gpsLat,
    if (gpsLng    != null) 'gps_lng':    gpsLng,
  };

  /// Same plot, so dropdowns keep their selection across reloads.
  @override
  bool operator ==(Object other) => other is FarmPlot && other.id == id;

  @override
  int get hashCode => id.hashCode;
}
