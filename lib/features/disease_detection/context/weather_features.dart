// ============================================================================
// weather_features.dart
// Turns hourly weather into the numbers the disease rules use.
//
// Windows end at "now" (the place's wall clock):
//  * hourly features: the last 168 hours (7 days); rain_mm_14d: last 336 h
//  * daily features: the last 7 COMPLETE local days (yesterday back 7 days)
//  * next24_*: the next 24 hours (forecast)
// A "wet hour" = relative humidity >= 90% or rain >= 0.1 mm (stand-in for
// leaf wetness, which Open-Meteo does not give).
// Disease follows weather by 1-2 weeks, so the past days matter most.
// ============================================================================

import 'weather_data.dart';

class HourRow {
  final DateTime time; // wall clock
  final double temp, rh, rain, wind;
  const HourRow(this.time, this.temp, this.rh, this.rain, this.wind);

  bool get isWet => rh >= 90 || rain >= 0.1;
}

class WeatherFeatures {
  final Map<String, double> values;
  final List<HourRow> past7d; // oldest first
  final List<HourRow> next24h; // oldest first
  final DateTime nowWall;

  /// false when the saved data does not cover the needed windows (too old,
  /// or too many missing hours). Then no rule is evaluated.
  final bool usable;
  final bool hasForecast;

  const WeatherFeatures({
    required this.values,
    required this.past7d,
    required this.next24h,
    required this.nowWall,
    required this.usable,
    required this.hasForecast,
  });

  double operator [](String k) => values[k] ?? double.nan;

  /// Hours (last 7 days) that were wet with temperature in [lo, hi] °C.
  int wetHoursInRange(double lo, double hi) =>
      past7d.where((r) => r.isWet && r.temp >= lo && r.temp <= hi).length;

  /// Longest run of consecutive wet hours (last 7 days) whose mean
  /// temperature is in [lo, hi] °C.
  int longestWetSpell(double lo, double hi) {
    var best = 0;
    var i = 0;
    while (i < past7d.length) {
      if (!past7d[i].isWet) {
        i++;
        continue;
      }
      var j = i;
      var sum = 0.0;
      while (j < past7d.length &&
          past7d[j].isWet &&
          (j == i || past7d[j].time.difference(past7d[j - 1].time).inHours == 1)) {
        sum += past7d[j].temp;
        j++;
      }
      final len = j - i;
      final mean = sum / len;
      if (mean >= lo && mean <= hi && len > best) best = len;
      i = j;
    }
    return best;
  }

  static WeatherFeatures compute(WeatherData d, {DateTime? nowUtc}) {
    final now = d.nowWall(nowUtc);
    final rows = <HourRow>[];
    for (var i = 0; i < d.times.length; i++) {
      final t = d.temp[i], h = d.rh[i], p = d.rain[i], w = d.wind[i];
      if (t == null || h == null) continue;
      rows.add(HourRow(d.times[i], t, h, p ?? 0, w ?? 0));
    }

    final past7 = rows
        .where((r) => !r.time.isAfter(now) && now.difference(r.time).inHours < 168)
        .toList();
    final past14 = rows
        .where((r) => !r.time.isAfter(now) && now.difference(r.time).inHours < 336)
        .toList();
    final next24 = rows
        .where((r) => r.time.isAfter(now) && r.time.difference(now).inHours <= 24)
        .toList();

    final v = <String, double>{};
    final usable = past7.length >= 120; // at least 5 of the 7 days present

    double mean(Iterable<double> x) =>
        x.isEmpty ? double.nan : x.reduce((a, b) => a + b) / x.length;
    double sum(Iterable<double> x) => x.fold(0.0, (a, b) => a + b);

    if (usable) {
      v['temp_mean_7d'] = mean(past7.map((r) => r.temp));
      v['temp_min_7d'] = past7.map((r) => r.temp).reduce((a, b) => a < b ? a : b);
      v['temp_max_7d'] = past7.map((r) => r.temp).reduce((a, b) => a > b ? a : b);
      v['rh_mean_7d'] = mean(past7.map((r) => r.rh));
      v['rh90_hours_7d'] = past7.where((r) => r.rh >= 90).length.toDouble();
      v['rh85_hours_7d'] = past7.where((r) => r.rh > 85).length.toDouble();
      v['wet_hours_7d'] = past7.where((r) => r.isWet).length.toDouble();
      v['rain_mm_7d'] = sum(past7.map((r) => r.rain));
      v['rain_mm_14d'] = sum(past14.map((r) => r.rain));
      v['wind_max_7d'] = past7.map((r) => r.wind).reduce((a, b) => a > b ? a : b);

      // Daily features over the last 7 complete local days.
      final today = DateTime.utc(now.year, now.month, now.day);
      final days = <List<HourRow>>[];
      for (var k = 7; k >= 1; k--) {
        final day = today.subtract(Duration(days: k));
        final dayRows = rows
            .where((r) => r.time.year == day.year && r.time.month == day.month && r.time.day == day.day)
            .toList();
        if (dayRows.length >= 20) days.add(dayRows);
      }
      final tmins = days.map((dr) => dr.map((r) => r.temp).reduce((a, b) => a < b ? a : b));
      final tmaxs = days.map((dr) => dr.map((r) => r.temp).reduce((a, b) => a > b ? a : b));
      v['tmin_daily_mean_7d'] = mean(tmins);
      v['tmax_daily_mean_7d'] = mean(tmaxs);
      v['rain_days_7d'] =
          days.where((dr) => sum(dr.map((r) => r.rain)) >= 1.0).length.toDouble();
      bool humidDay(List<HourRow> dr) => dr.where((r) => r.rh >= 90).length >= 6;
      v['humid_days_7d'] = days.where(humidDay).length.toDouble();
      // Hutton criteria: consecutive days with min temp >= 10 °C and
      // >= 6 h at RH >= 90%.
      var run = 0, bestRun = 0;
      for (final dr in days) {
        final tmin = dr.map((r) => r.temp).reduce((a, b) => a < b ? a : b);
        if (tmin >= 10 && humidDay(dr)) {
          run++;
          if (run > bestRun) bestRun = run;
        } else {
          run = 0;
        }
      }
      v['hutton_days_7d'] = bestRun.toDouble();
    }

    final hasForecast = next24.length >= 12;
    if (hasForecast) {
      v['next24_rain_mm'] = sum(next24.map((r) => r.rain));
      v['next24_wind_max_kmh'] = next24.map((r) => r.wind).reduce((a, b) => a > b ? a : b);
      v['next24_temp_max_c'] = next24.map((r) => r.temp).reduce((a, b) => a > b ? a : b);
      final firstRain = next24.where((r) => r.rain >= 0.2);
      v['hours_to_first_rain'] = firstRain.isEmpty
          ? 99
          : firstRain.first.time.difference(now).inMinutes / 60.0;
    }

    return WeatherFeatures(
      values: v,
      past7d: past7,
      next24h: next24,
      nowWall: now,
      usable: usable,
      hasForecast: hasForecast,
    );
  }

  /// The numbers sent to the backend / shown in the card (rounded).
  Map<String, double> summary() => {
        for (final e in values.entries)
          if (e.value.isFinite) e.key: double.parse(e.value.toStringAsFixed(1)),
      };
}
