import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:geolocator/geolocator.dart';

import 'profile_form_provider.dart' show LocationResult;

const plotSoilTypes = ['Loam', 'Sandy Loam', 'Clay Loam', 'Silty Loam', 'Sandy', 'Clay', 'Silt', 'Silty Clay'];

/// Unsaved farm plot details: soil type and the field's GPS point.
class PlotFormState {
  final String soilType;
  final double? lat, lng;
  final bool detecting;
  const PlotFormState({this.soilType = 'Loam', this.lat, this.lng, this.detecting = false});

  PlotFormState copyWith({String? soilType, double? lat, double? lng, bool? detecting}) => PlotFormState(
        soilType: soilType ?? this.soilType,
        lat: lat ?? this.lat,
        lng: lng ?? this.lng,
        detecting: detecting ?? this.detecting,
      );
}

class PlotFormNotifier extends AutoDisposeNotifier<PlotFormState> {
  @override
  PlotFormState build() => const PlotFormState();

  void setSoil(String? v) {
    if (v != null) state = state.copyWith(soilType: v);
  }

  /// Records where the farmer is standing as the field's location.
  Future<LocationResult> detect() async {
    state = state.copyWith(detecting: true);
    try {
      if (!await Geolocator.isLocationServiceEnabled()) return LocationResult.serviceOff;
      var permission = await Geolocator.checkPermission();
      if (permission == LocationPermission.denied) permission = await Geolocator.requestPermission();
      if (permission == LocationPermission.deniedForever) return LocationResult.deniedForever;
      if (permission == LocationPermission.denied) return LocationResult.denied;
      final pos = await Geolocator.getCurrentPosition(
        desiredAccuracy: LocationAccuracy.high,
        timeLimit: const Duration(seconds: 20),
      );
      state = state.copyWith(lat: pos.latitude, lng: pos.longitude);
      return LocationResult.ok;
    } catch (_) {
      return LocationResult.failed;
    } finally {
      state = state.copyWith(detecting: false);
    }
  }
}

final plotFormProvider = AutoDisposeNotifierProvider<PlotFormNotifier, PlotFormState>(PlotFormNotifier.new);
