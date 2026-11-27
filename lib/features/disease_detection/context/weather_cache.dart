
import 'dart:async';
import 'dart:convert';
import 'dart:math' as math;

import 'package:geolocator/geolocator.dart';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';

import 'weather_data.dart';

const double kFreshHours = 3; // refresh when older than this
const double kMaxUsableHours = 72; // forecast part covers 3 days
const double kMoveKm = 15; // refresh when the farmer moved further

enum WeatherFetchStatus {
  ok,
  locationOff,
  noPermission,
  permissionDeniedForever,
  networkError,
}

class WeatherFetchResult {
  final WeatherFetchStatus status;
  final WeatherData? data;
  const WeatherFetchResult(this.status, [this.data]);
}

class WeatherCache {
  WeatherCache._();
  static final WeatherCache instance = WeatherCache._();

  static const String _prefsKey = 'disease_ctx_weather_v1';

  WeatherData? _mem;
  Future<WeatherFetchResult>? _inFlight;

  /// Saved data, or null if the app never downloaded any.
  Future<WeatherData?> load() async {
    if (_mem != null) return _mem;
    try {
      final prefs = await SharedPreferences.getInstance();
      final raw = prefs.getString(_prefsKey);
      if (raw == null) return null;
      _mem = WeatherData.fromJson(jsonDecode(raw) as Map<String, dynamic>);
    } catch (_) {
      _mem = null; // corrupt entry: behave as if nothing was saved
    }
    return _mem;
  }

  /// App start: refresh quietly if needed. Never shows a permission pop-up.
  Future<void> warmUp() async {
    try {
      final saved = await load();
      if (saved != null && saved.ageHours() < kFreshHours) return;
      await refresh(askPermission: false);
    } catch (_) {
      // offline or no permission: the saved data (if any) is used later
    }
  }

  /// Gets the location and downloads fresh weather. Concurrent calls share
  /// one download.
  Future<WeatherFetchResult> refresh({bool askPermission = false}) {
    return _inFlight ??= _refresh(askPermission).whenComplete(() => _inFlight = null);
  }

  Future<WeatherFetchResult> _refresh(bool askPermission) async {
    if (!await Geolocator.isLocationServiceEnabled()) {
      return const WeatherFetchResult(WeatherFetchStatus.locationOff);
    }
    var perm = await Geolocator.checkPermission();
    if (perm == LocationPermission.denied && askPermission) {
      perm = await Geolocator.requestPermission();
    }
    if (perm == LocationPermission.deniedForever) {
      return const WeatherFetchResult(WeatherFetchStatus.permissionDeniedForever);
    }
    if (perm == LocationPermission.denied) {
      return const WeatherFetchResult(WeatherFetchStatus.noPermission);
    }

    Position? pos;
    try {
      // geolocator 12 API (same call style as profile_setup_screen.dart)
      pos = await Geolocator.getCurrentPosition(
        desiredAccuracy: LocationAccuracy.low,
        timeLimit: const Duration(seconds: 12),
      );
    } catch (_) {
      pos = await Geolocator.getLastKnownPosition();
    }
    if (pos == null) {
      return const WeatherFetchResult(WeatherFetchStatus.locationOff);
    }
    final lat = double.parse(pos.latitude.toStringAsFixed(2));
    final lon = double.parse(pos.longitude.toStringAsFixed(2));

    // Still fresh for (about) this place: no download needed.
    final saved = await load();
    if (saved != null &&
        saved.ageHours() < kFreshHours &&
        distanceKm(saved.lat, saved.lon, lat, lon) < kMoveKm) {
      return WeatherFetchResult(WeatherFetchStatus.ok, saved);
    }

    return _download(lat, lon, saved);
  }

  /// Background refresh (crop alert notifications): re-downloads for the
  /// place saved last time. No GPS, so no location permission is needed
  /// while the app is closed. Returns the saved data when still fresh or
  /// when offline.
  Future<WeatherData?> refreshSaved() async {
    final saved = await load();
    if (saved == null) return null;
    if (saved.ageHours() < kFreshHours) return saved;
    return (await _download(saved.lat, saved.lon, saved)).data ?? saved;
  }

  Future<WeatherFetchResult> _download(double lat, double lon, WeatherData? saved) async {
    try {
      final resp = await http
          .get(WeatherData.forecastUri(lat, lon))
          .timeout(const Duration(seconds: 15));
      if (resp.statusCode != 200) {
        return WeatherFetchResult(WeatherFetchStatus.networkError, saved);
      }
      final data = WeatherData.fromOpenMeteo(
        jsonDecode(resp.body) as Map<String, dynamic>,
        lat: lat,
        lon: lon,
        fetchedAtUtc: DateTime.now().toUtc(),
      );
      _mem = data;
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(_prefsKey, jsonEncode(data.toJson()));
      return WeatherFetchResult(WeatherFetchStatus.ok, data);
    } catch (_) {
      return WeatherFetchResult(WeatherFetchStatus.networkError, saved);
    }
  }

  /// Live temperature / humidity / wind for the saved place (no GPS, no
  /// permission). Null when offline or nothing was ever saved.
  Future<CurrentWeather?> fetchCurrent() async {
    final saved = await load();
    if (saved == null) return null;
    try {
      final resp = await http
          .get(WeatherData.currentUri(saved.lat, saved.lon))
          .timeout(const Duration(seconds: 8));
      if (resp.statusCode != 200) return null;
      return CurrentWeather.fromOpenMeteo(jsonDecode(resp.body) as Map<String, dynamic>);
    } catch (_) {
      return null;
    }
  }

  static double distanceKm(double lat1, double lon1, double lat2, double lon2) {
    const r = 6371.0;
    double rad(double d) => d * math.pi / 180;
    final dLat = rad(lat2 - lat1), dLon = rad(lon2 - lon1);
    final a = math.pow(math.sin(dLat / 2), 2) +
        math.cos(rad(lat1)) * math.cos(rad(lat2)) * math.pow(math.sin(dLon / 2), 2);
    return 2 * r * math.asin(math.sqrt(a.toDouble()));
  }
}
