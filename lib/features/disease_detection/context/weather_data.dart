
class WeatherData {
  final double lat;
  final double lon;
  final DateTime fetchedAtUtc;
  final int utcOffsetSeconds;
  final List<DateTime> times; // local wall clock, UTC-flagged
  final List<double?> temp; // °C
  final List<double?> rh; // %
  final List<double?> rain; // mm in that hour
  final List<double?> wind; // km/h at 10 m

  WeatherData({
    required this.lat,
    required this.lon,
    required this.fetchedAtUtc,
    required this.utcOffsetSeconds,
    required this.times,
    required this.temp,
    required this.rh,
    required this.rain,
    required this.wind,
  });

  static const String openMeteoHourly =
      'temperature_2m,relative_humidity_2m,precipitation,wind_speed_10m';

  /// Open-Meteo forecast URL: 14 past days + 3 forecast days, hourly.
  static Uri forecastUri(double lat, double lon) => Uri.parse(
      'https://api.open-meteo.com/v1/forecast'
      '?latitude=${lat.toStringAsFixed(2)}&longitude=${lon.toStringAsFixed(2)}'
      '&hourly=$openMeteoHourly&past_days=14&forecast_days=3'
      '&wind_speed_unit=kmh&timezone=auto');

  /// Parses an Open-Meteo JSON response (forecast or archive API).
  factory WeatherData.fromOpenMeteo(
    Map<String, dynamic> json, {
    required double lat,
    required double lon,
    required DateTime fetchedAtUtc,
  }) {
    final h = json['hourly'] as Map<String, dynamic>;
    List<double?> nums(String k) =>
        (h[k] as List).map((v) => v == null ? null : (v as num).toDouble()).toList();
    return WeatherData(
      lat: lat,
      lon: lon,
      fetchedAtUtc: fetchedAtUtc,
      utcOffsetSeconds: (json['utc_offset_seconds'] as num?)?.toInt() ?? 0,
      times: (h['time'] as List).map((t) => DateTime.parse('${t}Z')).toList(),
      temp: nums('temperature_2m'),
      rh: nums('relative_humidity_2m'),
      rain: nums('precipitation'),
      wind: nums('wind_speed_10m'),
    );
  }

  /// "Now" as the place's wall-clock time (UTC-flagged, like [times]).
  DateTime nowWall([DateTime? nowUtc]) =>
      (nowUtc ?? DateTime.now().toUtc()).add(Duration(seconds: utcOffsetSeconds));

  double ageHours([DateTime? nowUtc]) =>
      (nowUtc ?? DateTime.now().toUtc()).difference(fetchedAtUtc).inMinutes / 60.0;

  Map<String, dynamic> toJson() => {
        'lat': lat,
        'lon': lon,
        'fetched_at': fetchedAtUtc.toIso8601String(),
        'utc_offset_seconds': utcOffsetSeconds,
        'time': times.map((t) => t.toIso8601String()).toList(),
        't': temp,
        'rh': rh,
        'p': rain,
        'w': wind,
      };

  factory WeatherData.fromJson(Map<String, dynamic> j) {
    List<double?> nums(String k) =>
        (j[k] as List).map((v) => v == null ? null : (v as num).toDouble()).toList();
    return WeatherData(
      lat: (j['lat'] as num).toDouble(),
      lon: (j['lon'] as num).toDouble(),
      fetchedAtUtc: DateTime.parse(j['fetched_at'] as String),
      utcOffsetSeconds: (j['utc_offset_seconds'] as num).toInt(),
      times: (j['time'] as List).map((t) => DateTime.parse(t as String)).toList(),
      temp: nums('t'),
      rh: nums('rh'),
      rain: nums('p'),
      wind: nums('w'),
    );
  }

  /// Open-Meteo current conditions only (a few hundred bytes).
  static Uri currentUri(double lat, double lon) => Uri.parse(
      'https://api.open-meteo.com/v1/forecast'
      '?latitude=${lat.toStringAsFixed(2)}&longitude=${lon.toStringAsFixed(2)}'
      '&current=temperature_2m,relative_humidity_2m,wind_speed_10m'
      '&wind_speed_unit=kmh&timezone=auto');
}

/// Live conditions for the home weather card (not saved).
class CurrentWeather {
  final double? temp; // °C
  final double? rh; // %
  final double? wind; // km/h at 10 m
  const CurrentWeather(this.temp, this.rh, this.wind);

  factory CurrentWeather.fromOpenMeteo(Map<String, dynamic> json) {
    final c = json['current'] as Map<String, dynamic>;
    double? n(String k) => (c[k] as num?)?.toDouble();
    return CurrentWeather(n('temperature_2m'), n('relative_humidity_2m'), n('wind_speed_10m'));
  }
}
