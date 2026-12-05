import 'package:zarailink_app/core/models/farm_plot.dart';
import 'package:zarailink_app/core/services/api_service.dart';

class UserRepository {
  UserRepository._();
  static final UserRepository instance = UserRepository._();

  final ApiClient _api = ApiClient.instance;

  // ── Update Profile ──────────────────────────────────────────
  Future<void> updateProfile({
    String? fullName,
    String? province,
    String? district,
    String? tehsil,
    String? preferredLanguage,
  }) async {
    final body = <String, dynamic>{};
    if (fullName != null) body['full_name'] = fullName;
    if (province != null) body['province'] = province;
    if (district != null) body['district'] = district;
    // The API doc uses 'village' instead of tehsil, mapping it here
    if (tehsil != null) body['village'] = tehsil;
    if (preferredLanguage != null) body['preferred_language'] = preferredLanguage;

    await _api.patch('/api/v1/users/me', body);
  }

  // ── Get Profile ─────────────────────────────────────────────
  Future<Map<String, dynamic>> getUserProfile() async {
    final res = await _api.get('/api/v1/users/me');
    return res as Map<String, dynamic>;
  }

  // ── Create Farm Plot ────────────────────────────────────────
  Future<FarmPlot> createFarmPlot({
    required String plotName,
    double? areaAcres,
    String? soilType,
    double? gpsLat,
    double? gpsLng,
  }) async {
    final body = <String, dynamic>{
      'plot_name': plotName,
      'area_acres': areaAcres ?? 1.0,
      'soil_type': ?soilType,
      // No made-up location: the soil area estimate (Module 2) is read from
      // the plot's GPS point, and a default one gave Lahore's soil to everyone.
      'gps_lat': ?gpsLat,
      'gps_lng': ?gpsLng,
    };

    final res = await _api.post('/api/v1/users/me/farm-plots', body);
    return FarmPlot.fromJson(res is Map ? Map<String, dynamic>.from(res) : const {});
  }

  // ── List Farm Plots (each with active_crop and latest_soil) ─────
  Future<List<FarmPlot>> farmPlots() async {
    final res = await _api.get('/api/v1/users/me/farm-plots');
    final list = res is List ? res : (res is Map && res['data'] is List ? res['data'] as List : const []);
    return [
      for (final j in list)
        if (j is Map) FarmPlot.fromJson(Map<String, dynamic>.from(j)),
    ];
  }

  // ── Edit Farm Plot (only the fields given change) ───────────────
  Future<FarmPlot> updateFarmPlot(
    String plotId, {
    String? plotName,
    double? areaAcres,
    String? soilType,
    double? gpsLat,
    double? gpsLng,
  }) async {
    final body = <String, dynamic>{
      'plot_name': ?plotName,
      'area_acres': ?areaAcres,
      'soil_type': ?soilType,
      'gps_lat': ?gpsLat,
      'gps_lng': ?gpsLng,
    };
    final res = await _api.patch('/api/v1/users/me/farm-plots/$plotId', body);
    return FarmPlot.fromJson(res is Map ? Map<String, dynamic>.from(res) : const {});
  }

  // ── Delete Farm Plot ────────────────────────────────────────────
  /// 409 `plot_has_active_crop` while a crop is still sown on it.
  Future<void> deleteFarmPlot(String plotId) => _api.delete('/api/v1/users/me/farm-plots/$plotId');
}
