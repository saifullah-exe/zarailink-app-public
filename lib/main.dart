import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:zarailink_app/features/auth/screens/splash_screen.dart';
import 'core/l10n/app_strings.dart';
import 'core/theme/app_theme.dart';
import 'core/theme/z_scale.dart';
import 'features/disease_detection/context/weather_cache.dart';
import 'features/notifications/crop_notifications.dart';
import 'features/notifications/push_listener.dart';
import 'features/notifications/push_service.dart';
import 'features/reels/widgets/reel_viewer.dart' show reelsRouteObserver;
import 'features/support/support_sync.dart';



void main() async {
  WidgetsFlutterBinding.ensureInitialized();

  await dotenv.load(fileName: '.env');
  await loadSavedLanguage();

  await Supabase.initialize(
    url: dotenv.env['SUPABASE_URL']!,
    anonKey: dotenv.env['SUPABASE_ANON_KEY']!,
  );

  // Push notifications (FCM).

  await PushService.instance.init();
  // Crop alerts worked out on the phone (after PushService: shares its taps).
  await CropNotifications.instance.init();

  // Disease-scan weather context: refresh the saved 14-day weather in the
  WeatherCache.instance.warmUp();

  runApp(const ProviderScope(child: MyApp()));

}


class MyApp extends ConsumerWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final locale = ref.watch(localeProvider);
    currentLang = locale.languageCode;
    return ScreenUtilInit(
      designSize: ZScale.designSize,
      minTextAdapt: true,
      splitScreenMode: true,
      fontSizeResolver: ZScale.fontSize,
      enableScaleWH: ZScale.scaleSpacing,
      builder: (context, child) {
        return MaterialApp(
          locale: locale,
          supportedLocales: const [Locale('ur'), Locale('en')],
          localizationsDelegates: GlobalMaterialLocalizations.delegates,
          theme: locale.languageCode == 'ur' ? AppTheme.urduTheme : AppTheme.lightTheme,
          // Push taps open screens and show banners through these.
          navigatorKey: appNavigatorKey,
          scaffoldMessengerKey: appMessengerKey,
          builder: (context, app) => PushListener(child: SupportOutboxSync(child: app ?? const SizedBox())),
          // Reels pause when another page opens over them.
          navigatorObservers: [reelsRouteObserver],
          home: child,
        );
      },
      child: const SplashScreen(),
    );
  }
}

class MyHomePage extends StatefulWidget {
  const MyHomePage({super.key});

  @override
  State<MyHomePage> createState() => _MyHomePageState();
}

class _MyHomePageState extends State<MyHomePage> {
  @override
  Widget build(BuildContext context) {
    return Scaffold();
  }
}
