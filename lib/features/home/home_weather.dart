import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../disease_detection/context/weather_cache.dart';
import '../disease_detection/context/weather_data.dart';

/// One day of the home-screen outlook.
class DayOutlook {
  final int offset; // 0 today, 1 tomorrow, 2 day after
  final double? maxTemp;
  final double rainMm; // today: only the hours still to come
  const DayOutlook(this.offset, this.maxTemp, this.rainMm);
}

/// What the home screen shows from the saved hourly weather.
class WeatherNow {
  final double? temp, humidity, wind;
  final List<DayOutlook> days;
  final double ageHours;
  const WeatherNow(this.temp, this.humidity, this.wind, this.days, this.ageHours);

  /// Rain worth delaying a spray for: 2 mm or more today or tomorrow.
  DayOutlook? get rainAhead {
    for (final d in days.take(2)) {
      if (d.rainMm >= 2) return d;
    }
    return null;
  }
}

/// Current conditions and a three-day outlook, or null when the saved data
/// is too old to say anything about today.
WeatherNow? summarizeWeather(WeatherData d, [DateTime? nowUtc]) {
  if (d.ageHours(nowUtc) > kMaxUsableHours) return null;
  final now = d.nowWall(nowUtc);
  var current = -1;
  for (var i = 0; i < d.times.length; i++) {
    if (!d.times[i].isAfter(now)) current = i;
  }
  if (current < 0) return null;

  final days = <DayOutlook>[];
  for (var k = 0; k < 3; k++) {
    final day = DateTime.utc(now.year, now.month, now.day + k);
    double? maxT;
    var rain = 0.0, hours = 0;
    for (var i = 0; i < d.times.length; i++) {
      final t = d.times[i];
      if (t.year != day.year || t.month != day.month || t.day != day.day) continue;
      hours++;
      final temp = d.temp[i];
      if (temp != null && (maxT == null || temp > maxT)) maxT = temp;
      if (k > 0 || i >= current) rain += d.rain[i] ?? 0;
    }
    if (hours > 0) days.add(DayOutlook(k, maxT, rain));
  }
  return WeatherNow(d.temp[current], d.rh[current], d.wind[current], days, d.ageHours(nowUtc));
}

/// How often the home card asks for live conditions while it is showing.
const Duration kLiveWeatherEvery = Duration(seconds: 15);

/// Saved weather, refreshed quietly when stale (never asks for permission;
/// shares the download with the start-up warm-up). Re-runs every
/// [kLiveWeatherEvery] to put live temperature / humidity / wind on top of
/// the saved hourly outlook; offline it keeps showing the saved hour.
final homeWeatherProvider = FutureProvider.autoDispose<WeatherNow?>((ref) async {
  final timer = Timer(kLiveWeatherEvery, ref.invalidateSelf);
  ref.onDispose(timer.cancel);

  final cache = WeatherCache.instance;
  var data = await cache.load();
  if (data == null || data.ageHours() >= kFreshHours) {
    data = (await cache.refresh()).data ?? data;
  }
  if (data == null) return null;
  final saved = summarizeWeather(data);
  final live = await cache.fetchCurrent();
  if (saved == null || live == null) return saved;
  return WeatherNow(
    live.temp ?? saved.temp,
    live.rh ?? saved.humidity,
    live.wind ?? saved.wind,
    saved.days,
    0, // just fetched
  );
});
