import 'dart:async';
import 'dart:developer' as dev;

import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../features/disease_detection/context/weather_cache.dart';
import '../features/notifications/crop_notifications.dart';
import '../features/notifications/push_service.dart';

/// The slow start-up work (Supabase, Firebase push, local notifications).
/// It runs while the splash logo animates instead of before the first frame,
/// so the logo shows at once; the splash waits for it before leaving.
Future<void> appStartup = Future.value();

/// Starts [appStartup]. Each part is independent and may fail or stall on a
/// bad network without keeping the farmer on the splash for ever.
Future<void> startAppServices() => appStartup = Future.wait([
  _guard(
    'Supabase',
    () => Supabase.initialize(url: dotenv.env['SUPABASE_URL']!, anonKey: dotenv.env['SUPABASE_ANON_KEY']!),
  ),
  // Crop alerts made on the phone share PushService's taps, so after it.
  _guard('Notifications', () async {
    await PushService.instance.init();
    await CropNotifications.instance.init();
  }),
]).then((_) {
  // Disease-scan weather context: refresh the saved 14-day weather.
  WeatherCache.instance.warmUp();
});

Future<void> _guard(String name, Future<void> Function() run) async {
  try {
    await run().timeout(const Duration(seconds: 8));
  } catch (e) {
    dev.log('$name start-up failed or slow: $e', name: 'AppStartup');
  }
}
