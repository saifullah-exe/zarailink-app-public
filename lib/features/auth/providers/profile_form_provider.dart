import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:geocoding/geocoding.dart';
import 'package:geolocator/geolocator.dart';
import 'package:image_picker/image_picker.dart';

import '../../../core/constants/pk_locations.dart';

/// What the profile form holds before it is saved.
class ProfileFormState {
  final String? photoPath;
  final String? province, district, tehsil;
  final bool detecting;

  const ProfileFormState({this.photoPath, this.province, this.district, this.tehsil, this.detecting = false});

  List<String> get districts => province == null ? const [] : pkLocations[province]!.keys.toList();
  List<String> get tehsils =>
      province == null || district == null ? const [] : pkLocations[province]![district] ?? const [];

  ProfileFormState copyWith({
    String? photoPath,
    String? province,
    String? district,
    String? tehsil,
    bool? detecting,
    bool clearDistrict = false,
    bool clearTehsil = false,
  }) =>
      ProfileFormState(
        photoPath: photoPath ?? this.photoPath,
        province: province ?? this.province,
        district: clearDistrict ? null : (district ?? this.district),
        tehsil: clearTehsil ? null : (tehsil ?? this.tehsil),
        detecting: detecting ?? this.detecting,
      );
}

/// Outcome of "Detect my location", shown to the farmer as a message.
enum LocationResult { ok, serviceOff, denied, deniedForever, noAddress, noMatch, failed }

class ProfileFormNotifier extends AutoDisposeNotifier<ProfileFormState> {
  @override
  ProfileFormState build() => const ProfileFormState();

  Future<void> pickPhoto() async {
    final img = await ImagePicker().pickImage(source: ImageSource.gallery, maxWidth: 1024);
    if (img != null) state = state.copyWith(photoPath: img.path);
  }

  void setProvince(String? v) =>
      state = ProfileFormState(photoPath: state.photoPath, province: v, detecting: state.detecting);

  void setDistrict(String? v) => state = state.copyWith(district: v, clearTehsil: true);

  void setTehsil(String? v) => state = state.copyWith(tehsil: v);

  /// GPS → address → the closest province / district / tehsil in our list.
  Future<LocationResult> detect() async {
    state = state.copyWith(detecting: true);
    try {
      if (!await Geolocator.isLocationServiceEnabled()) return LocationResult.serviceOff;
      var permission = await Geolocator.checkPermission();
      if (permission == LocationPermission.denied) permission = await Geolocator.requestPermission();
      if (permission == LocationPermission.deniedForever) return LocationResult.deniedForever;
      if (permission == LocationPermission.denied) return LocationResult.denied;

      final pos = await Geolocator.getCurrentPosition(desiredAccuracy: LocationAccuracy.high);
      final places = await placemarkFromCoordinates(pos.latitude, pos.longitude);
      if (places.isEmpty) return LocationResult.noAddress;

      final match = matchPlacemark(places.first);
      if (match.province == null) return LocationResult.noMatch;
      state = ProfileFormState(
        photoPath: state.photoPath,
        province: match.province,
        district: match.district,
        tehsil: match.tehsil,
      );
      return LocationResult.ok;
    } catch (_) {
      return LocationResult.failed;
    } finally {
      state = state.copyWith(detecting: false);
    }
  }
}

/// Loose, case-insensitive match of a geocoded place against [pkLocations].
({String? province, String? district, String? tehsil}) matchPlacemark(Placemark place) {
  bool near(String? a, String b) {
    if (a == null || a.isEmpty) return false;
    final x = a.toLowerCase(), y = b.toLowerCase();
    return x.contains(y) || y.contains(x);
  }

  final admin = place.administrativeArea;
  final subAdmin = place.subAdministrativeArea;
  final locality = place.locality;

  String? province;
  for (final p in pkLocations.keys) {
    if (near(admin, p)) {
      province = p;
      break;
    }
  }
  if (province == null) return (province: null, district: null, tehsil: null);

  String? district;
  for (final d in pkLocations[province]!.keys) {
    if (near(subAdmin, d) || near(locality, d)) {
      district = d;
      break;
    }
  }

  String? tehsil;
  if (district != null) {
    for (final t in pkLocations[province]![district]!) {
      if (near(locality, t) || near(place.subLocality, t) || near(subAdmin, t)) {
        tehsil = t;
        break;
      }
    }
  }
  return (province: province, district: district, tehsil: tehsil);
}

final profileFormProvider =
    AutoDisposeNotifierProvider<ProfileFormNotifier, ProfileFormState>(ProfileFormNotifier.new);
