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



void main() async {
  WidgetsFlutterBinding.ensureInitialized();

  await dotenv.load(fileName: '.env');
  await loadSavedLanguage();

  await Supabase.initialize(
    url: dotenv.env['SUPABASE_URL']!,
    anonKey: dotenv.env['SUPABASE_ANON_KEY']!,
  );

  // Disease-scan weather context: refresh the saved 14-day weather in the
  // background so the advice also works offline (no permission pop-up here).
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
          theme: AppTheme.lightTheme,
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
